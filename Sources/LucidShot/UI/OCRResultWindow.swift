import Foundation
import AppKit
import SwiftUI

@MainActor
final class OCRResultWindowController {
    static func show(
        image: NSImage,
        onTranslate: @escaping (NSImage) -> Void,
        onAI: @escaping (NSImage) -> Void,
        onPin: @escaping (NSImage) -> Void,
        onGoogleDrive: @escaping (NSImage) -> Void
    ) {
        let model = OCRWindowViewModel(image: image)
        let view = OCRResultView(
            model: model,
            onTranslate: { onTranslate(image) },
            onAI: { onAI(image) },
            onPin: { onPin(image) },
            onGoogleDrive: { onGoogleDrive(image) }
        )

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 620, height: 490),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "LucidShot · 文字识别 (OCR)"
        StudioWindowChrome.apply(to: window, floating: true)
        window.center()
        window.contentViewController = NSHostingController(rootView: view)

        WindowLifecycleRegistry.shared.register(window)

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        model.runOCR()
    }
}

@MainActor
private final class OCRWindowViewModel: ObservableObject {
    let image: NSImage
    @Published var text: String = ""
    @Published var barcodes: [DetectedBarcode] = []
    @Published var isLoading: Bool = true
    @Published var errorMessage: String?
    @Published var statusLine: String = "正在调用 Apple Vision 离线引擎识别…"
    @Published var copied: Bool = false

    init(image: NSImage) {
        self.image = image
    }

    func runOCR() {
        isLoading = true
        errorMessage = nil
        Task {
            async let barcodeTask = SmartDetectorService.detectBarcodes(in: image)
            do {
                let res = try await OCRService.recognize(image: image)
                self.barcodes = await barcodeTask
                self.text = res.fullText
                self.isLoading = false
                if res.fullText.isEmpty && self.barcodes.isEmpty {
                    self.statusLine = "未识别到文字或二维码 · 耗时 \(res.durationMs)ms"
                } else {
                    let qrNote = self.barcodes.isEmpty ? "" : " · 发现 \(self.barcodes.count) 个二维码/条码"
                    self.statusLine = "\(res.blocks.count) 行 · \(res.fullText.count) 字符 · 离线耗时 \(res.durationMs)ms\(qrNote)"
                }
            } catch {
                self.barcodes = await barcodeTask
                self.isLoading = false
                self.errorMessage = error.localizedDescription
                self.statusLine = "识别失败"
            }
        }
    }

    func copyText() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        copied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { [weak self] in
            self?.copied = false
        }
    }
}

private struct OCRResultView: View {
    @ObservedObject var model: OCRWindowViewModel
    let onTranslate: () -> Void
    let onAI: () -> Void
    let onPin: () -> Void
    let onGoogleDrive: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Image(nsImage: model.image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 96, height: 60)
                    .background(StudioTheme.surfaceWell)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(StudioTheme.borderSubtle, lineWidth: 1)
                    )

                VStack(alignment: .leading, spacing: 5) {
                    Text("离线文字提取结果")
                        .font(StudioTheme.fontHeading)
                        .foregroundStyle(StudioTheme.inkPrimary)
                    Text(model.statusLine)
                        .font(StudioTheme.fontCaption)
                        .foregroundStyle(StudioTheme.inkSecondary)
                    HStack(spacing: 8) {
                        Button("提取为表格") { SmartTableWindowController.show(image: model.image) }
                            .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                        Button("识图翻译") { onTranslate() }
                            .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                        Button("问 AI") { onAI() }
                            .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                        Button("置顶贴图") { onPin() }
                            .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                        Button("存 Drive") { onGoogleDrive() }
                            .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    }
                }
                Spacer()
            }
            .padding(.top, 34)
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
            .background(StudioTheme.sidebarBG)

            // 若检测到二维码 / 条码，展示专属快捷卡片
            if !model.barcodes.isEmpty {
                Rectangle().fill(StudioTheme.divider).frame(height: 1)
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(model.barcodes) { code in
                        HStack(spacing: 10) {
                            Image(systemName: "qrcode.viewfinder")
                                .font(.system(size: 16))
                                .foregroundStyle(StudioTheme.accent)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("检测到 \(code.symbology)")
                                    .font(StudioTheme.fontCaptionMedium)
                                    .foregroundStyle(StudioTheme.inkSecondary)
                                Text(code.payload)
                                    .font(StudioTheme.fontMonoCaption)
                                    .foregroundStyle(StudioTheme.inkPrimary)
                                    .lineLimit(2)
                                    .textSelection(.enabled)
                            }
                            Spacer()
                            if let url = code.url {
                                Button("打开链接") {
                                    NSWorkspace.shared.open(url)
                                }
                                .buttonStyle(StudioPrimaryButtonStyle(compact: true))
                            }
                            Button("复制") {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(code.payload, forType: .string)
                                HUDToast.show(title: "已复制二维码内容", icon: "qrcode", accentColor: StudioTheme.nsAccent)
                            }
                            .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(StudioTheme.accentSoft)
            }

            Rectangle().fill(StudioTheme.divider).frame(height: 1)

            ZStack {
                StudioTheme.canvasBG
                if model.isLoading {
                    VStack(spacing: 10) {
                        ProgressView().controlSize(.regular)
                        Text("Apple Vision 正在本地高速识字…")
                            .font(StudioTheme.fontCaption)
                            .foregroundStyle(StudioTheme.inkSecondary)
                    }
                } else if let err = model.errorMessage {
                    VStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 26))
                            .foregroundStyle(StudioTheme.warning)
                        Text(err)
                            .font(StudioTheme.fontBody)
                            .foregroundStyle(StudioTheme.inkSecondary)
                        Button("重试") { model.runOCR() }
                            .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    }
                } else if model.text.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.system(size: 26, weight: .light))
                            .foregroundStyle(StudioTheme.inkMuted)
                        Text("未在截图中识别到可读文字")
                            .font(StudioTheme.fontBody)
                            .foregroundStyle(StudioTheme.inkSecondary)
                        Button("交给 DeepSeek AI 识图") { onAI() }
                            .buttonStyle(StudioPrimaryButtonStyle(compact: true))
                    }
                } else {
                    TextEditor(text: $model.text)
                        .font(.system(size: 13.5))
                        .foregroundStyle(StudioTheme.inkPrimary)
                        .lineSpacing(4)
                        .padding(14)
                        .scrollContentBackground(.hidden)
                        .background(StudioTheme.canvasBG)
                }
            }

            Rectangle().fill(StudioTheme.divider).frame(height: 1)

            HStack {
                Button("重新识别") {
                    model.runOCR()
                }
                .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                .disabled(model.isLoading)

                Spacer()

                Button(model.copied ? "已复制到剪贴板" : "复制全部文字") {
                    model.copyText()
                }
                .buttonStyle(StudioPrimaryButtonStyle(compact: false))
                .disabled(model.text.isEmpty)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(StudioTheme.sidebarBG)
        }
        .frame(minWidth: 520, minHeight: 400)
        .ignoresSafeArea(.container, edges: .top)
    }
}
