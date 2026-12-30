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
        window.title = L10n.tr("LucidShot · Image Translation")
        StudioWindowChrome.apply(to: window, floating: true)
        window.center()
        window.contentViewController = NSHostingController(rootView: LocalizedRootContainer { view })

        WindowLifecycleRegistry.shared.register(window)

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        model.translate()
    }
}

enum TranslationViewTab: String, CaseIterable, Identifiable {
    case overlay = "overlay"
    case bilingual = "bilingual"
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .overlay: return L10n.tr("In-Place Overlay")
        case .bilingual: return L10n.tr("Bilingual Side-by-Side")
        }
    }
}

@MainActor
final class TranslationWindowViewModel: ObservableObject {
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

struct TranslationWindowView: View {
    @ObservedObject var model: TranslationWindowViewModel
    let onPinImage: (NSImage) -> Void
    let onGoogleDriveImage: (NSImage) -> Void
    let onAskAI: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // 顶栏控制条
            HStack(spacing: 10) {
                Picker(L10n.tr("View"), selection: $model.selectedTab) {
                    ForEach(TranslationViewTab.allCases) { tab in
                        Text(tab.displayName).tag(tab)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .fixedSize()

                Picker(L10n.tr("Target Language"), selection: $model.targetLanguage) {
                    ForEach(TranslationTargetLanguage.allCases) { lang in
                        Text(lang.displayName).tag(lang)
                    }
                }
                .labelsHidden()
                .frame(width: 105)
                .onChange(of: model.targetLanguage) { _, _ in
                    model.translate()
                }

                Picker(L10n.tr("Engine"), selection: $model.engineMode) {
                    Text(L10n.tr("Fast In-Place (No Key)")).tag(TranslationEngineMode.freeFast)
                    Text(L10n.tr("AI Vision Translation")).tag(TranslationEngineMode.aiVision)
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
                .help(L10n.tr("Re-Translate"))
                .disabled(model.isLoading)

                Button(L10n.tr("Ask AI")) {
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
                        Text(model.engineMode == .aiVision ? L10n.tr("Translating with AI vision context…") : L10n.tr("Running offline OCR & rendering in-place translation…"))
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
                            Button(L10n.tr("Retry")) { model.translate() }
                                .buttonStyle(StudioPrimaryButtonStyle(compact: true))
                            if model.engineMode == .aiVision {
                                Button(L10n.tr("Switch to Fast Mode (No Key)")) {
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
                                Text(L10n.tr("Original Image & Text"))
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
                                    Text(L10n.tr("Translation ({lang})", ["lang": model.targetLanguage.displayName]))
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
                    Button(L10n.tr("Pin Translated Image")) { onPinImage(overlayImg) }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    Button(L10n.tr("Save Translated Image to Drive")) { onGoogleDriveImage(overlayImg) }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    Button(L10n.tr("Copy Translated Image")) {
                        ScreenCaptureService.copyToPasteboard(overlayImg)
                        HUDToast.show(title: L10n.tr("Translated Image Copied"), icon: "doc.on.doc.fill", accentColor: StudioTheme.nsAccent)
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                }

                Spacer()

                Button(model.copied ? L10n.tr("Translation Copied") : L10n.tr("Copy Translation")) {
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
