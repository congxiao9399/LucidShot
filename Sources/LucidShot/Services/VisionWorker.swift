import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import Vision
import Darwin
import LucidShotCore

/// 独立瞬态 Vision 子进程调度器：
/// 将 Apple Vision（OCR / 二维码）隔离到短生命周期子进程执行，任务完成立刻 exit(0)，
/// 让 macOS 内核 100% 回收 ~120-150 MB 的 Espresso / CoreML / Metal / IOSurface 常驻内存，
/// 使主菜单栏进程终身保持 ~15 MB 超轻量占用。
enum VisionWorker {
    private static let workerQueue = DispatchQueue(
        label: "io.github.congxiao9399.LucidShot.visionWorker",
        qos: .userInitiated,
        attributes: .concurrent
    )
    private static let historyOCRQueue = DispatchQueue(
        label: "io.github.congxiao9399.LucidShot.historyOCRSerial",
        qos: .utility
    )

    // MARK: - 子进程入口（在 main.swift 初始化 NSApplication 之前调用，零 AppKit / 零 WindowServer 开销）

    static func runAndExitIfWorkerMode() {
        let args = CommandLine.arguments
        guard args.count >= 3 else { return }

        if args[1] == "--worker-ocr" {
            let path = args[2]
            let code = executeOCRWorker(imagePath: path)
            Darwin.exit(code)
        } else if args[1] == "--worker-barcode" {
            let path = args[2]
            let code = executeBarcodeWorker(imagePath: path)
            Darwin.exit(code)
        }
    }

    private static func loadCGImage(atPath path: String) -> CGImage? {
        let url = URL(fileURLWithPath: path)
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(src, 0, nil)
    }

    private static func executeOCRWorker(imagePath: String) -> Int32 {
        autoreleasepool {
            guard let cgImage = loadCGImage(atPath: imagePath) else {
                return 2
            }
            let start = CFAbsoluteTimeGetCurrent()
            var recognizedBlocks: [OCRBlock] = []
            var requestError: Error?

            let request = VNRecognizeTextRequest { req, err in
                if let err = err {
                    requestError = err
                    return
                }
                guard let observations = req.results as? [VNRecognizedTextObservation] else { return }
                for obs in observations {
                    guard let top = obs.topCandidates(1).first else { continue }
                    let cleaned = top.string.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !cleaned.isEmpty else { continue }
                    recognizedBlocks.append(OCRBlock(
                        text: cleaned,
                        boundingBox: obs.boundingBox,
                        confidence: top.confidence
                    ))
                }
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.automaticallyDetectsLanguage = true
            request.recognitionLanguages = ["zh-Hans", "zh-Hant", "en-US", "ja-JP", "ko-KR"]

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                fputs(error.localizedDescription, stderr)
                return 3
            }
            if let err = requestError {
                fputs(err.localizedDescription, stderr)
                return 4
            }

            let sorted = recognizedBlocks.sorted { a, b in
                let yDiff = abs(a.boundingBox.midY - b.boundingBox.midY)
                let avgH = (a.boundingBox.height + b.boundingBox.height) * 0.45
                if yDiff < max(0.015, avgH) {
                    return a.boundingBox.minX < b.boundingBox.minX
                }
                return a.boundingBox.midY > b.boundingBox.midY
            }

            var lines: [String] = []
            var currentLine = ""
            var lastBox: CGRect?

            for block in sorted {
                if let prev = lastBox {
                    let sameRow = abs(block.boundingBox.midY - prev.midY) < max(0.012, min(block.boundingBox.height, prev.height) * 0.55)
                    if sameRow && block.boundingBox.minX >= prev.maxX - 0.02 {
                        let gap = block.boundingBox.minX - prev.maxX
                        currentLine += (gap > 0.04 ? "    " : " ") + block.text
                    } else {
                        if !currentLine.isEmpty { lines.append(currentLine) }
                        currentLine = block.text
                    }
                } else {
                    currentLine = block.text
                }
                lastBox = block.boundingBox
            }
            if !currentLine.isEmpty { lines.append(currentLine) }

            let ms = Int((CFAbsoluteTimeGetCurrent() - start) * 1000)
            let result = OCRResult(blocks: sorted, fullText: lines.joined(separator: "\n"), durationMs: ms)
            guard let json = try? JSONEncoder().encode(result) else { return 5 }
            FileHandle.standardOutput.write(json)
            return 0
        }
    }

