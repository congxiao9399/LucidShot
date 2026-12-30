import Foundation
import AppKit
import SwiftUI
import LucidShotCore

@MainActor
final class TranslationWindowController {
    static func show(
        image: NSImage,
        onPin: @escaping (NSImage) -> Void,
        onGoogleDrive: @escaping (NSImage) -> Void,
        onAI: @escaping (NSImage) -> Void
    ) {
        let model = TranslationWindowViewModel(image: image)
        let view = TranslationWindowView(
            model: model,
            onPinImage: onPin,
            onGoogleDriveImage: onGoogleDrive,
            onAskAI: { onAI(image) }
        )

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 860, height: 580),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "LucidShot · 识图翻译"
        StudioWindowChrome.apply(to: window, floating: true)
        window.center()
        window.contentViewController = NSHostingController(rootView: view)

        WindowLifecycleRegistry.shared.register(window)

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        model.translate()
    }
}

private enum TranslationViewTab: String, CaseIterable, Identifiable {
    case overlay = "原位译图"
    case bilingual = "双语对照"
    var id: String { rawValue }
}

@MainActor
private final class TranslationWindowViewModel: ObservableObject {
    let originalImage: NSImage
    @Published var targetLanguage: TranslationTargetLanguage = AppSettings.shared.translationTarget
    @Published var engineMode: TranslationEngineMode = AppSettings.shared.translationEngine
    @Published var selectedTab: TranslationViewTab = .overlay

    @Published var isLoading: Bool = true
    @Published var errorMessage: String?
    @Published var result: ImageTranslationResult?
    @Published var copied: Bool = false

    init(image: NSImage) {
        self.originalImage = image
    }

    func translate() {
        isLoading = true
        errorMessage = nil
        AppSettings.shared.translationTarget = targetLanguage
        AppSettings.shared.translationEngine = engineMode

        Task {
            do {
                if engineMode == .aiVision && AppSettings.shared.isAIConfigured {
                    let res = try await TranslationService.translateImageWithAI(originalImage, targetLang: targetLanguage)
                    self.result = res
                    self.selectedTab = .bilingual
                } else {
                    let res = try await TranslationService.translateImageFast(originalImage, targetLang: targetLanguage)
                    self.result = res
                    if res.overlayImage == nil {
                        self.selectedTab = .bilingual
                    }
                }
                self.isLoading = false
            } catch {
                self.isLoading = false
                self.errorMessage = error.localizedDescription
            }
        }
    }

    func copyTranslatedText() {
        guard let text = result?.translatedText, !text.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        copied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { [weak self] in
            self?.copied = false
        }
    }
}

