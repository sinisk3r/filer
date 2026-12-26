// Draws every screen in light and dark, without showing a window.
// Built by tools/snapshots.sh together with the app's own sources.
import AppKit
import SwiftUI
@main struct Snapshots {
    static func main() {
        let out = CommandLine.arguments[1]
        NSApplication.shared.setActivationPolicy(.prohibited)
        let model = Model(); model.refresh()
        func wait(_ s: Double) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }
        for dark in [false, true] {
            for screen in Screen.allCases {
                let w = NSWindow(contentRect: NSRect(origin: .zero, size: Theme.size), styleMask: .borderless, backing: .buffered, defer: false)
                w.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
                let v = NSHostingView(rootView: RootView(model: model, screen: screen, words: "invoice")); w.contentView = v
                v.frame = NSRect(origin: .zero, size: Theme.size); wait(2)
                let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds)!; v.cacheDisplay(in: v.bounds, to: rep)
                try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(screen.rawValue)-\(dark ? "dark" : "light").png"))
            }
        }
    }
}
