import AppKit
import SwiftUI

/// Watches the folders and holds everything the screens show. Slow work runs
/// on `queue`; published values change on the main thread only.
final class Model: ObservableObject {
    struct Next: Identifiable {
        let id: String   // path
        let detail: String
        let moves: Bool
    }

    @Published private(set) var paused = Store.paused
    @Published private(set) var problem: String?
    @Published private(set) var recent: [Move] = []
    @Published private(set) var rules: [Rule] = []
    @Published private(set) var next: [Next] = []
    @Published private(set) var found: [String]?
    @Published private(set) var busy = false
    @Published private(set) var folders: [String] = []

    var changed: () -> Void = {}
    private var sources: [DispatchSourceFileSystemObject] = []
    private var watching: [String] = []
    private var pending = false
    private var search = 0
    private let queue = DispatchQueue(label: "filer.work")

    func start() {
        // New files arrive as folder events. The timer is for age rules.
        Timer.scheduledTimer(withTimeInterval: 1800, repeats: true) { [weak self] _ in self?.schedule() }
        refresh(); schedule()
    }

    /// Reads the rules and history again, e.g. when the window opens.
    func refresh() {
        do {
            let config = try Config.load()
            rules = config.rules; folders = config.watched; problem = nil
        } catch { problem = "\(error)" }
        recent = ((try? Store.moves()) ?? []).filter { !$0.undone }.reversed()
        changed()
    }

    func toggle() {
        Store.paused.toggle(); paused = Store.paused
        changed(); schedule(after: 0.1)
    }

    /// Several events close together make one run.
    private func schedule(after delay: TimeInterval = 2) {
        guard !Store.paused, !pending else { return }
        pending = true
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            self?.pending = false
            if !Store.paused { self?.fileNow() }
        }
    }

    /// Files everything that matches, paused or not.
    func fileNow() {
        work({ try $0.run() }) { [weak self] result in
            guard let self else { return }
            refresh()
            if let first = result.problems.first { problem = first; changed() }
            if !next.isEmpty { look() }
        }
    }

    /// What would happen to each file now. Moves nothing.
    func look() {
        work({ engine in
            engine.config.watched.flatMap(engine.candidates).map { path -> Next in
                switch engine.decide(path).0 {
                case .move(let rule, let to, let copy):
                    return Next(id: path, detail: (copy ? "Duplicate" : rule) + " → " + short((to as NSString).deletingLastPathComponent), moves: true)
                case .wait(let rule): return Next(id: path, detail: "Waiting: \(rule)", moves: false)
                case .stay: return Next(id: path, detail: "No rule matches, stays here", moves: false)
                }
            }.sorted { $0.moves && !$1.moves }
        }) { [weak self] items in withAnimation(Motion.settle) { self?.next = items } }
    }

    func find(_ words: String) {
        search += 1
        let mine = search
        guard !words.trimmingCharacters(in: .whitespaces).isEmpty else { found = nil; return }
        work({ try $0.find(words) }) { [weak self] hits in
            guard let self, mine == search else { return }   // an older search finishing late
            withAnimation(Motion.settle) { self.found = hits }
        }
    }

    func undo(_ move: Move) {
        work({ _ in _ = try Engine.undo(id: move.id) }) { [weak self] in withAnimation(Motion.settle) { self?.refresh() } }
    }

    private func work<T>(_ job: @escaping (Engine) throws -> T, then: @escaping (T) -> Void) {
        let engine: Engine
        do { engine = Engine(try Config.load()) } catch { problem = "\(error)"; changed(); return }
        watch(engine.config.watched)
        busy = true
        queue.async { [weak self] in
            let result = Result { try job(engine) }
            // Written to in the last moments: look again shortly.
            let unsettled = engine.config.watched.flatMap(engine.candidates).contains {
                let d = (try? FileManager.default.attributesOfItem(atPath: $0))?[.modificationDate] as? Date
                return d.map { abs($0.timeIntervalSinceNow) < 10 } ?? false
            }
            DispatchQueue.main.async {
                guard let self else { return }
                self.busy = false
                switch result {
                case .success(let value): self.problem = nil; then(value)
                case .failure(let error): self.problem = "\(error)"
                }
                self.changed()
                if unsettled { self.schedule(after: 10) }
            }
        }
    }

    /// Opening a folder can wait on macOS's permission question, so it is
    /// done on `queue` and never holds up the window.
    private func watch(_ folders: [String]) {
        guard folders != watching else { return }
        watching = folders
        queue.async { [weak self] in
            let opened = folders.map { open($0, O_EVTONLY) }.filter { $0 >= 0 }
            DispatchQueue.main.async {
                guard let self, self.watching == folders else { opened.forEach { close($0) }; return }
                self.sources.forEach { $0.cancel() }
                self.sources = opened.map { fd in
                    let s = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: .write, queue: .main)
                    s.setEventHandler { [weak self] in self?.schedule() }
                    s.setCancelHandler { close(fd) }
                    s.resume()
                    return s
                }
            }
        }
    }

    func reveal(_ path: String) { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)]) }
    func editRules() { NSWorkspace.shared.open(URL(fileURLWithPath: Config.path)) }
}
