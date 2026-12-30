import Foundation
import AppKit
import SwiftUI
import UniformTypeIdentifiers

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
        window.title = "LucidShot · 智能表格提取"
        StudioWindowChrome.apply(to: window, floating: true)
        window.center()
        window.contentViewController = NSHostingController(rootView: view)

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
        HUDToast.show(title: "已复制表格（TSV）", subtitle: "可直接粘贴至 Excel / Numbers / 飞书表格", icon: "tablecells.fill", accentColor: StudioTheme.nsAccent)
    }

    func copyMarkdown() {
        guard let md = result?.markdown, !md.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(md, forType: .string)
        copiedMode = "md"
        HUDToast.show(title: "已复制 Markdown 表格", icon: "doc.on.doc.fill", accentColor: StudioTheme.nsAccent)
    }

    func exportCSV() {
        guard let csv = result?.csv, !csv.isEmpty else { return }
        let panel = NSSavePanel()
        panel.title = "导出 CSV 表格（UTF-8 BOM，Excel 打开不乱码）"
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
                title: "已导出 CSV 表格",
                subtitle: url.lastPathComponent,
                icon: "checkmark.circle.fill",
                accentColor: .systemGreen,
                actionTitle: "在访达显示",
                onAction: { NSWorkspace.shared.activateFileViewerSelecting([url]) }
            )
        } catch {
            HUDToast.show(title: "导出失败", subtitle: error.localizedDescription, icon: "exclamationmark.triangle.fill", accentColor: .systemOrange)
        }
    }
}

private struct SmartTableView: View {
    @ObservedObject var model: SmartTableViewModel

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text("智能表格提取")
                    .font(StudioTheme.fontHeading)
                    .foregroundStyle(StudioTheme.inkPrimary)

                Picker("引擎", selection: $model.useAI) {
                    Text("DeepSeek AI 视觉提取").tag(true)
                    Text("离线坐标重建").tag(false)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .frame(width: 260)
                .onChange(of: model.useAI) { _, _ in
                    model.extract()
                }

                Spacer()

                if let res = model.result {
                    Text("\(res.rows.count) 行 × \(res.columnCount) 列")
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
                        Text(model.useAI ? "正在调用 DeepSeek 识别表格行列结构…" : "正在离线分析 OCR 坐标重建表格…")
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
                            Button("重试") { model.extract() }
                                .buttonStyle(StudioPrimaryButtonStyle(compact: true))
                            if model.useAI {
                                Button("改用离线坐标重建") { model.useAI = false }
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
                Button("导出 .csv") { model.exportCSV() }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    .disabled(model.result == nil)
                Button("复制 Markdown") { model.copyMarkdown() }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    .disabled(model.result == nil)
                Button("复制粘贴至 Excel") { model.copyTSV() }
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
