import Foundation

enum Decision {
    case move(rule: String, to: String, duplicate: Bool)
    /// Matches a rule but is still too new for it.
    case wait(rule: String)
    case stay
}

final class Engine {
    let config: Config
    private let fm = FileManager.default
    /// Tests pretend that days have passed.
    private let now = Date().addingTimeInterval(86400 * (Double(ProcessInfo.processInfo.environment["FILER_DAYS_AHEAD"] ?? "") ?? 0))
    private static let unfinished: Set<String> = ["crdownload", "part", "partial", "download", "tmp", "opdownload"]

    init(_ config: Config) { self.config = config }

    /// Regular files at the top level of a watched folder. Folders, apps,
    /// hidden files and unfinished downloads are never touched.
    func candidates(_ folder: String) -> [String] {
        ((try? fm.contentsOfDirectory(atPath: folder)) ?? []).sorted().filter { name in
            guard !name.hasPrefix("."), !Self.unfinished.contains((name as NSString).pathExtension.lowercased()) else { return false }
            let path = folder + "/" + name
            guard let a = try? fm.attributesOfItem(atPath: path), a[.type] as? FileAttributeType == .typeRegular,
                  (a[.size] as? Int ?? 0) > 0, !fm.fileExists(atPath: path + ".part") else { return false }
            return true
        }.map { folder + "/" + $0 }
    }

    private func stamp(_ path: String) -> String? {
        guard let a = try? fm.attributesOfItem(atPath: path) else { return nil }
        return "\(a[.size] ?? 0)|\((a[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0)"
    }
    static func inode(_ path: String) -> UInt64 {
        ((try? FileManager.default.attributesOfItem(atPath: path))?[.systemFileNumber] as? NSNumber)?.uint64Value ?? 0
    }

    private func age(_ path: String) -> Double {
        let v = try? URL(fileURLWithPath: path).resourceValues(forKeys: [.addedToDirectoryDateKey, .creationDateKey])
        return now.timeIntervalSince(v?.addedToDirectoryDate ?? v?.creationDate ?? now) / 86400
    }

    private func hit(_ regex: NSRegularExpression, _ text: String) -> Bool {
        regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }

    /// First matching rule wins. The text is read at most once per file, and
    /// only when a rule needs it.
    func decide(_ path: String) -> (Decision, text: String?) {
        let url = URL(fileURLWithPath: path), folder = url.deletingLastPathComponent().path
        let stem = url.deletingPathExtension().lastPathComponent, ext = url.pathExtension.lowercased()
        var loaded = false, text: String?
        func contents() -> String { if !loaded { text = TextReader.read(path); loaded = true }; return text ?? "" }

        for rule in config.rules where rule.watch.contains(folder) {
            if let allowed = rule.ext, !allowed.contains(ext) { continue }
            if rule.nameOrText {
                guard hit(rule.nameRegex!, stem) || hit(rule.textRegex!, contents()) else { continue }
            } else {
                if let r = rule.nameRegex, !hit(r, stem) { continue }
                if let r = rule.textRegex, !hit(r, contents()) { continue }
            }
            // Too new: hold it here, so a later rule can't take it meanwhile.
            if let days = rule.olderThanDays, age(path) < days { return (.wait(rule: rule.name), text) }
            let dest = destination(rule.moveTo, path)
            if hasCopy(of: path, in: dest) { return (.move(rule: rule.name, to: free(config.duplicates, url.lastPathComponent), duplicate: true), text) }
            return (.move(rule: rule.name, to: free(dest, url.lastPathComponent), duplicate: false), text)
        }
        return (.stay, text)
    }

