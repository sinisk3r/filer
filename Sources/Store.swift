import Foundation

struct Move: Codable {
    let id: String
    let date: Date
    let rule: String
    let from: String
    var to: String
    let inode: UInt64
    var undone: Bool
}

/// History, paused state and the search text, in Application Support.
/// Readable by this user only, since it holds text from private documents.
enum Store {
    static var dir: String { home + "/Library/Application Support/Filer" }
    private static func file(_ name: String) -> URL { URL(fileURLWithPath: dir + "/" + name) }

    static func prepare() throws {
        try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
    }

    /// One Filer at a time: the menu bar app and the command line share files.
    static func locked<T>(_ body: () throws -> T) throws -> T {
        try prepare()
        let fd = open(dir + "/lock", O_CREAT | O_RDWR, 0o600)
        guard fd >= 0 else { throw ConfigError(description: "Cannot open the lock file") }
        defer { close(fd) }
        flock(fd, LOCK_EX)
        return try body()
    }

    private static func write<T: Encodable>(_ value: T, _ name: String) throws {
        try JSONEncoder().encode(value).write(to: file(name), options: .atomic)
        chmod(file(name).path, 0o600)
    }
    private static func readJSON<T: Decodable>(_ type: T.Type, _ name: String) throws -> T? {
        guard let data = FileManager.default.contents(atPath: file(name).path) else { return nil }
        return try JSONDecoder().decode(type, from: data)
    }

    /// Throws on a damaged file rather than starting over and losing undo.
    static func moves() throws -> [Move] { try readJSON([Move].self, "history.json") ?? [] }
    static func save(_ moves: [Move]) throws { try write(moves, "history.json") }

    static func texts() -> [String: String] { (try? readJSON([String: String].self, "text.json")) ?? [:] }
    static func save(texts: [String: String]) throws { try write(texts, "text.json") }

    /// Starts paused, so nothing moves until you say so.
    static var paused: Bool {
        get { !FileManager.default.fileExists(atPath: file("active").path) }
        set {
            try? prepare()
            if newValue { try? FileManager.default.removeItem(at: file("active")) }
            else { FileManager.default.createFile(atPath: file("active").path, contents: nil) }
        }
    }
}
