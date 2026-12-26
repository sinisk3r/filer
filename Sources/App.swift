import AppKit
import SwiftUI

/// The menu bar icon and the window under it. Everything else is in `UI`.
final class App: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var item: NSStatusItem!
    private let popover = NSPopover()
    private let model = Model()

    func applicationDidFinishLaunching(_ n: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.target = self
        item.button?.action = #selector(toggle)
        popover.behavior = .transient
        popover.delegate = self
        model.changed = { [weak self] in self?.icon() }
        model.start()
        icon()
    }

    private func icon() {
        let name = model.problem != nil ? "exclamationmark.triangle" : model.paused ? "tray" : "tray.full.fill"
        item.button?.image = NSImage(systemSymbolName: name, accessibilityDescription: "Filer")
    }

    /// Opening the app again, e.g. from Spotlight, shows the window.
    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if !popover.isShown { toggle() }
        return false
    }

    @objc private func toggle() {
        guard let button = item.button else { return }
        if popover.isShown { popover.performClose(nil); return }
        model.refresh()
        popover.contentViewController = NSHostingController(rootView: RootView(model: model))
        popover.contentSize = Theme.size
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    /// Dropped when closed, so no animation runs unseen.
    func popoverDidClose(_ n: Notification) { popover.contentViewController = nil }
}
