import Foundation
import AppKit
import SwiftUI
import LucidShotCore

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
        window.title = L10n.tr("LucidShot · Text Recognition (OCR)")
        StudioWindowChrome.apply(to: window, floating: true)
        window.center()
        window.contentViewController = NSHostingController(rootView: LocalizedRootContainer { view })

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
    @Published var statusLine: String = L10n.tr("Running offline Apple Vision engine…")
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
                    self.statusLine = L10n.tr("No text or QR code found · {ms} ms", ["ms": "\(res.durationMs)"])
                } else {
                    let qrNote = self.barcodes.isEmpty ? "" : L10n.tr(" · {count} QR/barcode(s) found", ["count": "\(self.barcodes.count)"])
                    self.statusLine = L10n.tr(
                        "{lines} lines · {chars} chars · Offline {ms} ms{qr}",
                        ["lines": "\(res.blocks.count)", "chars": "\(res.fullText.count)", "ms": "\(res.durationMs)", "qr": qrNote]
                    )
                }
            } catch {
                self.barcodes = await barcodeTask
                self.isLoading = false
                self.errorMessage = error.localizedDescription
                self.statusLine = L10n.tr("Recognition Failed")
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
                    Text(L10n.tr("Offline OCR Result"))
                        .font(StudioTheme.fontHeading)
                        .foregroundStyle(StudioTheme.inkPrimary)
                    Text(model.statusLine)
                        .font(StudioTheme.fontCaption)
                        .foregroundStyle(StudioTheme.inkSecondary)
                    HStack(spacing: 8) {
                        Button(L10n.tr("Extract Table")) { SmartTableWindowController.show(image: model.image) }
                            .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                        Button(L10n.tr("Translate Image")) { onTranslate() }
                            .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                        Button(L10n.tr("Ask AI")) { onAI() }
                            .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                        Button(L10n.tr("Pin")) { onPin() }
                            .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                        Button(L10n.tr("Save to Drive")) { onGoogleDrive() }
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
                                Text(L10n.tr("Detected {type}", ["type": code.symbology]))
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
                                Button(L10n.tr("Open Link")) {
                                    NSWorkspace.shared.open(url)
                                }
                                .buttonStyle(StudioPrimaryButtonStyle(compact: true))
                            }
                            Button(L10n.tr("Copy")) {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(code.payload, forType: .string)
                                HUDToast.show(title: L10n.tr("QR Payload Copied"), icon: "qrcode", accentColor: StudioTheme.nsAccent)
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
                        Text(L10n.tr("Running offline Apple Vision OCR…"))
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
                        Button(L10n.tr("Retry")) { model.runOCR() }
                            .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    }
                } else if model.text.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.system(size: 26, weight: .light))
                            .foregroundStyle(StudioTheme.inkMuted)
                        Text(L10n.tr("No readable text detected in the screenshot"))
                            .font(StudioTheme.fontBody)
                            .foregroundStyle(StudioTheme.inkSecondary)
                        Button(L10n.tr("Analyze with AI Vision")) { onAI() }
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
                Button(L10n.tr("Re-Run OCR")) {
                    model.runOCR()
                }
                .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                .disabled(model.isLoading)

                Spacer()

                Button(model.copied ? L10n.tr("Copied to Clipboard") : L10n.tr("Copy All Text")) {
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
