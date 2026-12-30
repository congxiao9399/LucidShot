import SwiftUI
import AppKit
import LucidShotCore

/// LucidShot 统一自适应视觉体系：无缝支持「浅色磨砂 / 深空曜石 / 跟随系统」三档实时切换
enum StudioTheme {
    private static func dynamicNSColor(light: NSColor, dark: NSColor) -> NSColor {
        NSColor(name: nil) { appearance in
            let match = appearance.bestMatch(from: [.darkAqua, .aqua])
            return (match == .darkAqua) ? dark : light
        }
    }

    private static func dynamicColor(lightHex: UInt32, lightAlpha: Double = 1.0, darkHex: UInt32, darkAlpha: Double = 1.0) -> Color {
        Color(nsColor: dynamicNSColor(
            light: NSColor(hex: lightHex, alpha: lightAlpha),
            dark: NSColor(hex: darkHex, alpha: darkAlpha)
        ))
    }

    // MARK: - Adaptive Surface Palette
    static let canvasBG = dynamicColor(lightHex: 0xF4F6F9, darkHex: 0x111317)
    static let sidebarBG = dynamicColor(lightHex: 0xEBEEF3, darkHex: 0x15181E)
    static let surfaceElevated = dynamicColor(lightHex: 0xFFFFFF, darkHex: 0x1A1E26)
    static let surfaceWell = dynamicColor(lightHex: 0xEDF0F5, darkHex: 0x0C0E12)
    static let surfaceHover = dynamicColor(lightHex: 0x0F172A, lightAlpha: 0.06, darkHex: 0xFFFFFF, darkAlpha: 0.07)

    // MARK: - Hairline & Borders
    static let borderSubtle = dynamicColor(lightHex: 0x0F172A, lightAlpha: 0.085, darkHex: 0xFFFFFF, darkAlpha: 0.085)
    static let borderStrong = dynamicColor(lightHex: 0x0F172A, lightAlpha: 0.14, darkHex: 0xFFFFFF, darkAlpha: 0.16)
    static let divider = dynamicColor(lightHex: 0x0F172A, lightAlpha: 0.08, darkHex: 0xFFFFFF, darkAlpha: 0.08)

    // MARK: - Ink / Typography Colors (WCAG AAA / AA+ in both modes)
    static let inkPrimary = dynamicColor(lightHex: 0x0F172A, darkHex: 0xF3F5F8)
    static let inkSecondary = dynamicColor(lightHex: 0x475569, darkHex: 0x9AA4B4)
    static let inkMuted = dynamicColor(lightHex: 0x64748B, darkHex: 0x6B7588)

    // MARK: - Signature Cobalt Accent + Semantic States
    static let accent = dynamicColor(lightHex: 0x1D6CF2, darkHex: 0x2E7CF6)
    static let accentHover = dynamicColor(lightHex: 0x155CD9, darkHex: 0x458CF8)
    static let accentSoft = dynamicColor(lightHex: 0x1D6CF2, lightAlpha: 0.11, darkHex: 0x2E7CF6, darkAlpha: 0.17)
    static let accentBorder = dynamicColor(lightHex: 0x1D6CF2, lightAlpha: 0.36, darkHex: 0x2E7CF6, darkAlpha: 0.45)

    static let success = dynamicColor(lightHex: 0x16A34A, darkHex: 0x22C55E)
    static let warning = dynamicColor(lightHex: 0xD97706, darkHex: 0xF59E0B)
    static let danger = dynamicColor(lightHex: 0xDC2626, darkHex: 0xEF4444)

    // MARK: - Adaptive Frosted Tint Overlays（高通透且高对比，1x/2x 屏均锐利清晰）
    static let frostFillTop = dynamicColor(lightHex: 0xFFFFFF, lightAlpha: 0.88, darkHex: 0x181C25, darkAlpha: 0.88)
    static let frostFillBottom = dynamicColor(lightHex: 0xF5F7FA, lightAlpha: 0.92, darkHex: 0x10131A, darkAlpha: 0.93)
    static let frostInnerRimTop = dynamicColor(lightHex: 0xFFFFFF, lightAlpha: 0.95, darkHex: 0xFFFFFF, darkAlpha: 0.22)
    static let frostInnerRimBottom = dynamicColor(lightHex: 0xFFFFFF, lightAlpha: 0.20, darkHex: 0xFFFFFF, darkAlpha: 0.05)

