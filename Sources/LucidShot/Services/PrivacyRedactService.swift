import Foundation
import AppKit
import LucidShotCore

struct PrivacyRedactionScanResult: Sendable {
    let allFindings: [SensitiveFinding]
    let spans: [OCRTextSpan]
    let durationMs: Int
    let ocrBlocksCount: Int
}

final class PrivacyRedactService {
    /// Run 100% offline Apple Vision OCR + regex/Luhn + custom keyword sensitive data detection.
    static func scan(image: NSImage, customPatterns: [String] = []) async throws -> PrivacyRedactionScanResult {
        let ocr = try await OCRService.recognize(image: image)
        let spans = ocr.blocks.map { OCRTextSpan(text: $0.text, boundingBox: $0.boundingBox) }
        let findings = SensitiveInfoDetector.detect(in: spans, customPatterns: customPatterns)
        return PrivacyRedactionScanResult(
            allFindings: findings,
            spans: spans,
            durationMs: ocr.durationMs,
            ocrBlocksCount: ocr.blocks.count
        )
    }

    /// Render a redacted Retina NSImage using the selected style and active findings.
    static func renderRedacted(
        image: NSImage,
        findings: [SensitiveFinding],
        style: RedactionStyle
    ) -> NSImage {
        guard !findings.isEmpty,
              let cg = ScreenCaptureService.cgImage(from: image),
              let redactedCG = PrivacyRedactorCore.redact(cgImage: cg, findings: findings, style: style) else {
            return image
        }
        let logicalSize = image.size.width > 0 && image.size.height > 0
            ? image.size
            : NSSize(width: redactedCG.width, height: redactedCG.height)
        let out = NSImage(size: logicalSize)
        let rep = NSBitmapImageRep(cgImage: redactedCG)
        rep.size = logicalSize
        out.addRepresentation(rep)
        return out
    }

    /// CLI helper: offline scan + redact a local image file and write PNG output.
    static func redactFile(
        inputURL: URL,
        outputURL: URL,
        style: RedactionStyle = .mosaic,
        customPatterns: [String] = []
    ) async throws -> Int {
        guard let image = NSImage(contentsOf: inputURL) else {
            throw OCRError.invalidImage
        }
        let scan = try await scan(image: image, customPatterns: customPatterns)
        let resultImage = renderRedacted(image: image, findings: scan.allFindings, style: style)
        guard let cg = ScreenCaptureService.cgImage(from: resultImage) else {
            throw OCRError.invalidImage
        }
        let rep = NSBitmapImageRep(cgImage: cg)
        guard let pngData = rep.representation(using: .png, properties: [:]) else {
            throw OCRError.invalidImage
        }
        try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try pngData.write(to: outputURL, options: .atomic)
        return scan.allFindings.count
    }

    /// Mask matched string for safe display in the findings inspector list.
    static func maskedPreview(for text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count > 6 else { return String(repeating: "•", count: max(4, trimmed.count)) }
        let prefix = trimmed.prefix(4)
        let suffix = trimmed.suffix(2)
        return "\(prefix)••••••\(suffix)"
    }
}
