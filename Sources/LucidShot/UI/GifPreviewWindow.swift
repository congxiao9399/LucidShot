import Foundation
import AppKit
import SwiftUI
import UniformTypeIdentifiers
import LucidShotCore

@MainActor
final class GifPreviewWindowController {
    static func show(
        result: RecordedGifResult,
        onSaveGoogleDrive: @escaping (URL) -> Void,
        onReRecord: (() -> Void)? = nil
    ) {
        // 录制完成即自动将动态 GIF 写入剪贴板，用户切回微信/飞书/访达直接 ⌘V 即可粘贴！
        GifRecorderEngine.copyGifToPasteboard(fileURL: result.fileURL)

        let model = GifPreviewViewModel(result: result)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 780, height: 560),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.tr("LucidShot · GIF Preview & Export")
        window.titleVisibility = .hidden
        window.minSize = NSSize(width: 680, height: 460)
        // 使用常规窗口层级（非 .floating），避免系统保存面板被压在窗口背后
        StudioWindowChrome.apply(to: window, floating: false)
        window.center()

        model.hostWindow = window

        let view = GifPreviewStudioView(
            model: model,
            onSaveGoogleDrive: { onSaveGoogleDrive(result.fileURL) },
            onReRecord: onReRecord.map { cb in
                { [weak window] in
                    window?.orderOut(nil)
                    window?.close()
                    cb()
                }
            }
        )
        window.contentViewController = NSHostingController(rootView: LocalizedRootContainer { view })

        WindowLifecycleRegistry.shared.register(window) {
            model.hostWindow = nil
        }

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)

        HUDToast.show(
            title: L10n.tr("GIF Created & Copied to Clipboard"),
            subtitle: L10n.tr("Press ⌘V to paste into chat apps or Finder, or save from this window"),
            icon: "checkmark.circle.fill",
            accentColor: StudioTheme.nsAccent,
            duration: 3.2
        )
    }
}

@MainActor
private final class GifPreviewViewModel: ObservableObject {
    let result: RecordedGifResult
    weak var hostWindow: NSWindow?
    @Published var copied: Bool = true
    @Published var savedURL: URL? = nil

    init(result: RecordedGifResult) {
        self.result = result
    }

    func copyGif() {
        GifRecorderEngine.copyGifToPasteboard(fileURL: result.fileURL)
        copied = true
        HUDToast.show(
            title: L10n.tr("Animated GIF Copied to Clipboard"),
            subtitle: L10n.tr("Press ⌘V in any chat app, Finder, or browser to paste the GIF"),
            icon: "doc.on.doc.fill",
            accentColor: StudioTheme.nsAccent,
            duration: 2.8
        )
    }

    /// 一键快速保存到默认本地截图目录（无需弹窗，即点即存）
    func quickSaveLocal() {
        let dirURL = URL(fileURLWithPath: AppSettings.shared.localSaveFolder, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)
            var dest = dirURL.appendingPathComponent(result.fileURL.lastPathComponent)
            if FileManager.default.fileExists(atPath: dest.path) {
                let stem = result.fileURL.deletingPathExtension().lastPathComponent
                dest = dirURL.appendingPathComponent("\(stem)_\(Int(Date().timeIntervalSince1970) % 10000).gif")
            }
            try FileManager.default.copyItem(at: result.fileURL, to: dest)
            savedURL = dest
            HUDToast.show(
                title: L10n.tr("GIF Saved Locally"),
                subtitle: dest.path.replacingOccurrences(of: NSHomeDirectory(), with: "~"),
                icon: "checkmark.circle.fill",
                accentColor: .systemGreen,
                duration: 4.0,
                actionTitle: L10n.tr("Show in Finder"),
                onAction: { NSWorkspace.shared.activateFileViewerSelecting([dest]) }
            )
        } catch {
            HUDToast.show(title: L10n.tr("Save Failed"), subtitle: error.localizedDescription, icon: "exclamationmark.triangle.fill", accentColor: .systemOrange)
        }
    }

    /// 以原生 Sheet 弹窗方式另存为任意路径（绝不被窗口遮挡）
    func saveAsLocal() {
        let panel = NSSavePanel()
        panel.title = L10n.tr("Save Animated GIF Locally")
        let dirURL = URL(fileURLWithPath: AppSettings.shared.localSaveFolder, isDirectory: true)
        try? FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)
        panel.directoryURL = dirURL
        panel.nameFieldStringValue = result.fileURL.lastPathComponent
        panel.allowedContentTypes = [.gif]

        let finishSave: (URL?) -> Void = { [weak self] dest in
            guard let self = self, let dest = dest else { return }
            do {
                if FileManager.default.fileExists(atPath: dest.path) {
                    try FileManager.default.removeItem(at: dest)
                }
                try FileManager.default.copyItem(at: self.result.fileURL, to: dest)
                self.savedURL = dest
                HUDToast.show(
                    title: L10n.tr("GIF Exported"),
                    subtitle: dest.lastPathComponent,
                    icon: "checkmark.circle.fill",
                    accentColor: .systemGreen,
                    duration: 4.0,
                    actionTitle: L10n.tr("Show in Finder"),
                    onAction: { NSWorkspace.shared.activateFileViewerSelecting([dest]) }
                )
            } catch {
                HUDToast.show(title: L10n.tr("Save Failed"), subtitle: error.localizedDescription, icon: "exclamationmark.triangle.fill", accentColor: .systemOrange)
            }
        }

        if let win = hostWindow {
            panel.beginSheetModal(for: win) { response in
                if response == .OK {
                    Task { @MainActor in finishSave(panel.url) }
                }
            }
        } else {
            NSApp.activate(ignoringOtherApps: true)
            if panel.runModal() == .OK {
                finishSave(panel.url)
            }
        }
    }
}

