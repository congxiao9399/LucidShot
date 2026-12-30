import Foundation
import AppKit
import SwiftUI
import LucidShotCore

@MainActor
final class BeautifyWindowController {
    static func show(
        image: NSImage,
        onPin: @escaping (NSImage) -> Void,
        onGoogleDrive: @escaping (NSImage) -> Void,
        onSaveLocal: @escaping (NSImage) -> Void
    ) {
        let model = BeautifyViewModel(sourceImage: image)
        let view = BeautifyStudioView(
            model: model,
            onPin: onPin,
            onGoogleDrive: onGoogleDrive,
            onSaveLocal: onSaveLocal
        )

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 920, height: 650),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.tr("LucidShot · Beautify Studio")
        window.titleVisibility = .hidden
        window.minSize = NSSize(width: 780, height: 560)
        StudioWindowChrome.apply(to: window, floating: true)
        window.center()
        window.contentViewController = NSHostingController(rootView: LocalizedRootContainer { view })

        WindowLifecycleRegistry.shared.register(window)

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}

@MainActor
final class BeautifyViewModel: ObservableObject {
    let sourceImage: NSImage
    private let previewProxyImage: NSImage
    private let renderQueue = DispatchQueue(label: "io.github.congxiao9399.LucidShot.beautifyPreview", qos: .userInteractive)
    private var renderTicket: Int = 0

    @Published var background: BeautifyBackgroundPreset = .glacierFrost { didSet { refreshPreviewAsync() } }
    @Published var padding: Double = 56 { didSet { refreshPreviewAsync() } }
    @Published var cornerRadius: Double = 14 { didSet { refreshPreviewAsync() } }
    @Published var shadowStrength: Double = 0.65 { didSet { refreshPreviewAsync() } }
    @Published var aspect: BeautifyAspectPreset = .auto { didSet { refreshPreviewAsync() } }
    @Published var showMacWindowBar: Bool = false { didSet { refreshPreviewAsync() } }
    @Published var watermarkText: String = "" { didSet { refreshPreviewAsync() } }

    @Published var renderedImage: NSImage?
    @Published var copied: Bool = false

    init(sourceImage: NSImage) {
        self.sourceImage = sourceImage
        self.previewProxyImage = Self.makePreviewProxy(from: sourceImage, maxDimension: 1100)
        // 首帧同步快速出图，后续拖动滑块全程后台最新帧合并渲染，120fps 零主线程卡顿
        self.renderedImage = BeautifyService.render(image: previewProxyImage, options: currentOptions)
    }

    private static func makePreviewProxy(from image: NSImage, maxDimension: CGFloat) -> NSImage {
        guard let cg = ScreenCaptureService.cgImage(from: image) else { return image }
        let w = CGFloat(cg.width)
        let h = CGFloat(cg.height)
        let ratio = min(1.0, maxDimension / max(1, max(w, h)))
        guard ratio < 0.95 else { return image }
        let nw = max(1, Int(w * ratio))
        let nh = max(1, Int(h * ratio))
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: nw,
            height: nh,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return image }
        ctx.interpolationQuality = .high
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: nw, height: nh))
        guard let scaled = ctx.makeImage() else { return image }
        let outSize = NSSize(width: image.size.width * ratio, height: image.size.height * ratio)
        let out = NSImage(size: outSize)
        let rep = NSBitmapImageRep(cgImage: scaled)
        rep.size = outSize
        out.addRepresentation(rep)
        return out
    }

    var currentOptions: BeautifyOptions {
        BeautifyOptions(
            background: background,
            padding: CGFloat(padding),
            cornerRadius: CGFloat(cornerRadius),
            shadowStrength: CGFloat(shadowStrength),
            aspect: aspect,
            showMacWindowBar: showMacWindowBar,
            watermarkText: watermarkText
        )
    }

    func refreshPreviewAsync() {
        renderTicket += 1
        let ticket = renderTicket
        let opts = currentOptions
        let proxy = previewProxyImage

        renderQueue.async { [weak self] in
            // 丢弃已经被更新拖动覆盖的过期帧
            let rendered = BeautifyService.render(image: proxy, options: opts)
            DispatchQueue.main.async {
                guard let self = self, self.renderTicket == ticket else { return }
                self.renderedImage = rendered
            }
        }
    }

    /// 导出时使用原始无损 Retina 分辨率渲染最终成品
    func exportFullResolutionImage() -> NSImage? {
        BeautifyService.render(image: sourceImage, options: currentOptions)
    }

    func copyRendered() {
        guard let img = exportFullResolutionImage() else { return }
        ScreenCaptureService.copyToPasteboard(img)
        AppSettings.shared.recordCapture(img, label: L10n.tr("Beautify"))
        copied = true
        HUDToast.show(title: L10n.tr("HD Beautified Image Copied"), icon: "sparkles", accentColor: StudioTheme.nsAccent, duration: 2.2)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { [weak self] in
            self?.copied = false
        }
    }
}

struct BeautifyStudioView: View {
    @ObservedObject var model: BeautifyViewModel
    let onPin: (NSImage) -> Void
    let onGoogleDrive: (NSImage) -> Void
    let onSaveLocal: (NSImage) -> Void

