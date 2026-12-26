import Foundation

/// Home folder. FILER_HOME lets the tests run in a throwaway folder.
let home = ProcessInfo.processInfo.environment["FILER_HOME"] ?? NSHomeDirectory()

func expand(_ path: String) -> String {
    path == "~" || path.hasPrefix("~/") ? home + path.dropFirst(1) : path
}

/// The path as people write it, with ~ for the home folder.
func short(_ path: String) -> String {
    path.hasPrefix(home) ? "~" + path.dropFirst(home.count) : path
}

struct ConfigError: Error, CustomStringConvertible {
    let description: String
}

/// A file matches when every condition given is true. `nameOrText` is one
/// condition: the pattern may be in the file name or in the text inside.
struct Rule {
    let name: String
    let watch: [String]
    let ext: Set<String>?
    let nameRegex: NSRegularExpression?
    let textRegex: NSRegularExpression?
    let nameOrText: Bool
    let olderThanDays: Double?
    let moveTo: String
}

struct Config {
    let rules: [Rule]
    let duplicates: String
    let searchFolders: [String]

    var watched: [String] { Array(Set(rules.flatMap(\.watch))).sorted() }

    static var path: String { home + "/.config/filer/rules.json" }

    /// Strict on purpose: a misspelt key would otherwise drop a condition and
    /// make a rule match far more files than intended.
    static func load(_ path: String = Config.path) throws -> Config {
        try createStarterRules(at: path)
        guard let data = FileManager.default.contents(atPath: path) else {
            throw ConfigError(description: "No rules file at \(path)")
        }
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ConfigError(description: "rules.json must be an object")
        }
        try check(root, allowed: ["rules", "duplicates", "searchFolders"], in: "rules.json")
        guard let list = root["rules"] as? [[String: Any]], !list.isEmpty else {
            throw ConfigError(description: "rules.json has no rules")
        }
        return Config(rules: try list.map(parse),
                      duplicates: expand(root["duplicates"] as? String ?? "~/Documents/Filed/Duplicates"),
                      searchFolders: (root["searchFolders"] as? [String] ?? ["~/Documents/Filed"]).map(expand))
    }

    /// First run only: never replaces a rules file that is already there.
    private static func createStarterRules(at path: String) throws {
        let fm = FileManager.default
        guard !fm.fileExists(atPath: path), let starter = Bundle.main.url(forResource: "rules", withExtension: "json") else { return }
        try fm.createDirectory(atPath: (path as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        try fm.copyItem(atPath: starter.path, toPath: path)
    }

    private static func check(_ object: [String: Any], allowed: Set<String>, in place: String) throws {
        if let bad = object.keys.first(where: { !allowed.contains($0) }) {
            throw ConfigError(description: "\(place): unknown key \"\(bad)\"")
        }
    }

    private static func parse(_ o: [String: Any]) throws -> Rule {
        let name = o["name"] as? String ?? "(unnamed rule)"
        try check(o, allowed: ["name", "watch", "ext", "nameMatches", "textMatches", "nameOrTextMatches",
                               "olderThanDays", "moveTo"], in: name)
        func value<T>(_ key: String, _ type: T.Type) throws -> T? {
            guard let raw = o[key] else { return nil }
            guard let typed = raw as? T else { throw ConfigError(description: "\(name): \"\(key)\" has the wrong type") }
            return typed
        }
        func regex(_ key: String) throws -> NSRegularExpression? {
            guard let pattern = try value(key, String.self) else { return nil }
            do { return try NSRegularExpression(pattern: pattern, options: .caseInsensitive) }
            catch { throw ConfigError(description: "\(name): \"\(key)\" is not a valid pattern") }
        }
        guard let watch = try value("watch", [String].self), !watch.isEmpty else {
            throw ConfigError(description: "\(name): needs \"watch\"")
        }
        guard let moveTo = try value("moveTo", String.self) else {
            throw ConfigError(description: "\(name): needs \"moveTo\"")
        }
        let either = try regex("nameOrTextMatches"), byName = try regex("nameMatches"), byText = try regex("textMatches")
        if either != nil, byName != nil || byText != nil {
            throw ConfigError(description: "\(name): use nameOrTextMatches alone, or nameMatches/textMatches")
        }
        let ext = try value("ext", [String].self)
        guard ext != nil || either != nil || byName != nil || byText != nil else {
            throw ConfigError(description: "\(name): needs a condition besides age, or it would match every file")
        }
        return Rule(name: name, watch: watch.map(expand), ext: ext.map { Set($0.map { $0.lowercased() }) },
                    nameRegex: either ?? byName, textRegex: either ?? byText, nameOrText: either != nil,
                    olderThanDays: try value("olderThanDays", Double.self), moveTo: expand(moveTo))
    }
}