    // MARK: - Dynamic AppKit Equivalents (CGContext / NSView)
    static let nsSurfaceHUD = dynamicNSColor(
        light: NSColor(srgbRed: 0.975, green: 0.982, blue: 0.992, alpha: 0.93),
        dark: NSColor(srgbRed: 0.085, green: 0.098, blue: 0.125, alpha: 0.93)
    )
    static let nsSurfaceCanvas = dynamicNSColor(
        light: NSColor(srgbRed: 0.957, green: 0.965, blue: 0.976, alpha: 1.0),
        dark: NSColor(srgbRed: 0.067, green: 0.075, blue: 0.090, alpha: 1.0)
    )
    static let nsSurfaceSidebar = dynamicNSColor(
        light: NSColor(srgbRed: 0.922, green: 0.933, blue: 0.953, alpha: 1.0),
        dark: NSColor(srgbRed: 0.082, green: 0.094, blue: 0.118, alpha: 1.0)
    )
    static let nsBorderSubtle = dynamicNSColor(
        light: NSColor(srgbRed: 0.06, green: 0.09, blue: 0.16, alpha: 0.13),
        dark: NSColor.white.withAlphaComponent(0.15)
    )
    static let nsAccent = dynamicNSColor(
        light: NSColor(srgbRed: 0.114, green: 0.424, blue: 0.949, alpha: 1.0),
        dark: NSColor(srgbRed: 0.180, green: 0.486, blue: 0.965, alpha: 1.0)
    )
    static let nsAccentGlow = dynamicNSColor(
        light: NSColor(srgbRed: 0.18, green: 0.49, blue: 0.97, alpha: 0.28),
        dark: NSColor(srgbRed: 0.27, green: 0.58, blue: 1.0, alpha: 0.34)
    )
    static let nsInkPrimary = dynamicNSColor(
        light: NSColor(srgbRed: 0.059, green: 0.090, blue: 0.165, alpha: 1.0),
        dark: NSColor(srgbRed: 0.953, green: 0.961, blue: 0.973, alpha: 1.0)
    )
    static let nsInkSecondary = dynamicNSColor(
        light: NSColor(srgbRed: 0.278, green: 0.333, blue: 0.412, alpha: 1.0),
        dark: NSColor(srgbRed: 0.604, green: 0.643, blue: 0.706, alpha: 1.0)
    )

    // MARK: - Strict 3-Size Typography Scale
    static let fontHeading = Font.system(size: 15, weight: .semibold)
    static let fontBody = Font.system(size: 13, weight: .regular)
    static let fontBodyMedium = Font.system(size: 13, weight: .medium)
    static let fontCaption = Font.system(size: 11.5, weight: .regular)
    static let fontCaptionMedium = Font.system(size: 11.5, weight: .medium)
    static let fontMonoCaption = Font.system(size: 11.5, weight: .medium, design: .monospaced)

    // MARK: - Radii
    static let radiusCard: CGFloat = 12
    static let radiusControl: CGFloat = 8
    static let radiusPill: CGFloat = 999

    @MainActor
    static var isDarkEffective: Bool {
        let mode = AppSettings.shared.appearanceMode
        switch mode {
        case .light:  return false
        case .dark:   return true
        case .system:
            let best = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua])
            return best == .darkAqua
        }
    }

    @MainActor
    static func applyAppAppearance(_ mode: AppAppearanceMode) {
        switch mode {
        case .light:  NSApp.appearance = NSAppearance(named: .aqua)
        case .dark:   NSApp.appearance = NSAppearance(named: .darkAqua)
        case .system: NSApp.appearance = nil
        }
        for win in NSApp.windows {
            win.appearance = NSApp.appearance
            win.invalidateShadow()
        }
    }

    /// 供 CGContext 离屏/自定义绘制安全解析当前生效外观下的 CGColor
    @MainActor
    static func resolvedCGColor(_ dynamicColor: NSColor) -> CGColor {
        let app = NSApp.appearance ?? NSApp.effectiveAppearance
        var resolved: CGColor = dynamicColor.cgColor
        app.performAsCurrentDrawingAppearance {
            resolved = dynamicColor.cgColor
        }
        return resolved
    }
}

