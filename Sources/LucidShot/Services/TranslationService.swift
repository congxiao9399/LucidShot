import Foundation
import AppKit
import CoreGraphics
import LucidShotCore

struct TranslatedBlock: Identifiable, Sendable {
    let id = UUID()
    let original: String
    let translated: String
    let boundingBox: CGRect // Vision 归一化坐标（左下原点）
}

struct ImageTranslationResult {
    let originalText: String
    let translatedText: String
    let blocks: [TranslatedBlock]
    let overlayImage: NSImage?
    let engineDescription: String
}

enum TranslationError: LocalizedError {
    case noTextDetected
    case networkError(String)
    case parseError

    var errorDescription: String? {
        switch self {
        case .noTextDetected:
            return L10n.tr("No translatable text detected in the image.")
        case .networkError(let msg):
            return L10n.tr("Translation request failed: {message}", ["message": msg])
        case .parseError:
            return L10n.tr("Failed to parse translation response.")
        }
    }
}

final class TranslationService {
    /// 翻译纯文本（免 API Key，使用 Google 翻译公共接口）
    static func translateText(_ text: String, targetLang: TranslationTargetLanguage) async throws -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }

        var comps = URLComponents(string: "https://translate.googleapis.com/translate_a/single")!
        comps.queryItems = [
            URLQueryItem(name: "client", value: "gtx"),
            URLQueryItem(name: "sl", value: "auto"),
            URLQueryItem(name: "tl", value: targetLang.rawValue),
            URLQueryItem(name: "dt", value: "t"),
            URLQueryItem(name: "q", value: trimmed)
        ]
        guard let url = comps.url else { throw TranslationError.parseError }

        var req = URLRequest(url: url)
        req.timeoutInterval = 18
        req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)", forHTTPHeaderField: "User-Agent")

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await SharedNetworkSession.session.data(for: req)
        } catch {
            throw TranslationError.networkError(error.localizedDescription)
        }

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw TranslationError.networkError("HTTP \(http.statusCode)")
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [Any],
              let sentences = json.first as? [Any] else {
            throw TranslationError.parseError
        }

        var output = ""
        for item in sentences {
            if let pair = item as? [Any], let translatedPart = pair.first as? String {
                output += translatedPart
            }
        }
        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 完整图片翻译：本地 Vision OCR + 批量翻译 + 原位译图渲染
    static func translateImageFast(
        _ image: NSImage,
        targetLang: TranslationTargetLanguage
    ) async throws -> ImageTranslationResult {
        let ocr = try await OCRService.recognize(image: image)
        guard !ocr.blocks.isEmpty else {
            throw TranslationError.noTextDetected
        }

        // 将各 OCR 行合并批量翻译（通过换行符对齐，大幅提速并保持上下文）
        let separator = "\n"
        let batchText = ocr.blocks.map(\.text).joined(separator: separator)
        let translatedFull = try await translateText(batchText, targetLang: targetLang)
        let translatedLines = translatedFull.components(separatedBy: .newlines)

        var blocks: [TranslatedBlock] = []
        if translatedLines.count == ocr.blocks.count {
            for (idx, blk) in ocr.blocks.enumerated() {
                blocks.append(TranslatedBlock(
                    original: blk.text,
                    translated: translatedLines[idx],
                    boundingBox: blk.boundingBox
                ))
            }
        } else {
            // 若翻译引擎合并/拆分了行数，逐条并发翻译小批（最多前 40 块）以保证原位贴合精确
            let limited = Array(ocr.blocks.prefix(40))
            blocks = try await withThrowingTaskGroup(of: (Int, TranslatedBlock).self) { group in
                for (i, blk) in limited.enumerated() {
                    group.addTask {
                        let t = (try? await translateText(blk.text, targetLang: targetLang)) ?? blk.text
                        return (i, TranslatedBlock(original: blk.text, translated: t, boundingBox: blk.boundingBox))
                    }
                }
                var indexed: [(Int, TranslatedBlock)] = []
                for try await pair in group {
                    indexed.append(pair)
                }
                return indexed.sorted(by: { $0.0 < $1.0 }).map(\.1)
            }
        }

        let overlay = renderOverlayImage(original: image, blocks: blocks)
        return ImageTranslationResult(
            originalText: ocr.fullText,
            translatedText: translatedFull.isEmpty ? blocks.map(\.translated).joined(separator: "\n") : translatedFull,
            blocks: blocks,
            overlayImage: overlay,
            engineDescription: L10n.tr("Apple Vision OCR + Fast Translation (In-Place)")
        )
    }

    /// AI 大模型识图翻译（上下文更准确，适合复杂界面、表格与专业文档）
    @MainActor
    static func translateImageWithAI(
        _ image: NSImage,
        targetLang: TranslationTargetLanguage
    ) async throws -> ImageTranslationResult {
        let ocr = try? await OCRService.recognize(image: image)
        let prompt = """
        Accurately translate all visible text in this image into \(targetLang.displayName).
        Requirements:
        1. Stay faithful to the original meaning with natural, domain-accurate phrasing;
        2. Preserve the original hierarchy, lists, or paragraph structure whenever possible;
        3. Output only the translation with no preamble.
        """
        let response = try await AIVisionService.completeOnce(image: image, prompt: prompt)
        return ImageTranslationResult(
            originalText: ocr?.fullText ?? L10n.tr("(AI Vision Direct Translation)"),
            translatedText: response,
            blocks: [],
            overlayImage: nil,
            engineDescription: L10n.tr("AI Multimodal Translation ({model})", ["model": AppSettings.shared.aiModel])
        )
    }

    // MARK: - 原位覆盖译图渲染（自适应背景采色 + WCAG 对比度文字）

    static func renderOverlayImage(original: NSImage, blocks: [TranslatedBlock]) -> NSImage? {
        guard let cg = ScreenCaptureService.cgImage(from: original) else { return nil }
        let pw = cg.width
        let ph = cg.height
        let scale = max(1.0, CGFloat(pw) / max(1.0, original.size.width))

        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pw,
            pixelsHigh: ph,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )
        guard let bitmapRep = rep, let nsCtx = NSGraphicsContext(bitmapImageRep: bitmapRep) else {
            return nil
        }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsCtx
        let ctx = nsCtx.cgContext

        // 1. 先绘制原始图像（AppKit 位图上下文原点在左下，正好与 Vision boundingBox 一致！）
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: pw, height: ph))

        let sourceRep = NSBitmapImageRep(cgImage: cg)

        // 2. 逐块覆盖背景与译文
        for blk in blocks {
            let b = blk.boundingBox
            let padX = max(4.0 * scale, b.width * CGFloat(pw) * 0.03)
            let padY = max(2.5 * scale, b.height * CGFloat(ph) * 0.08)

            var box = CGRect(
                x: b.minX * CGFloat(pw) - padX,
                y: b.minY * CGFloat(ph) - padY,
                width: b.width * CGFloat(pw) + padX * 2,
                height: b.height * CGFloat(ph) + padY * 2
            )
            box = box.intersection(CGRect(x: 0, y: 0, width: pw, height: ph))
            guard box.width >= 8, box.height >= 8 else { continue }

            // 采样外缘背景色
            let bgColor = sampleEdgeBackgroundColor(in: sourceRep, box: box, imageHeight: ph)
            let fgColor = contrastingTextColor(for: bgColor)

            // 绘制圆角背景覆盖原文
            let radius = min(6 * scale, box.height * 0.25)
            let bgPath = CGPath(roundedRect: box, cornerWidth: radius, cornerHeight: radius, transform: nil)
            ctx.saveGState()
            ctx.setFillColor(bgColor.withAlphaComponent(0.95).cgColor)
            ctx.addPath(bgPath)
            ctx.fillPath()
            ctx.restoreGState()

            // 自动适配字号将译文居中绘制进框内
            drawFittedText(blk.translated, in: box.insetBy(dx: 3 * scale, dy: 1 * scale), color: fgColor)
        }

        NSGraphicsContext.restoreGraphicsState()

        let out = NSImage(size: original.size)
        bitmapRep.size = original.size
        out.addRepresentation(bitmapRep)
        return out
    }

    private static func sampleEdgeBackgroundColor(in rep: NSBitmapImageRep, box: CGRect, imageHeight: Int) -> NSColor {
        let w = rep.pixelsWide
        let h = rep.pixelsHigh
        // NSBitmapImageRep.colorAt(x:y:) 的 y 是从顶部向下的
        let topY = max(0, min(h - 1, imageHeight - 1 - Int(box.maxY)))
        let bottomY = max(0, min(h - 1, imageHeight - 1 - Int(box.minY)))
        let leftX = max(0, min(w - 1, Int(box.minX)))
        let rightX = max(0, min(w - 1, Int(box.maxX)))

        let samplePts = [
            (leftX, topY),
            (rightX, topY),
            (leftX, bottomY),
            (rightX, bottomY),
            ((leftX + rightX) / 2, topY),
            ((leftX + rightX) / 2, bottomY)
        ]

        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        var count: CGFloat = 0
        for (sx, sy) in samplePts {
            if let c = rep.colorAt(x: sx, y: sy)?.usingColorSpace(.sRGB) {
                r += c.redComponent
                g += c.greenComponent
                b += c.blueComponent
                count += 1
            }
        }
        guard count > 0 else { return NSColor(white: 0.96, alpha: 1) }
        return NSColor(srgbRed: r / count, green: g / count, blue: b / count, alpha: 1)
    }

    private static func contrastingTextColor(for bg: NSColor) -> NSColor {
        let srgb = bg.usingColorSpace(.sRGB) ?? bg
        let luminance = 0.299 * srgb.redComponent + 0.587 * srgb.greenComponent + 0.114 * srgb.blueComponent
        return luminance > 0.56 ? NSColor(white: 0.08, alpha: 1) : NSColor(white: 0.98, alpha: 1)
    }

    private static func drawFittedText(_ text: String, in rect: CGRect, color: NSColor) {
        guard rect.width > 4, rect.height > 4 else { return }
        var fontSize = min(max(10, rect.height * 0.72), 64)
        let style = NSMutableParagraphStyle()
        style.alignment = .left
        style.lineBreakMode = .byWordWrapping

        var bestFont = NSFont.systemFont(ofSize: fontSize, weight: .medium)
        while fontSize > 8 {
            let font = NSFont.systemFont(ofSize: fontSize, weight: .medium)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .paragraphStyle: style
            ]
            let measured = (text as NSString).boundingRect(
                with: NSSize(width: rect.width, height: CGFloat.greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: attrs
            )
            if measured.height <= rect.height * 1.12 {
                bestFont = font
                break
            }
            fontSize -= 1.5
        }

        let finalAttrs: [NSAttributedString.Key: Any] = [
            .font: bestFont,
            .foregroundColor: color,
            .paragraphStyle: style
        ]
        let measured = (text as NSString).boundingRect(
            with: NSSize(width: rect.width, height: rect.height * 1.2),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: finalAttrs
        )
        let drawRect = CGRect(
            x: rect.minX,
            y: rect.midY - min(rect.height, measured.height) / 2,
            width: rect.width,
            height: min(rect.height, measured.height + 2)
        )
        (text as NSString).draw(with: drawRect, options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: finalAttrs)
    }
}
