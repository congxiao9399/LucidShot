import Foundation
import AppKit
import CoreGraphics
import LucidShotCore

extension BeautifyBackgroundPreset {
    var gradientNSColors: [NSColor] {
        gradientColorComponents.map {
            NSColor(srgbRed: $0.red, green: $0.green, blue: $0.blue, alpha: $0.alpha)
        }
    }
}

final class BeautifyService {
    /// 高清渲染美化成品图（薄 AppKit 适配器，核心逻辑位于 LucidShotCore.BeautifyCore）
    static func render(image: NSImage, options: BeautifyOptions) -> NSImage? {
        guard let cg = ScreenCaptureService.cgImage(from: image) else { return nil }
        let srcW = CGFloat(cg.width)
        let scale = max(1.0, srcW / max(1.0, image.size.width))
        guard let finalCG = BeautifyCore.render(
            cgImage: cg,
            logicalWidth: image.size.width,
            options: options
        ) else {
            return nil
        }

        let logicalSize = NSSize(
            width: CGFloat(finalCG.width) / scale,
            height: CGFloat(finalCG.height) / scale
        )
        let out = NSImage(size: logicalSize)
        let rep = NSBitmapImageRep(cgImage: finalCG)
        rep.size = logicalSize
        out.addRepresentation(rep)
        return out
    }
}
