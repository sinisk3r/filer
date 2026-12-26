import AppKit
import PDFKit
import Vision

/// Reads the text inside a file, on this Mac only. Scans and photos go
/// through Apple's Vision text recognition.
enum TextReader {
    static let images: Set<String> = ["png", "jpg", "jpeg", "heic", "tiff", "webp"]
    static let plain: Set<String> = ["txt", "md", "csv", "html", "htm", "json", "xml"]
    static let documents: Set<String> = ["docx", "doc", "rtf", "odt"]
    private static let maxBytes = 100_000_000
    private static let maxPages = 30
    private static let maxScannedPages = 3

    /// nil when there is nothing readable, e.g. a password-protected PDF.
    static func read(_ path: String) -> String? {
        let url = URL(fileURLWithPath: path), ext = url.pathExtension.lowercased()
        guard let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > 0, size < maxBytes else { return nil }
        if ext == "pdf" { return pdf(url) }
        if images.contains(ext) {
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
            return recognise(image)
        }
        if plain.contains(ext) { return try? String(contentsOf: url, encoding: .utf8) }
        if documents.contains(ext) {
            // The type is given explicitly, so a mislabelled file can't be loaded as HTML.
            let type: NSAttributedString.DocumentType = ["docx": .officeOpenXML, "doc": .docFormat, "rtf": .rtf][ext] ?? .openDocument
            return try? NSAttributedString(url: url, options: [.documentType: type], documentAttributes: nil).string
        }
        return nil
    }

    private static func pdf(_ url: URL) -> String? {
        guard let doc = PDFDocument(url: url), !doc.isLocked else { return nil }
        let text = (0..<min(doc.pageCount, maxPages)).compactMap { doc.page(at: $0)?.string }.joined(separator: "\n")
        if text.filter({ !$0.isWhitespace }).count >= 20 { return text }
        let scanned = (0..<min(doc.pageCount, maxScannedPages)).compactMap { doc.page(at: $0).flatMap(render).flatMap(recognise) }
        return scanned.isEmpty ? nil : scanned.joined(separator: "\n")
    }

    private static func render(_ page: PDFPage) -> CGImage? {
        let box = page.bounds(for: .mediaBox)
        let scale = min(2.5, 4000 / max(box.width, box.height, 1))
        return page.thumbnail(of: CGSize(width: box.width * scale, height: box.height * scale), for: .mediaBox)
            .cgImage(forProposedRect: nil, context: nil, hints: nil)
    }

    private static func recognise(_ image: CGImage) -> String? {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        guard (try? VNImageRequestHandler(cgImage: image).perform([request])) != nil else { return nil }
        let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }
}