extension NSColor {
    convenience init(hex: UInt32, alpha: Double = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(srgbRed: r, green: g, blue: b, alpha: CGFloat(alpha))
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

/// 统一的自适应磨砂原生窗口外观助手
@MainActor
enum StudioWindowChrome {
    static func apply(to window: NSWindow, floating: Bool = false) {
        window.appearance = NSApp.appearance
        window.backgroundColor = StudioTheme.nsSurfaceCanvas
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = false
        window.isReleasedWhenClosed = false
        if floating {
            window.level = .floating
        }
    }
}

/// 统一主操作按钮样式（明锐钴蓝渐变）
struct StudioPrimaryButtonStyle: ButtonStyle {
    var compact: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(compact ? StudioTheme.fontCaptionMedium : StudioTheme.fontBodyMedium)
            .foregroundStyle(.white)
            .padding(.horizontal, compact ? 11 : 14)
            .padding(.vertical, compact ? 6 : 8)
            .background(
                RoundedRectangle(cornerRadius: StudioTheme.radiusControl, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: configuration.isPressed
                                ? [Color(hex: 0x165DD8), Color(hex: 0x134FC0)]
                                : [Color(hex: 0x2F7EF7), Color(hex: 0x1B66E8)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: StudioTheme.accent.opacity(0.26), radius: 5, y: 2)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

/// 统一次操作按钮样式（自适应浅/深浮面）
struct StudioSecondaryButtonStyle: ButtonStyle {
    var compact: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(compact ? StudioTheme.fontCaptionMedium : StudioTheme.fontBodyMedium)
            .foregroundStyle(StudioTheme.inkPrimary)
            .padding(.horizontal, compact ? 10 : 12)
            .padding(.vertical, compact ? 5.5 : 7.5)
            .background(
                RoundedRectangle(cornerRadius: StudioTheme.radiusControl, style: .continuous)
                    .fill(configuration.isPressed ? StudioTheme.surfaceHover : StudioTheme.surfaceElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: StudioTheme.radiusControl, style: .continuous)
                            .strokeBorder(StudioTheme.borderStrong, lineWidth: 0.9)
                    )
                    .shadow(color: Color.black.opacity(0.05), radius: 2, y: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

/// 统一自适应毛玻璃背景（自动跟随 浅色磨砂 / 深空曜石 / 系统外观，保持原生 Retina 锐度）
struct LightFrostBackdrop: NSViewRepresentable {
    let cornerRadius: CGFloat
    var material: NSVisualEffectView.Material = .popover
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = material
        v.blendingMode = blendingMode
        v.state = .active
        v.wantsLayer = true
        v.layer?.cornerRadius = cornerRadius
        v.layer?.masksToBounds = true
        return v
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.appearance = NSApp.appearance
        nsView.layer?.cornerRadius = cornerRadius
        if let scale = nsView.window?.backingScaleFactor {
            nsView.layer?.contentsScale = scale
        }
    }
}

/// 统一的自适应毛玻璃浮动面板壳层（阴影仅作用在底层实体形状上，绝不包裹前景文字图标，避免 SwiftUI 离屏栅格化发虚）
struct AdaptiveFrostSurface: View {
    let cornerRadius: CGFloat
    var material: NSVisualEffectView.Material = .popover
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    var shadowRadius: CGFloat = 0
    var shadowY: CGFloat = 6

    var body: some View {
        ZStack {
            // 阴影只放在最底层独立形状上，避免前景文字/SF Symbols 被整层离屏模糊
            if shadowRadius > 0 {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(StudioTheme.frostFillBottom)
                    .shadow(color: Color.black.opacity(0.18), radius: shadowRadius, x: 0, y: shadowY)
                    .shadow(color: Color.black.opacity(0.08), radius: 2, x: 0, y: 1)
            }
            LightFrostBackdrop(cornerRadius: cornerRadius, material: material, blendingMode: blendingMode)
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [StudioTheme.frostFillTop, StudioTheme.frostFillBottom],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .inset(by: 0.5)
                .strokeBorder(
                    LinearGradient(
                        colors: [StudioTheme.frostInnerRimTop, StudioTheme.frostInnerRimBottom],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(StudioTheme.borderStrong, lineWidth: 1)
        }
    }
}

/// 统一区域标题与副标题
struct StudioSectionHeader: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(StudioTheme.fontHeading)
                .foregroundStyle(StudioTheme.inkPrimary)
            if let subtitle = subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(StudioTheme.fontCaption)
                    .foregroundStyle(StudioTheme.inkSecondary)
            }
        }
    }
}

/// Live-updating localization & RTL layout wrapper for SwiftUI root views.
struct LocalizedRootContainer<Content: View>: View {
    @ObservedObject private var settings = AppSettings.shared
    let content: () -> Content

    init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    var body: some View {
        content()
            .environment(\.layoutDirection, settings.appLanguage.isRightToLeft ? .rightToLeft : .leftToRight)
            .id(settings.appLanguage.rawValue)
    }
}