    private static func executeBarcodeWorker(imagePath: String) -> Int32 {
        autoreleasepool {
            guard let cgImage = loadCGImage(atPath: imagePath) else {
                FileHandle.standardOutput.write(Data("[]".utf8))
                return 0
            }
            var results: [DetectedBarcode] = []
            let request = VNDetectBarcodesRequest { req, _ in
                guard let observations = req.results as? [VNBarcodeObservation] else { return }
                var seen = Set<String>()
                for obs in observations {
                    guard let payload = obs.payloadStringValue?.trimmingCharacters(in: .whitespacesAndNewlines),
                          !payload.isEmpty,
                          seen.insert(payload).inserted else {
                        continue
                    }
                    let sym = obs.symbology.rawValue
                        .replacingOccurrences(of: "VNBarcodeSymbology", with: "")
                    results.append(DetectedBarcode(payload: payload, symbology: sym))
                }
            }
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try? handler.perform([request])
            let json = (try? JSONEncoder().encode(results)) ?? Data("[]".utf8)
            FileHandle.standardOutput.write(json)
            return 0
        }
    }

    // MARK: - 主进程调用方（零 Vision 加载）

    private static var executableURL: URL {
        if let url = Bundle.main.executableURL {
            return url
        }
        return URL(fileURLWithPath: CommandLine.arguments[0])
    }

    /// 将 CGImage 极速写成临时图片供子进程读取（支持高速 JPEG 或无损 PNG）
    private static func writeTempImage(_ cgImage: CGImage, lossyFast: Bool) -> URL? {
        let ext = lossyFast ? "jpg" : "png"
        let tmp = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("lucidshot_vis_\(UUID().uuidString).\(ext)")
        let uti = (lossyFast ? UTType.jpeg : UTType.png).identifier as CFString
        guard let dest = CGImageDestinationCreateWithURL(tmp as CFURL, uti, 1, nil) else { return nil }
        if lossyFast {
            CGImageDestinationAddImage(dest, cgImage, [kCGImageDestinationLossyCompressionQuality: 0.90] as CFDictionary)
        } else {
            CGImageDestinationAddImage(dest, cgImage, nil)
        }
        guard CGImageDestinationFinalize(dest) else {
            try? FileManager.default.removeItem(at: tmp)
            return nil
        }
        return tmp
    }

    private static func runWorker(flag: String, fileURL: URL, serial: Bool = false) async throws -> Data {
        let exec = executableURL
        let queue = serial ? historyOCRQueue : workerQueue
        let procBox = ProcessBox()

        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { cont in
                queue.async {
                    if Task.isCancelled {
                        cont.resume(throwing: CancellationError())
                        return
                    }
                    let proc = Process()
                    proc.executableURL = exec
                    proc.arguments = [flag, fileURL.path]
                    let outPipe = Pipe()
                    let errPipe = Pipe()
                    proc.standardOutput = outPipe
                    proc.standardError = errPipe
                    procBox.set(proc)

                    do {
                        try proc.run()
                    } catch {
                        procBox.clear()
                        cont.resume(throwing: error)
                        return
                    }

                    let stdoutData = outPipe.fileHandleForReading.readDataToEndOfFile()
                    let stderrData = errPipe.fileHandleForReading.readDataToEndOfFile()
                    proc.waitUntilExit()
                    procBox.clear()

                    if Task.isCancelled {
                        cont.resume(throwing: CancellationError())
                    } else if proc.terminationStatus == 0 {
                        cont.resume(returning: stdoutData)
                    } else {
                        let msg = String(data: stderrData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                        cont.resume(throwing: OCRError.visionFailed(msg.isEmpty ? L10n.tr("Worker exited with code {code}", ["code": "\(proc.terminationStatus)"]) : msg))
                    }
                }
            }
        } onCancel: {
            procBox.terminateIfRunning()
        }
    }

    static func recognizeText(fileURL: URL, serialForBackground: Bool = false) async throws -> OCRResult {
        let data = try await runWorker(flag: "--worker-ocr", fileURL: fileURL, serial: serialForBackground)
        return try JSONDecoder().decode(OCRResult.self, from: data)
    }

    static func recognizeText(cgImage: CGImage) async throws -> OCRResult {
        guard let tmp = writeTempImage(cgImage, lossyFast: false) else {
            throw OCRError.invalidImage
        }
        defer { try? FileManager.default.removeItem(at: tmp) }
        return try await recognizeText(fileURL: tmp, serialForBackground: false)
    }

    static func detectBarcodes(cgImage: CGImage) async -> [DetectedBarcode] {
        guard let tmp = writeTempImage(cgImage, lossyFast: true) else { return [] }
        defer { try? FileManager.default.removeItem(at: tmp) }
        guard let data = try? await runWorker(flag: "--worker-barcode", fileURL: tmp, serial: false),
              let decoded = try? JSONDecoder().decode([DetectedBarcode].self, from: data) else {
            return []
        }
        return decoded
    }
}

private final class ProcessBox: @unchecked Sendable {
    private let lock = NSLock()
    private var process: Process?

    func set(_ p: Process) {
        lock.withLock { process = p }
    }

    func clear() {
        lock.withLock { process = nil }
    }

    func terminateIfRunning() {
        let p = lock.withLock { process }
        if let p = p, p.isRunning {
            p.terminate()
        }
    }
}
