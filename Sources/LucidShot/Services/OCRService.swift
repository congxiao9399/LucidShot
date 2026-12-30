import Foundation
import AppKit
import LucidShotCore

struct OCRBlock: Identifiable, Codable, Sendable {
    let id: UUID
    let text: String
    /// Vision 归一化坐标（左下角原点，范围 0...1）
    let boundingBox: CGRect
    let confidence: Float

    init(id: UUID = UUID(), text: String, boundingBox: CGRect, confidence: Float) {
        self.id = id
        self.text = text
        self.boundingBox = boundingBox
        self.confidence = confidence
    }
}

struct OCRResult: Codable, Sendable {
    let blocks: [OCRBlock]
    let fullText: String
    let durationMs: Int
}

enum OCRError: LocalizedError {
    case invalidImage
    case visionFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidImage:
            return L10n.tr("Failed to read screenshot image data.")
        case .visionFailed(let msg):
            return L10n.tr("OCR failed: {message}", ["message": msg])
        }
    }
}

final class OCRService {
    /// 通过瞬态子进程调用 Apple Vision 离线高精度 OCR，主进程零常驻 ML 内存占用
    static func recognize(image: NSImage) async throws -> OCRResult {
        guard let cgImage = ScreenCaptureService.cgImage(from: image) else {
            throw OCRError.invalidImage
        }
        return try await VisionWorker.recognizeText(cgImage: cgImage)
    }

    /// 直接对磁盘图片文件执行离线 OCR（零二次拷贝，供历史画廊后台建索引使用）
    static func recognize(fileURL: URL, serialForBackground: Bool = true) async throws -> OCRResult {
        try await VisionWorker.recognizeText(fileURL: fileURL, serialForBackground: serialForBackground)
    }
}
