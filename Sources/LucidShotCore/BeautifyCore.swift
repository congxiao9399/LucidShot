import Foundation
import CoreGraphics
import CoreText

public struct SRGBColorComponents: Sendable, Equatable {
    public let red: CGFloat
    public let green: CGFloat
    public let blue: CGFloat
    public let alpha: CGFloat

    public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat = 1.0) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    public init(hex: UInt32, alpha: CGFloat = 1.0) {
        self.red = CGFloat((hex >> 16) & 0xFF) / 255.0
        self.green = CGFloat((hex >> 8) & 0xFF) / 255.0
        self.blue = CGFloat(hex & 0xFF) / 255.0
        self.alpha = alpha
    }

    public var cgColor: CGColor {
        CGColor(srgbRed: red, green: green, blue: blue, alpha: alpha)
    }
}

public enum BeautifyBackgroundPreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case glacierFrost = "glacier"
    case cobaltAurora = "cobalt"
    case peachSilk = "peach"
    case mintGlass = "mint"
    case galleryWhite = "gallery"
    case obsidianSlate = "obsidian"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .glacierFrost:  return L10n.tr("Glacier Frost")
        case .cobaltAurora:  return L10n.tr("Cobalt Aurora")
        case .peachSilk:     return L10n.tr("Peach Silk")
        case .mintGlass:     return L10n.tr("Mint Glass")
        case .galleryWhite:  return L10n.tr("Gallery White")
        case .obsidianSlate: return L10n.tr("Obsidian Dark")
        }
    }

    public var gradientColorComponents: [SRGBColorComponents] {
        switch self {
        case .glacierFrost:
            return [
                SRGBColorComponents(hex: 0xE2ECF8),
                SRGBColorComponents(hex: 0xC9DCF4),
                SRGBColorComponents(hex: 0xDFE6F2)
            ]
        case .cobaltAurora:
            return [
                SRGBColorComponents(hex: 0x3B82F6),
                SRGBColorComponents(hex: 0x1D4ED8),
                SRGBColorComponents(hex: 0x4F46E5)
            ]
        case .peachSilk:
            return [
                SRGBColorComponents(hex: 0xFDE6DC),
                SRGBColorComponents(hex: 0xF9C6C9),
                SRGBColorComponents(hex: 0xE9D5FF)
            ]
        case .mintGlass:
            return [
                SRGBColorComponents(hex: 0xD1FAE5),
                SRGBColorComponents(hex: 0x99F6E4),
                SRGBColorComponents(hex: 0xBAE6FD)
            ]
        case .galleryWhite:
            return [
                SRGBColorComponents(hex: 0xF8FAFC),
                SRGBColorComponents(hex: 0xEEF2F7),
                SRGBColorComponents(hex: 0xE2E8F0)
            ]
        case .obsidianSlate:
            return [
                SRGBColorComponents(hex: 0x0F172A),
                SRGBColorComponents(hex: 0x1E293B),
                SRGBColorComponents(hex: 0x312E81)
            ]
        }
    }

    public var gradientCGColors: [CGColor] {
        gradientColorComponents.map(\.cgColor)
    }
}

public enum BeautifyAspectPreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case auto = "auto"
    case ratio16x9 = "16:9"
    case ratio4x3 = "4:3"
    case ratio1x1 = "1:1"
    case ratio3x4 = "3:4"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .auto:      return L10n.tr("Auto")
        case .ratio16x9: return "16:9"
        case .ratio4x3:  return "4:3"
        case .ratio1x1:  return "1:1"
        case .ratio3x4:  return "3:4"
        }
    }

    public var targetRatio: CGFloat? {
        switch self {
        case .auto:      return nil
        case .ratio16x9: return 16.0 / 9.0
        case .ratio4x3:  return 4.0 / 3.0
        case .ratio1x1:  return 1.0
        case .ratio3x4:  return 3.0 / 4.0
        }
    }
}

public struct BeautifyOptions: Sendable, Equatable {
    public var background: BeautifyBackgroundPreset
    public var padding: CGFloat
    public var cornerRadius: CGFloat
    public var shadowStrength: CGFloat
    public var aspect: BeautifyAspectPreset
    public var showMacWindowBar: Bool
    public var watermarkText: String

