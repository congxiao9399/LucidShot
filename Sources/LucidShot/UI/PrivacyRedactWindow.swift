import Foundation
import AppKit
import SwiftUI
import LucidShotCore

@MainActor
final class PrivacyRedactWindowController {
    static func show(
        image: NSImage,
        onPin: @escaping (NSImage) -> Void,
        onBeautify: @escaping (NSImage) -> Void,
        onGoogleDrive: @escaping (NSImage) -> Void,
        onSaveLocal: @escaping (NSImage) -> Void
    ) {
        let model = PrivacyRedactViewModel(sourceImage: image)
        let view = PrivacyRedactView(
            model: model,
            onPin: onPin,
            onBeautify: onBeautify,
            onGoogleDrive: onGoogleDrive,
            onSaveLocal: onSaveLocal
        )

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 920, height: 640),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.tr("LucidShot · Smart PII Auto-Redact")
        window.titleVisibility = .hidden
        window.minSize = NSSize(width: 780, height: 540)
        StudioWindowChrome.apply(to: window, floating: true)
        window.center()
        window.contentViewController = NSHostingController(rootView: LocalizedRootContainer { view })

        WindowLifecycleRegistry.shared.register(window)

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}

@MainActor
final class PrivacyRedactViewModel: ObservableObject {
    let sourceImage: NSImage

    @Published var allFindings: [SensitiveFinding] = []
    @Published var enabledKinds: Set<SensitiveInfoKind> = Set(SensitiveInfoKind.allCases) {
        didSet { reapplyRedaction() }
    }
    @Published var style: RedactionStyle = .mosaic {
        didSet { reapplyRedaction() }
    }
    @Published var showOriginal: Bool = false
    @Published var isScanning: Bool = true
    @Published var durationMs: Int = 0
    @Published var errorMessage: String? = nil
    @Published var redactedImage: NSImage? = nil
    @Published var copied: Bool = false

    init(sourceImage: NSImage, preloadedFindings: [SensitiveFinding]? = nil, durationMs: Int = 0) {
        self.sourceImage = sourceImage
        if let preloaded = preloadedFindings {
            self.allFindings = preloaded
            self.durationMs = durationMs
            self.isScanning = false
            self.redactedImage = PrivacyRedactService.renderRedacted(
                image: sourceImage,
                findings: preloaded,
                style: style
            )
        } else {
            self.redactedImage = sourceImage
            runScan()
        }
    }

    var activeFindings: [SensitiveFinding] {
        allFindings.filter { enabledKinds.contains($0.kind) }
    }

    var displayedImage: NSImage {
        if showOriginal {
            return sourceImage
        }
        return redactedImage ?? sourceImage
    }

    var finalOutputImage: NSImage {
        redactedImage ?? sourceImage
    }

    func count(for kind: SensitiveInfoKind) -> Int {
        allFindings.filter { $0.kind == kind }.count
    }

    func toggleKind(_ kind: SensitiveInfoKind) {
        if enabledKinds.contains(kind) {
            enabledKinds.remove(kind)
        } else {
            enabledKinds.insert(kind)
        }
    }

    func runScan() {
        isScanning = true
        errorMessage = nil
        let img = sourceImage
        Task {
            do {
                let res = try await PrivacyRedactService.scan(image: img)
                self.allFindings = res.allFindings
                self.durationMs = res.durationMs
                self.isScanning = false
                self.reapplyRedaction()
            } catch {
                self.isScanning = false
                self.errorMessage = error.localizedDescription
            }
        }
    }

    func reapplyRedaction() {
        let active = activeFindings
        let currentStyle = style
        let img = sourceImage
        self.redactedImage = PrivacyRedactService.renderRedacted(
            image: img,
            findings: active,
            style: currentStyle
        )
    }

    func copyRedacted() {
        ScreenCaptureService.copyToPasteboard(finalOutputImage)
        copied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            self?.copied = false
        }
    }
}

struct PrivacyRedactView: View {
    @ObservedObject var model: PrivacyRedactViewModel
    let onPin: (NSImage) -> Void
    let onBeautify: (NSImage) -> Void
    let onGoogleDrive: (NSImage) -> Void
    let onSaveLocal: (NSImage) -> Void