    var body: some View {
        HStack(spacing: 0) {
            // 左侧大片实时成品舞台
            ZStack {
                StudioTheme.surfaceWell
                if let img = model.renderedImage {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .shadow(color: .black.opacity(0.14), radius: 16, y: 6)
                        .padding(28)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.top, 26)

            Rectangle().fill(StudioTheme.divider).frame(width: 1)

            // 右侧参数控制栏（上方可滚动，底部导出区固定永不被遮挡）
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        StudioSectionHeader(title: L10n.tr("Beautify Screenshot"), subtitle: L10n.tr("Rounded corners, drop shadow & studio backdrops"))
                            .padding(.top, 28)

                        // 背景预设色块（2 × 3）
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L10n.tr("Backdrop"))
                                .font(StudioTheme.fontCaptionMedium)
                                .foregroundStyle(StudioTheme.inkSecondary)

                            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                                ForEach(BeautifyBackgroundPreset.allCases) { preset in
                                    let selected = (model.background == preset)
                                    Button {
                                        model.background = preset
                                    } label: {
                                        HStack(spacing: 7) {
                                            RoundedRectangle(cornerRadius: 5)
                                                .fill(
                                                    LinearGradient(
                                                        colors: preset.gradientNSColors.map { Color(nsColor: $0) },
                                                        startPoint: .topLeading,
                                                        endPoint: .bottomTrailing
                                                    )
                                                )
                                                .frame(width: 22, height: 22)
                                                .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(StudioTheme.borderStrong, lineWidth: 0.8))
                                            Text(preset.displayName)
                                                .font(StudioTheme.fontCaptionMedium)
                                                .foregroundStyle(StudioTheme.inkPrimary)
                                            Spacer(minLength: 0)
                                        }
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 6)
                                        .background(
                                            RoundedRectangle(cornerRadius: 8)
                                                .fill(selected ? StudioTheme.accentSoft : StudioTheme.surfaceElevated)
                                                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(selected ? StudioTheme.accentBorder : StudioTheme.borderSubtle, lineWidth: 1))
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        // 比例选择
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L10n.tr("Aspect Ratio"))
                                .font(StudioTheme.fontCaptionMedium)
                                .foregroundStyle(StudioTheme.inkSecondary)
                            Picker("", selection: $model.aspect) {
                                ForEach(BeautifyAspectPreset.allCases) { a in
                                    Text(a.displayName).tag(a)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.segmented)
                        }

                        // 滑块参数
                        VStack(spacing: 11) {
                            sliderRow(L10n.tr("Padding"), valueText: "\(Int(model.padding)) px", value: $model.padding, range: 16...120)
                            sliderRow(L10n.tr("Corner Radius"), valueText: "\(Int(model.cornerRadius)) px", value: $model.cornerRadius, range: 0...28)
                            sliderRow(L10n.tr("Shadow"), valueText: "\(Int(model.shadowStrength * 100))%", value: $model.shadowStrength, range: 0...1)
                        }

                        // macOS 窗口栏开关
                        HStack {
                            Text(L10n.tr("macOS Window Titlebar"))
                                .font(StudioTheme.fontBodyMedium)
                                .foregroundStyle(StudioTheme.inkPrimary)
                            Spacer()
                            Toggle("", isOn: $model.showMacWindowBar)
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .tint(StudioTheme.accent)
                        }
                        .padding(.vertical, 2)

                        // 可选右下角签名水印
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L10n.tr("Corner Watermark"))
                                .font(StudioTheme.fontCaptionMedium)
                                .foregroundStyle(StudioTheme.inkSecondary)
                            TextField(L10n.tr("Optional signature (e.g. @yourhandle)"), text: $model.watermarkText)
                                .textFieldStyle(.roundedBorder)
                                .font(StudioTheme.fontCaption)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 14)
                }

                Rectangle().fill(StudioTheme.divider).frame(height: 1)

                // 底部固定导出区（等宽对齐，任何窗口高度都完整可见）
                VStack(spacing: 8) {
                    Button {
                        model.copyRendered()
                    } label: {
                        Text(model.copied ? L10n.tr("Beautified Image Copied") : L10n.tr("Copy Beautified Image"))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(StudioPrimaryButtonStyle(compact: false))

                    HStack(spacing: 8) {
                        Button {
                            if let img = model.exportFullResolutionImage() { onPin(img) }
                        } label: {
                            Text(L10n.tr("Pin"))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                        Button {
                            if let img = model.exportFullResolutionImage() { onGoogleDrive(img) }
                        } label: {
                            Text(L10n.tr("Save to Drive"))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                        Button {
                            if let img = model.exportFullResolutionImage() { onSaveLocal(img) }
                        } label: {
                            Text(L10n.tr("Save Local"))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
            .frame(width: 312)
            .background(
                ZStack {
                    LightFrostBackdrop(cornerRadius: 0, material: .sidebar)
                    StudioTheme.sidebarBG.opacity(0.65)
                }
            )
        }
        .frame(minWidth: 780, minHeight: 560)
        .background(StudioTheme.canvasBG)
        .ignoresSafeArea(.container, edges: .top)
    }

    private func sliderRow(_ title: String, valueText: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(StudioTheme.fontCaptionMedium)
                    .foregroundStyle(StudioTheme.inkSecondary)
                Spacer()
                Text(valueText)
                    .font(StudioTheme.fontMonoCaption)
                    .foregroundStyle(StudioTheme.inkPrimary)
            }
            Slider(value: value, in: range)
                .tint(StudioTheme.accent)
        }
    }
}