private struct TranslationWindowView: View {
    @ObservedObject var model: TranslationWindowViewModel
    let onPinImage: (NSImage) -> Void
    let onGoogleDriveImage: (NSImage) -> Void
    let onAskAI: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // 顶栏控制条
            HStack(spacing: 10) {
                Picker("视图", selection: $model.selectedTab) {
                    ForEach(TranslationViewTab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 170)

                Picker("目标语言", selection: $model.targetLanguage) {
                    ForEach(TranslationTargetLanguage.allCases) { lang in
                        Text(lang.displayName).tag(lang)
                    }
                }
                .labelsHidden()
                .frame(width: 105)
                .onChange(of: model.targetLanguage) { _, _ in
                    model.translate()
                }

                Picker("引擎", selection: $model.engineMode) {
                    Text("极速原位（免 Key）").tag(TranslationEngineMode.freeFast)
                    Text("AI 大模型直译").tag(TranslationEngineMode.aiVision)
                }
                .labelsHidden()
                .frame(width: 160)
                .onChange(of: model.engineMode) { _, _ in
                    model.translate()
                }

                Spacer()

                Button {
                    model.translate()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                .help("重新翻译")
                .disabled(model.isLoading)

                Button("深度问 AI") {
                    onAskAI()
                }
                .buttonStyle(StudioSecondaryButtonStyle(compact: true))
            }
            .padding(.top, 34)
            .padding(.horizontal, 18)
            .padding(.bottom, 12)
            .background(StudioTheme.sidebarBG)

            Rectangle().fill(StudioTheme.divider).frame(height: 1)

            // 主展示区
            ZStack {
                StudioTheme.canvasBG
                if model.isLoading {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text(model.engineMode == .aiVision ? "AI 正在结合画面语境精准翻译…" : "正在离线 OCR 识别并渲染原位译图…")
                            .font(StudioTheme.fontCaption)
                            .foregroundStyle(StudioTheme.inkSecondary)
                    }
                } else if let err = model.errorMessage {
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(StudioTheme.warning)
                        Text(err)
                            .font(StudioTheme.fontBody)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(StudioTheme.inkSecondary)
                            .padding(.horizontal, 36)
                        HStack(spacing: 10) {
                            Button("重试") { model.translate() }
                                .buttonStyle(StudioPrimaryButtonStyle(compact: true))
                            if model.engineMode == .aiVision {
                                Button("切回免 Key 极速翻译") {
                                    model.engineMode = .freeFast
                                }
                                .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                            }
                        }
                    }
                } else if let res = model.result {
                    if model.selectedTab == .overlay, let overlayImg = res.overlayImage {
                        ScrollView([.horizontal, .vertical]) {
                            Image(nsImage: overlayImg)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(maxWidth: 820)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .strokeBorder(StudioTheme.borderSubtle, lineWidth: 1)
                                )
                                .shadow(color: .black.opacity(0.35), radius: 14, y: 6)
                                .padding(20)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        HSplitView {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("原图与原文")
                                    .font(StudioTheme.fontCaptionMedium)
                                    .foregroundStyle(StudioTheme.inkSecondary)
                                Image(nsImage: model.originalImage)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(maxHeight: 220)
                                    .background(StudioTheme.surfaceWell)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
                                ScrollView {
                                    Text(res.originalText)
                                        .font(StudioTheme.fontBody)
                                        .foregroundStyle(StudioTheme.inkSecondary)
                                        .lineSpacing(3.5)
                                        .textSelection(.enabled)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                            .padding(18)
                            .frame(minWidth: 280)
                            .background(StudioTheme.canvasBG)

                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("译文（\(model.targetLanguage.displayName)）")
                                        .font(StudioTheme.fontCaptionMedium)
                                        .foregroundStyle(StudioTheme.inkSecondary)
                                    Spacer()
                                    Text(res.engineDescription)
                                        .font(.system(size: 11))
                                        .foregroundStyle(StudioTheme.inkMuted)
                                }
                                ScrollView {
                                    Text(res.translatedText)
                                        .font(.system(size: 14))
                                        .foregroundStyle(StudioTheme.inkPrimary)
                                        .lineSpacing(5)
                                        .textSelection(.enabled)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                            .padding(18)
                            .frame(minWidth: 320)
                            .background(StudioTheme.canvasBG)
                        }
                    }
                }
            }

            Rectangle().fill(StudioTheme.divider).frame(height: 1)

            // 底部动作条
            HStack(spacing: 10) {
                if let overlayImg = model.result?.overlayImage {
                    Button("原位译图置顶贴图") { onPinImage(overlayImg) }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    Button("译图存 Google Drive") { onGoogleDriveImage(overlayImg) }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    Button("复制译图") {
                        ScreenCaptureService.copyToPasteboard(overlayImg)
                        HUDToast.show(title: "已复制原位译图", icon: "doc.on.doc.fill", accentColor: StudioTheme.nsAccent)
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                }

                Spacer()

                Button(model.copied ? "已复制译文" : "复制译文") {
                    model.copyTranslatedText()
                }
                .buttonStyle(StudioPrimaryButtonStyle(compact: false))
                .disabled((model.result?.translatedText ?? "").isEmpty)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(StudioTheme.sidebarBG)
        }
        .frame(minWidth: 700, minHeight: 480)
        .ignoresSafeArea(.container, edges: .top)
    }
}