    var body: some View {
        HStack(spacing: 0) {
            // Left: Preview canvas + action footer
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    HStack(spacing: 7) {
                        Image(systemName: "eye.slash.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(hex: 0xDC2626))
                        Text(L10n.tr("Smart PII Auto-Redact"))
                            .font(StudioTheme.fontHeading)
                            .foregroundStyle(StudioTheme.inkPrimary)
                    }

                    if !model.isScanning {
                        Text(
                            model.activeFindings.isEmpty
                                ? L10n.tr("No sensitive data detected")
                                : L10n.tr("{count} sensitive items redacted", ["count": "\(model.activeFindings.count)"])
                        )
                        .font(StudioTheme.fontCaptionMedium)
                        .foregroundStyle(model.activeFindings.isEmpty ? StudioTheme.success : Color(hex: 0xDC2626))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(
                            (model.activeFindings.isEmpty ? StudioTheme.success : Color(hex: 0xDC2626)).opacity(0.12),
                            in: Capsule()
                        )
                    }

                    Spacer()

                    Button {
                        model.showOriginal.toggle()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: model.showOriginal ? "eye.fill" : "eye.slash")
                                .font(.system(size: 11.5, weight: .medium))
                            Text(model.showOriginal ? L10n.tr("Showing Original") : L10n.tr("Compare Original"))
                        }
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    .disabled(model.isScanning || model.activeFindings.isEmpty)
                }
                .padding(.top, 34)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                .background(StudioTheme.sidebarBG)

                Rectangle().fill(StudioTheme.divider).frame(height: 1)

                ZStack {
                    StudioTheme.surfaceWell

                    Image(nsImage: model.displayedImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(StudioTheme.borderSubtle, lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.12), radius: 14, y: 5)
                        .padding(22)

                    if model.isScanning {
                        VStack(spacing: 10) {
                            ProgressView()
                                .controlSize(.regular)
                            Text(L10n.tr("Scanning offline for API keys, emails, phones & IPs…"))
                                .font(StudioTheme.fontCaptionMedium)
                                .foregroundStyle(StudioTheme.inkPrimary)
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 14)
                        .background(StudioTheme.surfaceElevated.opacity(0.95), in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
                        .shadow(color: .black.opacity(0.16), radius: 16, y: 4)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Rectangle().fill(StudioTheme.divider).frame(height: 1)

                HStack(spacing: 8) {
                    Button(L10n.tr("Rescan")) {
                        model.runScan()
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    .disabled(model.isScanning)

                    Spacer()

                    Button(L10n.tr("Pin")) {
                        onPin(model.finalOutputImage)
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                    Button(L10n.tr("Beautify")) {
                        onBeautify(model.finalOutputImage)
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                    Button(L10n.tr("Save to Drive")) {
                        onGoogleDrive(model.finalOutputImage)
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                    Button(L10n.tr("Save Locally")) {
                        onSaveLocal(model.finalOutputImage)
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                    Button(model.copied ? L10n.tr("Copied ✓") : L10n.tr("Copy Redacted")) {
                        model.copyRedacted()
                    }
                    .buttonStyle(StudioPrimaryButtonStyle(compact: false))
                    .keyboardShortcut("c", modifiers: [.command])
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(StudioTheme.sidebarBG)
            }

            Rectangle().fill(StudioTheme.divider).frame(width: 1)

            // Right: Style & Category Controls
            VStack(spacing: 0) {
                ScrollView(showsIndicators: true) {
                    VStack(alignment: .leading, spacing: 14) {
                        StudioSectionHeader(
                            title: L10n.tr("Redaction Style"),
                            subtitle: L10n.tr("100% offline detection — zero images leave your device")
                        )
                        .padding(.top, 28)

                        VStack(spacing: 6) {
                            ForEach(RedactionStyle.allCases) { st in
                                let selected = (model.style == st)
                                Button {
                                    model.style = st
                                } label: {
                                    HStack(spacing: 9) {
                                        Image(systemName: iconForStyle(st))
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(selected ? StudioTheme.accent : StudioTheme.inkSecondary)
                                            .frame(width: 18)
                                        Text(st.displayName)
                                            .font(StudioTheme.fontBodyMedium)
                                            .foregroundStyle(StudioTheme.inkPrimary)
                                        Spacer()
                                        if selected {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(StudioTheme.accent)
                                        }
                                    }
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 8)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(selected ? StudioTheme.accentSoft : StudioTheme.surfaceElevated)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8)
                                                    .strokeBorder(selected ? StudioTheme.accentBorder : StudioTheme.borderSubtle, lineWidth: 1)
                                            )
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Rectangle().fill(StudioTheme.divider).frame(height: 1)

                        StudioSectionHeader(
                            title: L10n.tr("Sensitive Categories"),
                            subtitle: L10n.tr("Toggle categories to redact or keep visible")
                        )

                        VStack(spacing: 6) {
                            ForEach(SensitiveInfoKind.allCases) { kind in
                                let count = model.count(for: kind)
                                let isOn = model.enabledKinds.contains(kind)
                                Button {
                                    model.toggleKind(kind)
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: isOn ? "checkmark.square.fill" : "square")
                                            .font(.system(size: 14))
                                            .foregroundStyle(isOn ? StudioTheme.accent : StudioTheme.inkMuted)
                                        Text(kind.displayName)
                                            .font(StudioTheme.fontCaptionMedium)
                                            .foregroundStyle(StudioTheme.inkPrimary)
                                        Spacer()
                                        Text("\(count)")
                                            .font(StudioTheme.fontMonoCaption)
                                            .foregroundStyle(count > 0 ? Color(hex: 0xDC2626) : StudioTheme.inkMuted)
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 2)
                                            .background(
                                                (count > 0 ? Color(hex: 0xDC2626).opacity(0.12) : StudioTheme.surfaceWell),
                                                in: Capsule()
                                            )
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
                                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        if !model.activeFindings.isEmpty {
                            Rectangle().fill(StudioTheme.divider).frame(height: 1)

                            Text(L10n.tr("Detected Items ({count})", ["count": "\(model.activeFindings.count)"]))
                                .font(StudioTheme.fontCaptionMedium)
                                .foregroundStyle(StudioTheme.inkSecondary)

                            VStack(alignment: .leading, spacing: 5) {
                                ForEach(Array(model.activeFindings.prefix(12).enumerated()), id: \.offset) { _, finding in
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(Color(hex: 0xDC2626))
                                            .frame(width: 6, height: 6)
                                        Text(finding.kind.displayName)
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(StudioTheme.inkPrimary)
                                        Spacer()
                                        Text(PrivacyRedactService.maskedPreview(for: finding.matchedText))
                                            .font(StudioTheme.fontMonoCaption)
                                            .foregroundStyle(StudioTheme.inkMuted)
                                            .lineLimit(1)
                                    }
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                                }
                            }
                        }

                        if let err = model.errorMessage {
                            Text(err)
                                .font(StudioTheme.fontCaption)
                                .foregroundStyle(StudioTheme.danger)
                                .padding(8)
                                .background(StudioTheme.danger.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }

                Rectangle().fill(StudioTheme.divider).frame(height: 1)

                HStack(spacing: 6) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(StudioTheme.success)
                    Text(L10n.tr("Offline Vision Engine · {ms} ms", ["ms": "\(model.durationMs)"]))
                        .font(StudioTheme.fontCaption)
                        .foregroundStyle(StudioTheme.inkSecondary)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
            .frame(width: 288)
            .background(StudioTheme.sidebarBG)
        }
        .frame(minWidth: 780, minHeight: 540)
        .background(StudioTheme.canvasBG)
        .ignoresSafeArea(.container, edges: .top)
    }

    private func iconForStyle(_ style: RedactionStyle) -> String {
        switch style {
        case .mosaic:   return "checkerboard.rectangle"
        case .blur:     return "drop.halffull"
        case .solidBar: return "rectangle.fill"
        }
    }
}
