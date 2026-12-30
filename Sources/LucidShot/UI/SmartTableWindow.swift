import Foundation
import AppKit
import SwiftUI
import UniformTypeIdentifiers
import LucidShotCore

@MainActor
final class SmartTableWindowController {
    static func show(image: NSImage) {
        let model = SmartTableViewModel(image: image)
        let view = SmartTableView(model: model)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 760, height: 540),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.tr("LucidShot · Smart Table Extraction")
        StudioWindowChrome.apply(to: window, floating: true)
        window.center()
        window.contentViewController = NSHostingController(rootView: LocalizedRootContainer { view })

        WindowLifecycleRegistry.shared.register(window)

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        model.extract()
    }
}

@MainActor
private final class SmartTableViewModel: ObservableObject {
    let image: NSImage
    @Published var useAI: Bool = AppSettings.shared.isAIConfigured
    @Published var isLoading: Bool = true
    @Published var errorMessage: String?
    @Published var result: ExtractedTableResult?
    @Published var copiedMode: String?

    init(image: NSImage) {
        self.image = image
    }

    func extract() {
        isLoading = true
        errorMessage = nil
        Task {
            do {
                let res = try await SmartDetectorService.extractTable(from: image, useAI: useAI)
                self.result = res
                self.isLoading = false
            } catch {
                self.isLoading = false
                self.errorMessage = error.localizedDescription
            }
        }
    }

    func copyTSV() {
        guard let tsv = result?.tsv, !tsv.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(tsv, forType: .string)
        copiedMode = "tsv"
        HUDToast.show(title: L10n.tr("Table Copied (TSV)"), subtitle: L10n.tr("Paste directly into Excel, Numbers, or Google Sheets"), icon: "tablecells.fill", accentColor: StudioTheme.nsAccent)
    }

    func copyMarkdown() {
        guard let md = result?.markdown, !md.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(md, forType: .string)
        copiedMode = "md"
        HUDToast.show(title: L10n.tr("Markdown Table Copied"), icon: "doc.on.doc.fill", accentColor: StudioTheme.nsAccent)
    }

    func exportCSV() {
        guard let csv = result?.csv, !csv.isEmpty else { return }
        let panel = NSSavePanel()
        panel.title = L10n.tr("Export CSV Table (UTF-8 BOM for Excel)")
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyyMMdd_HHmmss"
        panel.nameFieldStringValue = "LucidShot_Table_\(fmt.string(from: Date())).csv"
        panel.allowedContentTypes = [.commaSeparatedText]
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }

        var data = Data([0xEF, 0xBB, 0xBF]) // UTF-8 BOM
        if let body = csv.data(using: .utf8) {
            data.append(body)
        }
        do {
            try data.write(to: url, options: .atomic)
            HUDToast.show(
                title: L10n.tr("CSV Table Exported"),
                subtitle: url.lastPathComponent,
                icon: "checkmark.circle.fill",
                accentColor: .systemGreen,
                actionTitle: L10n.tr("Show in Finder"),
                onAction: { NSWorkspace.shared.activateFileViewerSelecting([url]) }
            )
        } catch {
            HUDToast.show(title: L10n.tr("Export Failed"), subtitle: error.localizedDescription, icon: "exclamationmark.triangle.fill", accentColor: .systemOrange)
        }
    }
}

private struct SmartTableView: View {
    @ObservedObject var model: SmartTableViewModel

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text(L10n.tr("Smart Table Extraction"))
                    .font(StudioTheme.fontHeading)
                    .foregroundStyle(StudioTheme.inkPrimary)

                Picker(L10n.tr("Engine"), selection: $model.useAI) {
                    Text(L10n.tr("AI Vision Extraction")).tag(true)
                    Text(L10n.tr("Offline Parser")).tag(false)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .frame(width: 260)
                .onChange(of: model.useAI) { _, _ in
                    model.extract()
                }

                Spacer()

                if let res = model.result {
                    Text(L10n.tr("{rows} rows × {cols} cols", ["rows": "\(res.rows.count)", "cols": "\(res.columnCount)"]))
                        .font(StudioTheme.fontMonoCaption)
                        .foregroundStyle(StudioTheme.inkSecondary)
                }

                Button {
                    model.extract()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                .disabled(model.isLoading)
            }
            .padding(.top, 34)
            .padding(.horizontal, 18)
            .padding(.bottom, 12)
            .background(StudioTheme.sidebarBG)

            Rectangle().fill(StudioTheme.divider).frame(height: 1)

            ZStack {
                StudioTheme.canvasBG
                if model.isLoading {
                    VStack(spacing: 10) {
                        ProgressView()
                        Text(model.useAI ? L10n.tr("Extracting table structure with AI Vision…") : L10n.tr("Reconstructing table from offline OCR coordinates…"))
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
                        HStack(spacing: 10) {
                            Button(L10n.tr("Retry")) { model.extract() }
                                .buttonStyle(StudioPrimaryButtonStyle(compact: true))
                            if model.useAI {
                                Button(L10n.tr("Use Offline Table Parser")) { model.useAI = false }
                                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                            }
                        }
                    }
                } else if let res = model.result {
                    ScrollView([.horizontal, .vertical]) {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(Array(res.rows.enumerated()), id: \.offset) { rIdx, row in
                                HStack(spacing: 0) {
                                    ForEach(0..<max(1, res.columnCount), id: \.self) { cIdx in
                                        let cell = cIdx < row.count ? row[cIdx] : ""
                                        Text(cell)
                                            .font(rIdx == 0 ? StudioTheme.fontBodyMedium : StudioTheme.fontBody)
                                            .foregroundStyle(rIdx == 0 ? StudioTheme.inkPrimary : StudioTheme.inkSecondary)
                                            .textSelection(.enabled)
                                            .frame(minWidth: 110, maxWidth: 260, alignment: .leading)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 8)
                                            .background(rIdx == 0 ? StudioTheme.sidebarBG : (rIdx % 2 == 0 ? StudioTheme.canvasBG : StudioTheme.surfaceElevated.opacity(0.45)))
                                            .overlay(
                                                Rectangle().strokeBorder(StudioTheme.divider, lineWidth: 0.5)
                                            )
                                    }
                                }
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
                        .padding(18)
                    }
                }
            }

            Rectangle().fill(StudioTheme.divider).frame(height: 1)

            HStack(spacing: 10) {
                if let label = model.result?.engineLabel {
                    Text(label)
                        .font(.system(size: 11))
                        .foregroundStyle(StudioTheme.inkMuted)
                }
                Spacer()
                Button(L10n.tr("Export .csv")) { model.exportCSV() }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    .disabled(model.result == nil)
                Button(L10n.tr("Copy Markdown")) { model.copyMarkdown() }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    .disabled(model.result == nil)
                Button(L10n.tr("Copy for Excel (TSV)")) { model.copyTSV() }
                    .buttonStyle(StudioPrimaryButtonStyle(compact: false))
                    .disabled(model.result == nil)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(StudioTheme.sidebarBG)
        }
        .frame(minWidth: 640, minHeight: 440)
        .ignoresSafeArea(.container, edges: .top)
    }
}
