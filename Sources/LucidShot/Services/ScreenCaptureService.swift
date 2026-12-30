import Foundation
import AppKit
import ScreenCaptureKit
import CoreGraphics
import UniformTypeIdentifiers
import LucidShotCore

struct CapturedDisplay {
    let screen: NSScreen
    let displayID: CGDirectDisplayID
    let cgImage: CGImage
    let quartzFrame: CGRect      // 该显示器在 Quartz 全局坐标系中的位置（左上角原点，Y 向下）
    let backingScale: CGFloat
}

enum ScreenCaptureError: LocalizedError {
    case permissionDenied
    case noDisplaysFound
    case captureFailed(String)

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return L10n.tr("Screen Recording permission is not granted. Enable LucidShot in System Settings → Privacy & Security → Screen & System Audio Recording.")
        case .noDisplaysFound:
            return L10n.tr("No capturable display detected.")
        case .captureFailed(let msg):
            return L10n.tr("Screen capture failed: {message}", ["message": msg])
        }
    }
}

final class ScreenCaptureService {
    /// 获取主屏高度（用于 AppKit <-> Quartz 坐标转换）
    @MainActor
    static func primaryScreenHeight() -> CGFloat {
        if let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero }) {
            return primary.frame.height
        }
        return NSScreen.screens.first?.frame.height ?? 1080
    }

    /// 将 AppKit 屏幕 frame（左下角原点）转为 Quartz frame（主屏左上角原点）
    @MainActor
    static func quartzFrame(for screen: NSScreen) -> CGRect {
        let primaryH = primaryScreenHeight()
        let f = screen.frame
        return CGRect(x: f.minX, y: primaryH - f.maxY, width: f.width, height: f.height)
    }

    /// 使用 ScreenCaptureKit 捕获所有显示器的高分辨率 Retina 图像
    @MainActor
    static func captureAllDisplays() async throws -> [CapturedDisplay] {
        guard CGPreflightScreenCaptureAccess() else {
            _ = CGRequestScreenCaptureAccess()
            throw ScreenCaptureError.permissionDenied
        }

        let content: SCShareableContent
        do {
            content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        } catch {
            throw ScreenCaptureError.captureFailed(error.localizedDescription)
        }

        let screens = NSScreen.screens
        guard !screens.isEmpty else {
            throw ScreenCaptureError.noDisplaysFound
        }

        // 先收集所有屏幕元数据，再并发调用 SCScreenshotManager（多屏捕获提速 ~2x）
        struct DisplaySpec: Sendable {
            let index: Int
            let displayID: CGDirectDisplayID
            let quartzFrame: CGRect
            let backingScale: CGFloat
            let pixelWidth: Int
            let pixelHeight: Int
        }

        var specs: [DisplaySpec] = []
        for (idx, screen) in screens.enumerated() {
            guard let screenNum = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
                continue
            }
            let displayID = CGDirectDisplayID(screenNum.uint32Value)
            guard let scDisplay = content.displays.first(where: { $0.displayID == displayID }) else {
                continue
            }
            let scale = screen.backingScaleFactor
            let qFrame = quartzFrame(for: screen)
            specs.append(DisplaySpec(
                index: idx,
                displayID: displayID,
                quartzFrame: qFrame,
                backingScale: scale,
                pixelWidth: Int(CGFloat(scDisplay.width) * scale),
                pixelHeight: Int(CGFloat(scDisplay.height) * scale)
            ))
        }

        guard !specs.isEmpty else {
            throw ScreenCaptureError.noDisplaysFound
        }

        let scDisplaysByID = Dictionary(uniqueKeysWithValues: content.displays.map { ($0.displayID, $0) })

        let capturedPairs: [(Int, CGImage)] = try await withThrowingTaskGroup(of: (Int, CGImage).self) { group in
            for spec in specs {
                guard let scDisplay = scDisplaysByID[spec.displayID] else { continue }
                group.addTask {
                    let filter = SCContentFilter(display: scDisplay, excludingWindows: [])
                    let config = SCStreamConfiguration()
                    config.width = spec.pixelWidth
                    config.height = spec.pixelHeight
                    config.showsCursor = false
                    config.capturesAudio = false
                    config.pixelFormat = kCVPixelFormatType_32BGRA
                    config.scalesToFit = false

                    do {
                        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
                        return (spec.index, image)
                    } catch {
                        throw ScreenCaptureError.captureFailed(error.localizedDescription)
                    }
                }
            }
            var pairs: [(Int, CGImage)] = []
            for try await item in group {
                pairs.append(item)
            }
            return pairs
        }

        let imageByIndex = Dictionary(uniqueKeysWithValues: capturedPairs)
        let results: [CapturedDisplay] = specs.compactMap { spec in
            guard let img = imageByIndex[spec.index], spec.index < screens.count else { return nil }
            return CapturedDisplay(
                screen: screens[spec.index],
                displayID: spec.displayID,
                cgImage: img,
                quartzFrame: spec.quartzFrame,
                backingScale: spec.backingScale
            )
        }

        guard !results.isEmpty else {
            throw ScreenCaptureError.noDisplaysFound
        }
        return results
    }

    /// 从显示器 CGImage 中按 Flipped 视图坐标裁剪高清子图
    static func crop(
        cgImage: CGImage,
        flippedRect: CGRect,
        viewBounds: CGRect,
        backingScale: CGFloat
    ) -> NSImage? {
        guard viewBounds.width > 0, viewBounds.height > 0,
              flippedRect.width >= 2, flippedRect.height >= 2 else {
            return nil
        }

        let scaleX = CGFloat(cgImage.width) / viewBounds.width
        let scaleY = CGFloat(cgImage.height) / viewBounds.height

        let pixelRect = CGRect(
            x: max(0, flippedRect.minX * scaleX),
            y: max(0, flippedRect.minY * scaleY),
            width: min(CGFloat(cgImage.width) - max(0, flippedRect.minX * scaleX), flippedRect.width * scaleX),
            height: min(CGFloat(cgImage.height) - max(0, flippedRect.minY * scaleY), flippedRect.height * scaleY)
        ).integral

        guard pixelRect.width >= 2, pixelRect.height >= 2,
              let croppedCG = cgImage.cropping(to: pixelRect) else {
            return nil
        }

        let logicalSize = NSSize(
            width: CGFloat(croppedCG.width) / backingScale,
            height: CGFloat(croppedCG.height) / backingScale
        )
        let nsImage = NSImage(size: logicalSize)
        let rep = NSBitmapImageRep(cgImage: croppedCG)
        rep.size = logicalSize
        nsImage.addRepresentation(rep)
        return nsImage
    }

    /// 提取高分辨率 PNG 数据
    static func pngData(from image: NSImage) -> Data? {
        if let cg = cgImage(from: image) {
            let rep = NSBitmapImageRep(cgImage: cg)
            return rep.representation(using: .png, properties: [:])
        }
        guard let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff) else {
            return nil
        }
        return rep.representation(using: .png, properties: [:])
    }

    /// 提取用于 AI 上传的压缩 JPEG/PNG（长边上限 2048px，保持清晰且不超体积）
    static func aiOptimizedJPEGData(from image: NSImage, maxDimension: CGFloat = 2048, quality: CGFloat = 0.88) -> Data? {
        guard let cg = cgImage(from: image) else { return nil }
        let w = CGFloat(cg.width)
        let h = CGFloat(cg.height)
        let scale = min(1.0, maxDimension / max(w, h))

        let targetCG: CGImage
        if scale < 1.0 {
            let nw = max(1, Int(w * scale))
            let nh = max(1, Int(h * scale))
            let colorSpace = CGColorSpaceCreateDeviceRGB()
            guard let ctx = CGContext(
                data: nil,
                width: nw,
                height: nh,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return nil }
            ctx.interpolationQuality = .high
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: nw, height: nh))
            guard let resized = ctx.makeImage() else { return nil }
            targetCG = resized
        } else {
            targetCG = cg
        }

        let rep = NSBitmapImageRep(cgImage: targetCG)
        return rep.representation(using: .jpeg, properties: [.compressionFactor: quality])
    }

    static func cgImage(from image: NSImage) -> CGImage? {
        if let bitmapRep = image.representations.compactMap({ $0 as? NSBitmapImageRep }).max(by: { $0.pixelsWide < $1.pixelsWide }),
           let cg = bitmapRep.cgImage {
            return cg
        }
        var rect = CGRect(origin: .zero, size: image.size)
        return image.cgImage(forProposedRect: &rect, context: nil, hints: nil)
    }

    /// 写入剪贴板（同时写 PNG 和 TIFF 以确保所有 Mac 应用都能完美粘贴）
    @MainActor
    static func copyToPasteboard(_ image: NSImage) {
        let pb = NSPasteboard.general
        pb.clearContents()
        if let png = pngData(from: image) {
            pb.setData(png, forType: .png)
        }
        pb.writeObjects([image])
    }
}
