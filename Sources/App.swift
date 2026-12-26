import AppKit

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var item: NSStatusItem!
    private var sources: [DispatchSourceFileSystemObject] = []
    private var watching: [String] = []
    private let queue = DispatchQueue(label: "filer.work")
    private var pending = false
    private var problem: String?

    func applicationDidFinishLaunching(_ n: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu(); menu.delegate = self; item.menu = menu
        _ = try? Config.load()   // creates the starter rules on first run
        icon()
        // New files arrive as folder events. The timer is for age rules.
        Timer.scheduledTimer(withTimeInterval: 1800, repeats: true) { [weak self] _ in self?.schedule() }
        schedule()
    }

    private func icon() {
        let name = problem != nil ? "exclamationmark.triangle" : Store.paused ? "tray" : "tray.full.fill"
        item.button?.image = NSImage(systemSymbolName: name, accessibilityDescription: "Filer")
    }

    private func watch(_ folders: [String]) {
        guard folders != watching else { return }
        sources.forEach { $0.cancel() }; sources = []; watching = folders
        for folder in folders {
            let fd = open(folder, O_EVTONLY)
            guard fd >= 0 else { problem = "Cannot watch \(folder)"; continue }
            let s = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: .write, queue: .main)
            s.setEventHandler { [weak self] in self?.schedule() }
            s.setCancelHandler { close(fd) }
            s.resume(); sources.append(s)
        }
    }

    /// Several events close together make one run.
    private func schedule(after delay: TimeInterval = 2) {
        guard !Store.paused, !pending else { return }
        pending = true
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in self?.work() }
    }

    private func work() {
        pending = false
        guard !Store.paused else { return }
        problem = nil
        do {
            let engine = Engine(try Config.load())
            watch(engine.config.watched)
            queue.async { [weak self] in
                var issue: String?, busy = false
                do {
                    issue = try engine.run().problems.first
                    // Written to in the last moments: look again shortly.
                    busy = engine.config.watched.flatMap(engine.candidates).contains {
                        let d = (try? FileManager.default.attributesOfItem(atPath: $0))?[.modificationDate] as? Date
                        return d.map { abs($0.timeIntervalSinceNow) < 10 } ?? false
                    }
                } catch { issue = "\(error)" }
                DispatchQueue.main.async { self?.problem = issue; self?.icon(); if busy { self?.schedule(after: 10) } }
            }
        } catch { problem = "\(error)" }
        icon()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func add(_ title: String, _ action: Selector?, _ object: Any? = nil) {
            let i = NSMenuItem(title: title, action: action, keyEquivalent: "")
            i.target = self; i.representedObject = object; menu.addItem(i)
        }
        add(problem.map { "Problem: \($0)" } ?? (Store.paused ? "Paused: nothing is being moved" : "Watching \(watching.count) folders"), nil)
        add(Store.paused ? "Start filing" : "Pause", #selector(toggle))
        menu.addItem(.separator())
        add("Find a document…", #selector(find))
        let recent = ((try? Store.moves()) ?? []).filter { !$0.undone }.suffix(6).reversed()
        if !recent.isEmpty {
            menu.addItem(.separator())
            for m in recent { add("\((m.to as NSString).lastPathComponent)  (\(m.rule))", #selector(reveal(_:)), m.to) }
            add("Undo last", #selector(undo))
        }
        menu.addItem(.separator())
        add("Edit rules", #selector(edit))
        add("Quit", #selector(quit))
    }

    @objc private func toggle() { Store.paused.toggle(); icon(); schedule(after: 0.1) }
    @objc private func quit() { NSApp.terminate(nil) }
    @objc private func edit() { NSWorkspace.shared.open(URL(fileURLWithPath: Config.path)) }
    @objc private func reveal(_ i: NSMenuItem) {
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: i.representedObject as! String)])
    }
    @objc private func undo() {
        queue.async { [weak self] in
            var message: String?
            do { _ = try Engine.undo() } catch { message = "\(error)" }
            DispatchQueue.main.async { if let message { self?.say("Could not undo", message) } }
        }
    }
    @objc private func find() {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert(); a.messageText = "Find a document"
        a.informativeText = "Words in the name or inside the file, e.g. car policy"
        let f = NSTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24)); a.accessoryView = f
        a.addButton(withTitle: "Find"); a.addButton(withTitle: "Cancel"); a.window.initialFirstResponder = f
        guard a.runModal() == .alertFirstButtonReturn else { return }
        let words = f.stringValue
        queue.async { [weak self] in
            let result = Result { try Engine(try Config.load()).find(words) }
            DispatchQueue.main.async {
                switch result {
                case .success(let hits) where hits.isEmpty: self?.say("Nothing found", words)
                case .success(let hits): NSWorkspace.shared.activateFileViewerSelecting(hits.map { URL(fileURLWithPath: $0) })
                case .failure(let e): self?.say("Search failed", "\(e)")
                }
            }
        }
    }
    private func say(_ title: String, _ text: String) {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert(); a.messageText = title; a.informativeText = text; a.runModal()
    }
}
