import SwiftUI

/// Every colour, spacing and motion value in one place. Screens use these
/// names only, so a new look means editing this file.
enum Theme {
    static let size = CGSize(width: 400, height: 560)
    static let radius: CGFloat = 16
    static let gap: CGFloat = 12
    static let edge: CGFloat = 20

    static let violet = pair(0x6D4AF0, 0xA78BFA)
    static let violetDeep = pair(0x5230D6, 0x7C5CFC)
    static let wash = pair(0xEEE9FF, 0x2C2446)
    static let background = pair(0xFAF8FF, 0x14111E)
    static let card = pair(0xFFFFFF, 0x1F1A2E)
    static let line = pair(0xE9E3FA, 0x2F2844)
    static let text = pair(0x221A3D, 0xF1EDFF)
    static let quiet = pair(0x6C6485, 0xA9A0C4)
    static let warning = pair(0xA85B00, 0xF5B95F)
    /// Text on a violet fill.
    static let onViolet = Color.white

    private static func pair(_ light: Int, _ dark: Int) -> Color {
        func ns(_ h: Int) -> NSColor {
            NSColor(srgbRed: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: 1)
        }
        return Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? ns(dark) : ns(light) })
    }
}

enum Motion {
    /// Things arriving or moving.
    static let settle = Animation.spring(response: 0.55, dampingFraction: 0.82)
    /// Direct replies to a click or hover.
    static let touch = Animation.spring(response: 0.3, dampingFraction: 0.75)
    static let breathe = Animation.easeInOut(duration: 3.2).repeatForever(autoreverses: true)
    /// Used instead of any of the above when Reduce Motion is on.
    static let still = Animation.easeOut(duration: 0.15)
}

/// Fades in while rising into place, each item a little after the last.
private struct Arrive: ViewModifier {
    let order: Int
    @State private var here = false
    @Environment(\.accessibilityReduceMotion) private var reduce

    func body(content: Content) -> some View {
        content.opacity(here ? 1 : 0).offset(y: here || reduce ? 0 : 14)
            .onAppear {
                withAnimation(reduce ? Motion.still : Motion.settle.delay(Double(min(order, 8)) * 0.05)) { here = true }
            }
    }
}

extension View {
    func arrive(_ order: Int = 0) -> some View { modifier(Arrive(order: order)) }

    func card() -> some View {
        padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).strokeBorder(Theme.line))
    }
}
