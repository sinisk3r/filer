import AppKit

let args = Array(CommandLine.arguments.dropFirst())
/// Kept here because NSApplication holds its delegate weakly: a local one is
/// freed as soon as the app starts.
let controller = App()
func short(_ p: String) -> String { p.hasPrefix(home) ? "~" + p.dropFirst(home.count) : p }

do {
    switch args.first {
    case nil:
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory); app.delegate = controller; app.run()
    case "preview":
        let engine = Engine(try Config.load())
        for path in engine.config.watched.flatMap(engine.candidates) {
            let what: String
            switch engine.decide(path).0 {
            case .move(let rule, let to, let dup): what = "\(dup ? "DUPLICATE" : "MOVE") [\(rule)] \(short(to))"
            case .wait(let rule): what = "WAIT [\(rule)]"
            case .stay: what = "STAY"
            }
            print("\(short(path))\n    \(what)")
        }
    case "run":
        let r = try Engine(try Config.load()).run()
        r.moved.forEach { print("[\($0.rule)] \(short($0.from)) > \(short($0.to))") }
        r.problems.forEach { print("PROBLEM \($0)") }
        print("\(r.moved.count) filed")
        if !r.problems.isEmpty { exit(1) }
    case "undo":
        if let m = try Engine.undo() { print("Put back \(short(m.from))") } else { print("Nothing to undo") }
    case "find":
        try Engine(try Config.load()).find(args.dropFirst().joined(separator: " ")).forEach { print(short($0)) }
    case "check":
        print("\(try Config.load().rules.count) rules OK")
    default:
        print("Usage: filer [preview | run | undo | find <words> | check]   (no argument: menu bar app)")
        exit(2)
    }
} catch {
    FileHandle.standardError.write(Data("filer: \(error)\n".utf8)); exit(1)
}