    public init(
        background: BeautifyBackgroundPreset = .glacierFrost,
        padding: CGFloat = 56,
        cornerRadius: CGFloat = 14,
        shadowStrength: CGFloat = 0.65,
        aspect: BeautifyAspectPreset = .auto,
        showMacWindowBar: Bool = false,
        watermarkText: String = ""
    ) {
        self.background = background
        self.padding = padding
        self.cornerRadius = cornerRadius
        self.shadowStrength = shadowStrength
        self.aspect = aspect
        self.showMacWindowBar = showMacWindowBar
        self.watermarkText = watermarkText
    }
}

public enum BeautifyCore {
    public static func drawBackdrop(
        in ctx: CGContext,
        size: CGSize,
        preset: BeautifyBackgroundPreset
    ) {
        let cs = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let colors = preset.gradientCGColors as CFArray
        if let grad = CGGradient(colorsSpace: cs, colors: colors, locations: [0.0, 0.52, 1.0]) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: 0, y: size.height),
                end: CGPoint(x: size.width, y: 0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        }

        let glowAlpha: CGFloat = (preset == .obsidianSlate) ? 0.12 : 0.35
        let glowColors = [
            CGColor(srgbRed: 1, green: 1, blue: 1, alpha: glowAlpha),
            CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0)
        ] as CFArray
        if let glow = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0, 1]) {
            ctx.drawRadialGradient(
                glow,
                startCenter: CGPoint(x: size.width * 0.25, y: size.height * 0.80),
                startRadius: 0,
                endCenter: CGPoint(x: size.width * 0.25, y: size.height * 0.80),
                endRadius: max(size.width, size.height) * 0.55,
                options: []
            )
        }
    }

    /// 纯 CGImage 美化渲染（无 AppKit 依赖，可供测试及视频帧衬底复用）
    public static func render(cgImage cg: CGImage, logicalWidth: CGFloat? = nil, options: BeautifyOptions) -> CGImage? {
        let srcW = CGFloat(cg.width)
        let srcH = CGFloat(cg.height)
        guard srcW > 0, srcH > 0 else { return nil }
        let scale = max(1.0, srcW / max(1.0, logicalWidth ?? srcW))

        let pad = options.padding * scale
        let titleBarH: CGFloat = options.showMacWindowBar ? (30 * scale) : 0
        let cardW = srcW
        let cardH = srcH + titleBarH

        var canvasW = cardW + pad * 2
        var canvasH = cardH + pad * 2

        if let targetRatio = options.aspect.targetRatio {
            let currentRatio = canvasW / max(1, canvasH)
            if currentRatio < targetRatio {
                canvasW = canvasH * targetRatio
            } else {
                canvasH = canvasW / targetRatio
            }
        }

        let pw = Int(round(canvasW))
        let ph = Int(round(canvasH))
        guard pw > 0, ph > 0 else { return nil }

        let cs = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: pw,
            height: ph,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        // 1. 柔和对角线渐变背景 + 微妙高光氛围球
        drawBackdrop(in: ctx, size: CGSize(width: canvasW, height: canvasH), preset: options.background)

        // 2. 计算居中的截图卡片位置（CGContext 原点在左下角）
        let cardRect = CGRect(
            x: (canvasW - cardW) / 2,
            y: (canvasH - cardH) / 2,
            width: cardW,
            height: cardH
        )
        let radius = min(options.cornerRadius * scale, min(cardW, cardH) * 0.25)
        let cardPath = CGPath(roundedRect: cardRect, cornerWidth: radius, cornerHeight: radius, transform: nil)

        // 3. 多层立体自然投影
        if options.shadowStrength > 0.01 {
            let alpha1 = min(0.45, 0.28 * options.shadowStrength)
            let blur1 = 32 * scale * options.shadowStrength
            ctx.saveGState()
            ctx.setShadow(
                offset: CGSize(width: 0, height: -14 * scale * options.shadowStrength),
                blur: blur1,
                color: CGColor(srgbRed: 0.04, green: 0.07, blue: 0.14, alpha: alpha1)
            )
            ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
            ctx.addPath(cardPath)
            ctx.fillPath()
            ctx.restoreGState()
        }

        // 4. 裁剪圆角并绘制 macOS 拟真窗口顶栏（可选）+ 高清截图本体
        ctx.saveGState()
        ctx.addPath(cardPath)
        ctx.clip()

        if options.showMacWindowBar {
            let barRect = CGRect(x: cardRect.minX, y: cardRect.maxY - titleBarH, width: cardW, height: titleBarH)
            let isDarkBg = (options.background == .obsidianSlate)
            ctx.setFillColor(
                (isDarkBg ? SRGBColorComponents(hex: 0x1E2430) : SRGBColorComponents(hex: 0xF3F5F8)).cgColor
            )
            ctx.fill(barRect)

            ctx.setFillColor(
                isDarkBg
                    ? CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.08)
                    : CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.08)
            )
            ctx.fill(CGRect(x: cardRect.minX, y: barRect.minY, width: cardW, height: max(1, scale * 0.8)))

            let dotR = 5.2 * scale
            let dotY = barRect.midY
            let startX = cardRect.minX + 16 * scale
            let gap = 18 * scale
            let dotColors: [SRGBColorComponents] = [
                SRGBColorComponents(hex: 0xFF5F56),
                SRGBColorComponents(hex: 0xFFBD2E),
                SRGBColorComponents(hex: 0x27C93F)
            ]
            for (i, dc) in dotColors.enumerated() {
                let cx = startX + CGFloat(i) * gap
                ctx.setFillColor(dc.cgColor)
                ctx.fillEllipse(in: CGRect(x: cx - dotR, y: dotY - dotR, width: dotR * 2, height: dotR * 2))
            }
        }

        let imgDrawRect = CGRect(x: cardRect.minX, y: cardRect.minY, width: srcW, height: srcH)
        ctx.interpolationQuality = .high
        ctx.draw(cg, in: imgDrawRect)
        ctx.restoreGState()

        // 5. 微妙外玻璃细描边
        ctx.saveGState()
        ctx.addPath(cardPath)
        ctx.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: options.background == .obsidianSlate ? 0.16 : 0.65))
        ctx.setLineWidth(max(1, scale))
        ctx.strokePath()
        ctx.restoreGState()

        // 6. 可选右下角品牌/个人签名水印（纯 CoreText，完整支持多语言 Unicode）
        let trimmedMark = options.watermarkText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedMark.isEmpty {
            drawCornerWatermark(
                in: ctx,
                text: trimmedMark,
                canvasSize: CGSize(width: canvasW, height: canvasH),
                scale: scale,
                preset: options.background
            )
        }

        return ctx.makeImage()
    }

    private static func drawCornerWatermark(
        in ctx: CGContext,
        text: String,
        canvasSize: CGSize,
        scale: CGFloat,
        preset: BeautifyBackgroundPreset
    ) {
        let fontSize = max(11.0 * scale, min(18.0 * scale, canvasSize.height * 0.024))
        let font = CTFontCreateUIFontForLanguage(.system, fontSize, nil)
            ?? CTFontCreateWithName("HelveticaNeue-Medium" as CFString, fontSize, nil)
        let isDarkBackdrop = (preset == .obsidianSlate || preset == .cobaltAurora)
        let inkColor = isDarkBackdrop
            ? CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.78)
            : CGColor(srgbRed: 0.06, green: 0.09, blue: 0.16, alpha: 0.62)

        let attrs: [CFString: Any] = [
            kCTFontAttributeName: font,
            kCTForegroundColorAttributeName: inkColor
        ]
        guard let attrStr = CFAttributedStringCreate(kCFAllocatorDefault, text as CFString, attrs as CFDictionary) else {
            return
        }
        let line = CTLineCreateWithAttributedString(attrStr)
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        var leading: CGFloat = 0
        let textW = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))
        guard textW > 0 else { return }

        let marginX = max(16 * scale, min(32 * scale, canvasSize.width * 0.028))
        let marginY = max(12 * scale, min(24 * scale, canvasSize.height * 0.024))
        let drawX = max(marginX, canvasSize.width - marginX - textW)
        let drawY = marginY + descent

        ctx.saveGState()
        ctx.textMatrix = .identity
        ctx.setShadow(
            offset: CGSize(width: 0, height: -1 * scale),
            blur: 3 * scale,
            color: isDarkBackdrop
                ? CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.35)
                : CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.55)
        )
        ctx.textPosition = CGPoint(x: drawX, y: drawY)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }
}
