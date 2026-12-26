// Makes sample documents: fixtures <folder>
import AppKit
import PDFKit
let dir = CommandLine.arguments[1] + "/"
func picture(_ s: String) -> NSImage {
    NSImage(size: NSSize(width: 1000, height: 600), flipped: false) { r in
        NSColor.white.setFill(); r.fill()
        s.draw(at: NSPoint(x: 60, y: 300), withAttributes: [.font: NSFont.systemFont(ofSize: 44), .foregroundColor: NSColor.black]); return true }
}
func png(_ s: String, _ n: String) { try! NSBitmapImageRep(data: picture(s).tiffRepresentation!)!.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: dir + n)) }
func textPDF(_ s: String, _ n: String, password: String? = nil) {
    var box = CGRect(x: 0, y: 0, width: 600, height: 400)
    let info = password.map { [kCGPDFContextUserPassword: $0, kCGPDFContextOwnerPassword: $0] as CFDictionary }
    let c = CGContext(URL(fileURLWithPath: dir + n) as CFURL, mediaBox: &box, info)!
    c.beginPDFPage(nil); NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
    s.draw(at: NSPoint(x: 40, y: 200), withAttributes: [.font: NSFont.systemFont(ofSize: 16)]); c.endPDFPage(); c.closePDF()
}
textPDF("Certificate cum Policy Schedule and Tax Invoice for Example Car", "abc1.pdf")
textPDF("Tax Invoice GSTIN 36AAA sold by Example", "OD123.pdf")
textPDF("Tax Invoice secret", "locked.pdf", password: "x")
textPDF("Locked statement", "E-Statement Nov.pdf", password: "x")
textPDF("Notes about gardening and roses", "notes.pdf")
let scan = PDFDocument(); scan.insert(PDFPage(image: picture("TAX INVOICE No 4471 Zebra Traders"))!, at: 0); scan.write(to: URL(fileURLWithPath: dir + "scan001.pdf"))
png("Discharge Summary City Hospital", "IMG_2001.png")
png("Tax Invoice inside a screenshot", "Screenshot 2026-12-26 at 1.00.00 PM.png")
