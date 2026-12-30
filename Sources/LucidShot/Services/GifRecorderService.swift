import Foundation
import AppKit
import CoreGraphics
import ImageIO
import ScreenCaptureKit
import UniformTypeIdentifiers
import LucidShotCore

struct RecordedGifResult: Sendable {
    let fileURL: URL
    let frameCount: Int
    let durationSeconds: Double
    let pixelWidth: Int
    let pixelHeight: Int
    let fileSizeBytes: Int64
    let fps: Int

    var formattedSize: String {
        let mb = Double(fileSizeBytes) / (1024.0 * 1024.0)
        if mb >= 1.0 {
            return String(format: "%.2f MB", mb)
        }
        let kb = Double(fileSizeBytes) / 1024.0
        return String(format: "%.0f KB", kb)
    }

    var formattedDuration: String {
        L10n.tr("{sec}s", ["sec": String(format: "%.1f", durationSeconds)])
    }
}

enum GifEncodeError: LocalizedError {
    case noFrames
    case destinationFailed
    case finalizeFailed

    var errorDescription: String? {
        switch self {
        case .noFrames:          return L10n.tr("Not enough frames captured to create a GIF.")
        case .destinationFailed: return L10n.tr("Unable to create GIF output file.")
        case .finalizeFailed:    return L10n.tr("Failed to finalize GIF encoding.")
        }
    }
}

/// 线程安全、零外部依赖的高清区域 GIF 录制与 ImageIO 编码引擎
final class GifRecorderEngine: @unchecked Sendable {
    private let displayID: CGDirectDisplayID
    private let flippedRect: CGRect
    private let backingScale: CGFloat
    private let maxOutputWidth: Int = 960
    private let maxFrames: Int = 450 // 15fps 下最多 30 秒，严格控制内存占用

    private let lock = NSLock()
    private var cachedFilter: SCContentFilter?
    private var frames: [(image: CGImage, delay: Double)] = []
    private var lastFrameFingerprint: UInt64?
    private var lastFrameTime: CFAbsoluteTime?
    private var outputPixelW: Int = 0
    private var outputPixelH: Int = 0

    init(displayID: CGDirectDisplayID, flippedRect: CGRect, backingScale: CGFloat) {
        self.displayID = displayID
        self.flippedRect = flippedRect
        self.backingScale = backingScale

        let rawW = max(2, Int(round(flippedRect.width * backingScale)))
        let rawH = max(2, Int(round(flippedRect.height * backingScale)))
        if rawW > maxOutputWidth {
            let ratio = Double(maxOutputWidth) / Double(rawW)
            self.outputPixelW = maxOutputWidth
            self.outputPixelH = max(2, Int(round(Double(rawH) * ratio)))
        } else {
            self.outputPixelW = rawW
            self.outputPixelH = rawH
        }
    }

    var currentFrameCount: Int {
        lock.withLock { frames.count }
    }

    var reachedFrameLimit: Bool {
        currentFrameCount >= maxFrames
    }