    private func destination(_ template: String, _ path: String) -> String {
        let created = (try? fm.attributesOfItem(atPath: path))?[.creationDate] as? Date ?? Date()
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month], from: created)
        return template.replacingOccurrences(of: "{year}", with: String(c.year!))
            .replacingOccurrences(of: "{month}", with: String(format: "%02d", c.month!))
    }

    private func hasCopy(of path: String, in folder: String) -> Bool {
        let size = (try? fm.attributesOfItem(atPath: path))?[.size] as? Int
        return ((try? fm.contentsOfDirectory(atPath: folder)) ?? []).contains { name in
            let other = folder + "/" + name
            return other != path && (try? fm.attributesOfItem(atPath: other))?[.size] as? Int == size
                && fm.contentsEqual(atPath: path, andPath: other)
        }
    }

    /// A name not in use yet: "bill.pdf", "bill 2.pdf"… Nothing is overwritten.
    private func free(_ folder: String, _ name: String) -> String {
        let n = name as NSString, ext = n.pathExtension.isEmpty ? "" : "." + n.pathExtension
        var path = folder + "/" + name, i = 2
        while fm.fileExists(atPath: path) { path = "\(folder)/\(n.deletingPathExtension) \(i)\(ext)"; i += 1 }
        return path
    }

    /// Files everything that matches. Returns the moves and any problems.
    @discardableResult
    func run(settle: TimeInterval = 2) throws -> (moved: [Move], problems: [String]) {
        try Store.locked {
            var moves = try Store.moves(), done: [Move] = [], problems: [String] = []
            // Put back by hand: leave it alone from then on.
            let keep = Set(moves.filter(\.undone).map { "\($0.inode)|\($0.from)" })
            let files = config.watched.flatMap(candidates).filter { !keep.contains("\(Self.inode($0))|\($0)") }
            guard !files.isEmpty else { return ([], []) }
            let before = files.map(stamp)
            Thread.sleep(forTimeInterval: settle)
            var texts = Store.texts()
            for (path, old) in zip(files, before) {
                guard let old, stamp(path) == old else { continue }   // still being written
                let (decision, text) = decide(path)
                guard case .move(let rule, let to, let duplicate) = decision, stamp(path) == old else { continue }
                do {
                    try fm.createDirectory(atPath: (to as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
                    let inode = Self.inode(path)
                    try fm.moveItem(atPath: path, toPath: to)
                    let move = Move(id: UUID().uuidString, date: Date(), rule: duplicate ? rule + " (duplicate)" : rule,
                                    from: path, to: to, inode: inode, undone: false)
                    moves.append(move); done.append(move)
                    try Store.save(moves)   // after each move, so a crash can't lose the undo
                    if let text { texts[to] = text }
                } catch { problems.append("\((path as NSString).lastPathComponent): \(error.localizedDescription)") }
            }
            if !done.isEmpty { try Store.save(texts: texts) }
            return (done, problems)
        }
    }

    /// Puts a filed file back: the last one, or the one with this id.
    @discardableResult
    static func undo(id: String? = nil) throws -> Move? {
        try Store.locked {
            var moves = try Store.moves()
            guard let i = moves.lastIndex(where: { !$0.undone && (id == nil || $0.id == id) }) else { return nil }
            let m = moves[i], fm = FileManager.default
            guard fm.fileExists(atPath: m.to), inode(m.to) == m.inode else {
                throw ConfigError(description: "\(m.to) was moved, changed or deleted since; put it back by hand")
            }
            guard !fm.fileExists(atPath: m.from) else { throw ConfigError(description: "\(m.from) exists again; not overwriting it") }
            moves[i].undone = true
            try fm.moveItem(atPath: m.to, toPath: m.from)
            try Store.save(moves)
            var texts = Store.texts()
            if texts.removeValue(forKey: m.to) != nil { try Store.save(texts: texts) }
            return m
        }
    }

    /// Files whose name or text holds every word. Text is read once and kept.
    func find(_ query: String) throws -> [String] {
        let words = query.lowercased().split(separator: " ").map(String.init)
        guard !words.isEmpty else { return [] }
        return try Store.locked {
            var texts = Store.texts(), files: [String] = []
            for folder in config.searchFolders {
                for case let sub as String in fm.enumerator(atPath: folder) ?? FileManager.DirectoryEnumerator() {
                    let path = folder + "/" + sub; var isDir: ObjCBool = false
                    if !(sub as NSString).lastPathComponent.hasPrefix("."), fm.fileExists(atPath: path, isDirectory: &isDir), !isDir.boolValue { files.append(path) }
                }
            }
            for path in files where texts[path] == nil { texts[path] = TextReader.read(path) ?? "" }
            let known = Set(files)
            texts = texts.filter { known.contains($0.key) }
            try Store.save(texts: texts)
            return files.filter { path in
                let all = ((path as NSString).lastPathComponent + "\n" + (texts[path] ?? "")).lowercased()
                return words.allSatisfy(all.contains)
            }.sorted()
        }
    }
}
