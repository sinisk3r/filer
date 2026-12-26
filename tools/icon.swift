// Draws the logo. Usage: icon <iconset folder> <logo.png>
// The mark: a sheet settling into a tray, on violet.
import AppKit

func draw(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let g = NSGraphicsContext(bitmapImageRep: rep)!, c = g.cgContext
    c.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024)
    func rgb(_ hex: Int, _ a: CGFloat = 1) -> CGColor {
        CGColor(red: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: a) }
    func gradient(_ a: CGColor, _ b: CGColor, _ from: CGPoint, _ to: CGPoint) {
        c.drawLinearGradient(CGGradient(colorsSpace: nil, colors: [a, b] as CFArray, locations: nil)!, start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]) }
    func round(_ r: CGRect, _ k: CGFloat) -> CGPath { CGPath(roundedRect: r, cornerWidth: k, cornerHeight: k, transform: nil) }

    // Tile
    c.saveGState(); c.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: rgb(0x2A1466, 0.35))
    c.addPath(round(CGRect(x: 100, y: 100, width: 824, height: 824), 186)); c.setFillColor(rgb(0x7C5CFC)); c.fillPath(); c.restoreGState()
    c.saveGState(); c.addPath(round(CGRect(x: 100, y: 100, width: 824, height: 824), 186)); c.clip()
    gradient(rgb(0xB9A3FF), rgb(0x5B34E0), CGPoint(x: 300, y: 924), CGPoint(x: 700, y: 100))
    c.restoreGState()

    // Back sheet, then front sheet
    c.saveGState(); c.translateBy(x: 512, y: 560); c.rotate(by: 0.14)
    c.addPath(round(CGRect(x: -150, y: -190, width: 330, height: 400), 40)); c.setFillColor(rgb(0xFFFFFF, 0.38)); c.fillPath(); c.restoreGState()
    c.saveGState(); c.setShadow(offset: CGSize(width: 0, height: -8), blur: 30, color: rgb(0x2A1466, 0.3))
    c.addPath(round(CGRect(x: 347, y: 370, width: 330, height: 400), 40)); c.setFillColor(rgb(0xFFFFFF)); c.fillPath(); c.restoreGState()
    c.setFillColor(rgb(0xCFC2FF))
    for (y, w) in [(690, 210), (630, 210), (570, 130)] { c.addPath(round(CGRect(x: 407, y: y, width: w, height: 26), 13)) }
    c.fillPath()

    // Tray front, with a dip in the middle
    let t = CGMutablePath()
    t.move(to: CGPoint(x: 262, y: 520)); t.addLine(to: CGPoint(x: 392, y: 520))
    t.addCurve(to: CGPoint(x: 512, y: 440), control1: CGPoint(x: 440, y: 520), control2: CGPoint(x: 430, y: 440))
    t.addCurve(to: CGPoint(x: 632, y: 520), control1: CGPoint(x: 594, y: 440), control2: CGPoint(x: 584, y: 520))
    t.addLine(to: CGPoint(x: 762, y: 520))
    t.addArc(tangent1End: CGPoint(x: 802, y: 520), tangent2End: CGPoint(x: 802, y: 480), radius: 40)
    t.addArc(tangent1End: CGPoint(x: 802, y: 250), tangent2End: CGPoint(x: 512, y: 250), radius: 84)
    t.addArc(tangent1End: CGPoint(x: 222, y: 250), tangent2End: CGPoint(x: 222, y: 480), radius: 84)
    t.addArc(tangent1End: CGPoint(x: 222, y: 520), tangent2End: CGPoint(x: 262, y: 520), radius: 40)
    t.closeSubpath()
    c.saveGState(); c.setShadow(offset: CGSize(width: 0, height: 6), blur: 36, color: rgb(0x2A1466, 0.4)); c.addPath(t); c.setFillColor(rgb(0xE9E2FF)); c.fillPath(); c.restoreGState()
    c.saveGState(); c.addPath(t); c.clip(); gradient(rgb(0xFFFFFF), rgb(0xD5C8FF), CGPoint(x: 512, y: 520), CGPoint(x: 512, y: 250)); c.restoreGState()
    g.flushGraphics()
    return rep.representation(using: .png, properties: [:])!
}
let set = CommandLine.arguments[1]
try FileManager.default.createDirectory(atPath: set, withIntermediateDirectories: true)
for s in [16, 32, 128, 256, 512] {
    try draw(s).write(to: URL(fileURLWithPath: "\(set)/icon_\(s)x\(s).png"))
    try draw(s * 2).write(to: URL(fileURLWithPath: "\(set)/icon_\(s)x\(s)@2x.png"))
}
try draw(512).write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