    func prepare() async {
        guard let content = try? await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true),
              let scDisplay = content.displays.first(where: { $0.displayID == displayID }) else {
            return
        }
        let myPID = ProcessInfo.processInfo.processIdentifier
        let excludedApps = content.applications.filter { $0.processID == myPID }
        let filter = SCContentFilter(display: scDisplay, excludingApplications: excludedApps, exceptingWindows: [])
        lock.withLock {
            cachedFilter = filter
        }
    }

    func reset() {
        lock.withLock {
            frames.removeAll()
            lastFrameFingerprint = nil
            lastFrameTime = nil
        }
    }

    func pauseTimingGap() {
        lock.withLock {
            lastFrameTime = nil
        }
    }

    /// 捕获一帧并记录真实时间间隔（回放速度 1:1 精准还原）
    func captureFrame(showsCursor: Bool, targetFPS: Int) async -> Int {
        let (filter, countNow) = lock.withLock { (cachedFilter, frames.count) }

        guard countNow < maxFrames else { return countNow }
        if filter == nil {
            await prepare()
        }

        let activeFilter = lock.withLock { cachedFilter }
        guard let activeFilter = activeFilter else { return countNow }

        let config = SCStreamConfiguration()
        config.sourceRect = flippedRect
        config.width = outputPixelW
        config.height = outputPixelH
        config.showsCursor = showsCursor
        config.capturesAudio = false
        config.pixelFormat = kCVPixelFormatType_32BGRA

        guard let cg = try? await SCScreenshotManager.captureImage(contentFilter: activeFilter, configuration: config) else {
            return countNow
        }

        let now = CFAbsoluteTimeGetCurrent()
        let defaultDelay = 1.0 / Double(max(5, targetFPS))
        let fp = Self.fastFrameFingerprint(cg)

        return lock.withLock {
            if let prev = lastFrameTime, !frames.isEmpty {
                let elapsed = min(1.5, max(0.03, now - prev))
                // 画面静止无变化时直接合并时长到上一帧，大幅压缩 GIF 体积且零画质损失
                if fp == lastFrameFingerprint && (frames[frames.count - 1].delay + elapsed) <= 2.5 {
                    frames[frames.count - 1].delay += elapsed
                    lastFrameTime = now
                    return frames.count
                }
                frames[frames.count - 1].delay = elapsed
            }
            frames.append((image: cg, delay: defaultDelay))
            lastFrameFingerprint = fp
            lastFrameTime = now
            return frames.count
        }
    }

    private static func fastFrameFingerprint(_ cg: CGImage) -> UInt64 {
        guard let provider = cg.dataProvider,
              let data = provider.data,
              let ptr = CFDataGetBytePtr(data) else {
            return UInt64.random(in: 0...UInt64.max)
        }
        let len = CFDataGetLength(data)
        guard len >= 64 else { return 0 }
        let strideStep = max(64, len / 1024)
        var hash: UInt64 = 14695981039346656037
        var offset = 0
        while offset + 8 <= len {
            var chunk: UInt64 = 0
            memcpy(&chunk, ptr + offset, 8)
            hash ^= chunk
            hash &*= 1099511628211
            offset += strideStep
        }
        return hash
    }

    /// 后台编码导出无限循环 GIF 文件
    func encodeToFile(fps: Int) async throws -> RecordedGifResult {
        let (capturedFrames, pw, ph) = lock.withLock { (frames, outputPixelW, outputPixelH) }

        guard !capturedFrames.isEmpty else {
            throw GifEncodeError.noFrames
        }

        return try await Task.detached(priority: .userInitiated) {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            let gifDir = appSupport.appendingPathComponent("LucidShot/GIFs", isDirectory: true)
            try? FileManager.default.createDirectory(at: gifDir, withIntermediateDirectories: true)
            Self.pruneOldGifs(in: gifDir, keepLatest: 20)

            let fmt = DateFormatter()
            fmt.dateFormat = "yyyyMMdd_HHmmss"
            let outURL = gifDir.appendingPathComponent("LucidShot_GIF_\(fmt.string(from: Date())).gif")

            guard let dest = CGImageDestinationCreateWithURL(
                outURL as CFURL,
                UTType.gif.identifier as CFString,
                capturedFrames.count,
                nil
            ) else {
                throw GifEncodeError.destinationFailed
            }

            let fileProps: [CFString: Any] = [
                kCGImagePropertyGIFDictionary: [
                    kCGImagePropertyGIFLoopCount: 0
                ]
            ]
            CGImageDestinationSetProperties(dest, fileProps as CFDictionary)

            var totalDuration: Double = 0
            for item in capturedFrames {
                let d = max(0.03, min(1.5, item.delay))
                totalDuration += d
                let frameProps: [CFString: Any] = [
                    kCGImagePropertyGIFDictionary: [
                        kCGImagePropertyGIFUnclampedDelayTime: d,
                        kCGImagePropertyGIFDelayTime: d
                    ]
                ]
                CGImageDestinationAddImage(dest, item.image, frameProps as CFDictionary)
            }

            guard CGImageDestinationFinalize(dest) else {
                throw GifEncodeError.finalizeFailed
            }

            let attrs = try? FileManager.default.attributesOfItem(atPath: outURL.path)
            let sizeBytes = (attrs?[.size] as? Int64) ?? 0

            return RecordedGifResult(
                fileURL: outURL,
                frameCount: capturedFrames.count,
                durationSeconds: totalDuration,
                pixelWidth: pw,
                pixelHeight: ph,
                fileSizeBytes: sizeBytes,
                fps: fps
            )
        }.value
    }

    private static func pruneOldGifs(in dir: URL, keepLatest: Int) {
        let fm = FileManager.default
        guard let urls = try? fm.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.creationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return }
        let sorted = urls.sorted { $0.lastPathComponent > $1.lastPathComponent }
        if sorted.count > keepLatest {
            for old in sorted.dropFirst(keepLatest) {
                try? fm.removeItem(at: old)
            }
        }
    }

    /// 写入剪贴板（采用与 macOS 访达 ⌘C 完全一致的纯文件 URL 格式，避免系统自动合成静态 TIFF 导致微信/飞书/浏览器粘贴成静图）
    @MainActor
    static func copyGifToPasteboard(fileURL: URL) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.writeObjects([fileURL as NSURL])
    }

    /// 读取最近一次录制的 GIF（供菜单栏随时重新打开预览/保存/复制）
    static func latestRecordedGifResult() -> RecordedGifResult? {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let gifDir = appSupport.appendingPathComponent("LucidShot/GIFs", isDirectory: true)
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: gifDir,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }

        guard let latest = urls
            .filter({ $0.pathExtension.lowercased() == "gif" })
            .sorted(by: { $0.lastPathComponent > $1.lastPathComponent })
            .first else {
            return nil
        }

        let attrs = try? FileManager.default.attributesOfItem(atPath: latest.path)
        let sizeBytes = (attrs?[.size] as? Int64) ?? 0
        var pw = 0, ph = 0, frames = 1
        var duration: Double = 0
        if let src = CGImageSourceCreateWithURL(latest as CFURL, nil) {
            frames = max(1, CGImageSourceGetCount(src))
            if let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] {
                pw = (props[kCGImagePropertyPixelWidth] as? Int) ?? 0
                ph = (props[kCGImagePropertyPixelHeight] as? Int) ?? 0
            }
            for i in 0..<frames {
                if let p = CGImageSourceCopyPropertiesAtIndex(src, i, nil) as? [CFString: Any],
                   let gif = p[kCGImagePropertyGIFDictionary] as? [CFString: Any] {
                    let d = (gif[kCGImagePropertyGIFUnclampedDelayTime] as? Double)
                        ?? (gif[kCGImagePropertyGIFDelayTime] as? Double)
                        ?? 0.08
                    duration += max(0.02, d)
                }
            }
        }
        let estFPS = duration > 0.05 ? max(1, Int(round(Double(frames) / duration))) : 15
        return RecordedGifResult(
            fileURL: latest,
            frameCount: frames,
            durationSeconds: max(0.1, duration),
            pixelWidth: pw,
            pixelHeight: ph,
            fileSizeBytes: sizeBytes,
            fps: estFPS
        )
    }
}