/// 严格自适应缩放的 GIF 播放容器（intrinsicContentSize 返回 noIntrinsicMetric，绝不把底部按钮挤出窗口！）
private final class AspectFitGifContainerView: NSView {
    private let imageView = NSImageView()
    private var naturalSize: NSSize = NSSize(width: 400, height: 300)

    override var intrinsicContentSize: NSSize {
        NSSize(width: NSView.noIntrinsicMetric, height: NSView.noIntrinsicMetric)
    }

    init(fileURL: URL) {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor

        imageView.imageScaling = .scaleAxesIndependently
        imageView.animates = true
        imageView.wantsLayer = true
        imageView.layer?.cornerRadius = 10
        imageView.layer?.masksToBounds = true
        imageView.layer?.borderWidth = 1
        imageView.layer?.borderColor = StudioTheme.nsBorderSubtle.cgColor

        if let img = NSImage(contentsOf: fileURL) {
            imageView.image = img
            if img.size.width > 1 && img.size.height > 1 {
                naturalSize = img.size
            }
        }
        addSubview(imageView)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        imageView.animates = false
        imageView.image = nil
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            // 窗口关闭或卸载后立刻停止 GIF 动画解码并释放多帧图像缓冲，防止离屏空转耗电与占内存
            imageView.animates = false
            imageView.image = nil
        }
    }

    override func layout() {
        super.layout()
        guard bounds.width > 8, bounds.height > 8, naturalSize.width > 0, naturalSize.height > 0 else { return }
        let ratio = min(1.0, min(bounds.width / naturalSize.width, bounds.height / naturalSize.height))
        let w = floor(naturalSize.width * ratio)
        let h = floor(naturalSize.height * ratio)
        imageView.frame = NSRect(
            x: floor((bounds.width - w) / 2),
            y: floor((bounds.height - h) / 2),
            width: w,
            height: h
        )
    }
}

private struct AnimatedGifPlayerView: NSViewRepresentable {
    let fileURL: URL

    func makeNSView(context: Context) -> AspectFitGifContainerView {
        AspectFitGifContainerView(fileURL: fileURL)
    }

    func updateNSView(_ nsView: AspectFitGifContainerView, context: Context) {}
}

private struct GifPreviewStudioView: View {
    @ObservedObject var model: GifPreviewViewModel
    let onSaveGoogleDrive: () -> Void
    let onReRecord: (() -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            // 顶部信息栏（始终固定顶部）
            HStack(spacing: 12) {
                HStack(spacing: 7) {
                    Circle().fill(Color(hex: 0xE11D48)).frame(width: 8, height: 8)
                    Text(L10n.tr("GIF Preview & Export"))
                        .font(StudioTheme.fontHeading)
                        .foregroundStyle(StudioTheme.inkPrimary)
                }

                Spacer()

                Text("\(model.result.pixelWidth)×\(model.result.pixelHeight) · \(model.result.fps) fps · \(model.result.formattedDuration) · \(model.result.formattedSize)")
                    .font(StudioTheme.fontMonoCaption)
                    .foregroundStyle(StudioTheme.inkSecondary)
            }
            .padding(.top, 32)
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
            .background(StudioTheme.sidebarBG)

            Rectangle().fill(StudioTheme.divider).frame(height: 1)

            // 中央等比自适应播放舞台（支持直接拖出 GIF 文件发送到微信 / 飞书 / 访达！）
            ZStack(alignment: .bottom) {
                StudioTheme.surfaceWell

                AnimatedGifPlayerView(fileURL: model.result.fileURL)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.horizontal, 24)
                    .padding(.top, 18)
                    .padding(.bottom, 34)
                    .onDrag {
                        NSItemProvider(contentsOf: model.result.fileURL) ?? NSItemProvider()
                    }

                Text(L10n.tr("Copied to clipboard (⌘V to paste) · Or drag the GIF preview above into any app or Finder"))
                    .font(.system(size: 11))
                    .foregroundStyle(StudioTheme.inkMuted)
                    .padding(.bottom, 8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()

            Rectangle().fill(StudioTheme.divider).frame(height: 1)

            // 底部固定操作栏（绝不被预览图挤出屏幕！）
            HStack(spacing: 8) {
                if let reRecord = onReRecord {
                    Button(L10n.tr("Re-Record")) {
                        reRecord()
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                }

                Button(L10n.tr("Show in Finder")) {
                    NSWorkspace.shared.activateFileViewerSelecting([model.savedURL ?? model.result.fileURL])
                }
                .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                Spacer(minLength: 8)

                Button(L10n.tr("Quick Save")) {
                    model.quickSaveLocal()
                }
                .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                .keyboardShortcut("s", modifiers: [.command])
                .help(L10n.tr("Save immediately to default local folder (⌘S)"))

                Button(L10n.tr("Save As…")) {
                    model.saveAsLocal()
                }
                .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                .keyboardShortcut("s", modifiers: [.command, .shift])
                .help(L10n.tr("Choose any folder & filename to save (⇧⌘S)"))

                Button(L10n.tr("Save to Drive")) {
                    onSaveGoogleDrive()
                }
                .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                Button(model.copied ? L10n.tr("GIF Copied (⌘C)") : L10n.tr("Copy GIF (⌘C)")) {
                    model.copyGif()
                }
                .buttonStyle(StudioPrimaryButtonStyle(compact: false))
                .keyboardShortcut("c", modifiers: [.command])
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(StudioTheme.sidebarBG)
        }
        .frame(minWidth: 680, minHeight: 460)
        .background(StudioTheme.canvasBG)
        .ignoresSafeArea(.container, edges: .top)
    }
}
