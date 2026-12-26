import SwiftUI

struct SoftButton: ButtonStyle {
    var filled = true
    @State private var over = false
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 16).padding(.vertical, 8)
            .foregroundStyle(filled ? Theme.onViolet : Theme.violet)
            .background(filled ? Theme.violetDeep : Theme.wash, in: Capsule())
            .brightness(over && enabled ? 0.05 : 0)
            .opacity(enabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(Motion.touch, value: configuration.isPressed)
            .animation(Motion.touch, value: over)
            .onHover { over = $0 }
    }
}

/// The logo mark. Breathes slowly while Filer is watching.
struct Orb: View {
    let awake: Bool
    @State private var out = false
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        ZStack {
            if awake {
                Circle().fill(Theme.violet.opacity(0.14)).scaleEffect(out ? 1.32 : 1.0)
                Circle().fill(Theme.violet.opacity(0.16)).scaleEffect(out ? 1.16 : 1.0)
            }
            Circle().fill(LinearGradient(colors: awake ? [Theme.violet, Theme.violetDeep] : [Theme.wash, Theme.wash],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            Image(systemName: awake ? "tray.full.fill" : "tray").font(.system(size: 28, weight: .medium))
                .foregroundStyle(awake ? Theme.onViolet : Theme.violet)
                .contentTransition(.symbolEffect(.replace))
        }
        .frame(width: 76, height: 76).padding(14)
        .onAppear { if !reduce { withAnimation(Motion.breathe) { out = true } } }
        .accessibilityHidden(true)
    }
}

/// One file: icon, name, a line about it, and buttons that show on hover.
struct FileRow<Actions: View>: View {
    let path: String
    let detail: String
    @ViewBuilder var actions: () -> Actions
    @State private var over = false

    private var symbol: String {
        switch (path as NSString).pathExtension.lowercased() {
        case "pdf", "doc", "docx", "txt", "rtf": "doc.text"
        case "png", "jpg", "jpeg", "heic", "webp": "photo"
        case "xls", "xlsx", "csv": "tablecells"
        case "dmg", "pkg", "zip": "shippingbox"
        default: "doc"
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).font(.system(size: 14)).foregroundStyle(Theme.violet)
                .frame(width: 34, height: 34).background(Theme.wash, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text((path as NSString).lastPathComponent).font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.text)
                    .lineLimit(1).truncationMode(.middle)
                Text(detail).font(.system(size: 11)).foregroundStyle(Theme.quiet).lineLimit(1).truncationMode(.middle)
            }
            Spacer(minLength: 0)
            HStack(spacing: 4) { actions() }.buttonStyle(.borderless).foregroundStyle(Theme.violet).opacity(over ? 1 : 0.55)
        }
        .padding(.horizontal, 10).padding(.vertical, 7)
        .background(over ? Theme.wash.opacity(0.6) : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .animation(Motion.touch, value: over)
        .onHover { over = $0 }
        .help(path)
    }
}

struct Empty: View {
    let symbol: String, title: String, detail: String
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: symbol).font(.system(size: 28)).foregroundStyle(Theme.violet)
            Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.text)
            Text(detail).font(.system(size: 12)).foregroundStyle(Theme.quiet).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 36).padding(.horizontal, 20).arrive(1)
    }
}
