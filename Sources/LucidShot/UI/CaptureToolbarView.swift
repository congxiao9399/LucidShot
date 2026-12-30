import Foundation
import AppKit
import SwiftUI
import LucidShotCore

enum StickerPickerCategory: Int, CaseIterable, Identifiable {
    case emoji = 0
    case symbol = 1
    case custom = 2

    var id: Int { rawValue }
    var title: String {
        switch self {
        case .emoji:  return L10n.tr("Emoji")
        case .symbol: return L10n.tr("Icons")
        case .custom: return L10n.tr("Custom")
        }
    }
}

enum CaptureToolbarAction {
    case pin, beautify, redact, scroll, gif, recordVideo, ocr, table, translate, ai, googleDrive, save, copy, cancel
    case undo, deleteSelected
    case selectTool(AnnotationTool)
    case selectColor(NSColor)
    case selectStrokeWidth(CGFloat)
    case selectArrowStyle(ArrowStyle)
    case selectShapeDashed(Bool)
    case toggleSelectionShape
    case selectSticker(StickerKind)
    case selectStickerSize(CGFloat)
    case selectStickerCategory(StickerPickerCategory)
    case importCustomSticker
    case openBarcode(DetectedBarcode)
}

@MainActor
final class CaptureToolbarState: ObservableObject {
    @Published var activeTool: AnnotationTool = .none
    @Published var selectionShape: CaptureSelectionShape = .rectangle
    @Published var arrowStyle: ArrowStyle = .solid
    @Published var shapeDashed: Bool = false
    @Published var selectedColorIndex: Int = 0
    @Published var selectedStrokeIndex: Int = 1
    @Published var canUndo: Bool = false
    @Published var hasSelectedAnnotation: Bool = false
    @Published var nextStepNumber: Int = 1
    @Published var detectedBarcode: DetectedBarcode? = nil
    @Published var hoveredID: String? = nil
    @Published var hoveredHint: String? = nil
    @Published var subBarOnTop: Bool = false

    // 贴纸 / 表情包 / 矢量标识选择状态
    @Published var stickerCategory: StickerPickerCategory = .emoji
    @Published var emojiSubCategory: EmojiSubCategory = .popular
    @Published var selectedSticker: StickerKind = .emoji("🔥")
    @Published var stickerSize: CGFloat = 56 // 连续无级控制：18...240 pt（画布拖拽支持至 360 pt）
    @Published var hoveredStickerLabel: String? = nil

    let palette: [(name: String, nsColor: NSColor, color: Color)] = [
        (L10n.tr("Coral Red"), NSColor(srgbRed: 0.90, green: 0.16, blue: 0.30, alpha: 1), Color(hex: 0xE11D48)),
        (L10n.tr("Amber"), NSColor(srgbRed: 0.98, green: 0.78, blue: 0.08, alpha: 1), Color(hex: 0xFACC15)),
        (L10n.tr("Emerald"), NSColor(srgbRed: 0.04, green: 0.65, blue: 0.42, alpha: 1), Color(hex: 0x059669)),
        (L10n.tr("Cobalt"), NSColor(srgbRed: 0.114, green: 0.424, blue: 0.949, alpha: 1), Color(hex: 0x1D6CF2)),
        (L10n.tr("Obsidian"), NSColor(srgbRed: 0.06, green: 0.09, blue: 0.16, alpha: 1), Color(hex: 0x0F172A))
    ]

    let strokeWidths: [CGFloat] = [2.0, 3.5, 5.5]

    var currentNSColor: NSColor {
        palette[min(max(0, selectedColorIndex), palette.count - 1)].nsColor
    }

    var currentSwiftColor: Color {
        palette[min(max(0, selectedColorIndex), palette.count - 1)].color
    }

    var currentStrokeWidth: CGFloat {
        strokeWidths[min(max(0, selectedStrokeIndex), strokeWidths.count - 1)]
    }

    var currentStickerSize: CGFloat {
        stickerSize
    }

    var showsSubBar: Bool {
        activeTool != .none
    }

    var activeToolSummary: String {
        switch activeTool {
        case .select:      return hasSelectedAnnotation ? L10n.tr("Selected (Drag to move · ⌫ Delete)") : L10n.tr("Click an annotation or sticker to move or delete")
        case .rectangle:   return L10n.tr("Rectangle")
        case .ellipse:     return L10n.tr("Circle / Ellipse")
        case .arrow:       return L10n.tr("{style} Arrow", ["style": arrowStyle.title])
        case .brush:       return L10n.tr("Brush")
        case .highlighter: return L10n.tr("Highlighter")
        case .stepNumber:  return L10n.tr("Step #{number}", ["number": "\(nextStepNumber)"])
        case .text:        return L10n.tr("Text")
        case .sticker:     return L10n.tr("Stickers / Icons")
        case .mosaic:      return L10n.tr("Pixel Mosaic")
        case .blur:        return L10n.tr("Gaussian Blur")
        case .none:        return ""
        }
    }

    func reset() {
        activeTool = .none
        canUndo = false
        hasSelectedAnnotation = false
        nextStepNumber = 1
        detectedBarcode = nil
        hoveredID = nil
        hoveredHint = nil
    }
}

/// 自适应浅色磨砂 / 深空曜石光学悬浮工具栏（含贴纸表情包库、GIF 录制、美化、长图、AI、Drive）
struct CaptureToolbarDockView: View {
    @ObservedObject var state: CaptureToolbarState
    @ObservedObject private var stickerLib = StickerLibrary.shared
    let onAction: (CaptureToolbarAction) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            if state.subBarOnTop {
                topAccessoryRow
            }

            mainDockBar

            if !state.subBarOnTop {
                topAccessoryRow
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .fixedSize()
    }

    // MARK: - 1. 主悬浮磨砂操作栏（上下双行紧凑对称布局：~596pt 宽）

    private var mainDockBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            // 第一行：选区形状 + 全部绘图/贴纸标注工具 + 撤销 | 保存 / 取消 / 主复制按钮
            HStack(spacing: 2) {
                selectionShapeToggleBtn

                opticalDivider

                HStack(spacing: 2) {
                    toolIconBtn(id: "sel", tool: .select, symbol: "cursorarrow", hint: L10n.tr("Select / Move / Delete  D"))
                    toolIconBtn(id: "rect", tool: .rectangle, symbol: "rectangle", hint: L10n.tr("Rectangle (Hold Shift for Square)  R"))
                    toolIconBtn(id: "ellipse", tool: .ellipse, symbol: "circle", hint: L10n.tr("Ellipse (Hold Shift for Circle)  C"))
                    toolIconBtn(id: "arrow", tool: .arrow, symbol: "arrow.up.right", hint: L10n.tr("Arrow (5 Styles)  V"))
                    toolIconBtn(id: "brush", tool: .brush, symbol: "scribble.variable", hint: L10n.tr("Freehand Brush  B"))
                    toolIconBtn(id: "hl", tool: .highlighter, symbol: "highlighter", hint: L10n.tr("Highlighter  H"))
                    toolIconBtn(id: "step", tool: .stepNumber, symbol: "1.circle", hint: L10n.tr("Step Numbers ①②③  N"))
                    toolIconBtn(id: "text", tool: .text, symbol: "character.cursor.ibeam", hint: L10n.tr("Text Annotation  T"))
                    toolIconBtn(id: "sticker", tool: .sticker, symbol: "face.smiling", hint: L10n.tr("Emoji / Vector Icons / Custom Stickers  K"))
                    toolIconBtn(id: "mosaic", tool: .mosaic, symbol: "checkerboard.rectangle", hint: L10n.tr("Pixel Mosaic  M"))
                    toolIconBtn(id: "blur", tool: .blur, symbol: "drop.halffull", hint: L10n.tr("Gaussian Blur  F"))

                    actionIconBtn(
                        id: "undo",
                        symbol: "arrow.uturn.backward",
                        hint: L10n.tr("Undo Annotation  ⌘Z"),
                        enabled: state.canUndo,
                        tint: StudioTheme.inkPrimary
                    ) {
                        onAction(.undo)
                    }
                }

                Spacer(minLength: 6)

                opticalDivider

                HStack(spacing: 3) {
                    actionIconBtn(id: "save", symbol: "square.and.arrow.down", hint: L10n.tr("Save Locally  S"), enabled: true, tint: StudioTheme.inkSecondary) {
                        onAction(.save)
                    }
                    actionIconBtn(id: "cancel", symbol: "xmark", hint: L10n.tr("Cancel  Esc"), enabled: true, tint: StudioTheme.inkSecondary) {
                        onAction(.cancel)
                    }
                    primaryCopyButton
                }
            }

            Rectangle()
                .fill(StudioTheme.divider)
                .frame(height: 1)

            // 第二行：核心智能功能（置顶 / 美化 / 长图 / GIF / 录屏 / 提字 / 表格 / 翻译 / AI / Drive）
            HStack(spacing: 3) {
                featureChip(id: "pin", symbol: "pin.fill", title: L10n.tr("Pin"), hint: L10n.tr("Pin Floating Screenshot  P"), iconTint: Color(hex: 0x2563EB)) {
                    onAction(.pin)
                }
                featureChip(id: "beautify", symbol: "wand.and.stars", title: L10n.tr("Beautify"), hint: L10n.tr("Beautify Screenshot  U"), iconTint: Color(hex: 0xDB2777)) {
                    onAction(.beautify)
                }
                featureChip(id: "redact", symbol: "eye.slash.fill", title: L10n.tr("Redact"), hint: L10n.tr("Auto-Redact Sensitive Info (API Keys / PII)  Z"), iconTint: Color(hex: 0xDC2626)) {
                    onAction(.redact)
                }
                featureChip(id: "scroll", symbol: "scroll", title: L10n.tr("Scroll"), hint: L10n.tr("Scrolling Capture  W"), iconTint: Color(hex: 0x0284C7)) {
                    onAction(.scroll)
                }
                featureChip(id: "gif", symbol: "record.circle", title: "GIF", hint: L10n.tr("Record Animated GIF  I"), iconTint: Color(hex: 0xE11D48)) {
                    onAction(.gif)
                }
                featureChip(id: "rec", symbol: "video.fill", title: L10n.tr("Record"), hint: L10n.tr("Auto-Zoom Recording  Y"), iconTint: Color(hex: 0xEA580C)) {
                    onAction(.recordVideo)
                }
                featureChip(id: "ocr", symbol: "doc.text.viewfinder", title: L10n.tr("OCR"), hint: L10n.tr("Offline OCR & QR Scan  O"), iconTint: StudioTheme.inkPrimary) {
                    onAction(.ocr)
                }
                featureChip(id: "table", symbol: "tablecells", title: L10n.tr("Table"), hint: L10n.tr("Extract Table (Excel / CSV)  E"), iconTint: Color(hex: 0x059669)) {
                    onAction(.table)
                }
                featureChip(id: "trans", symbol: "character.bubble", title: L10n.tr("Translate"), hint: L10n.tr("In-Place / Bilingual Translation  L"), iconTint: Color(hex: 0x7C3AED)) {
                    onAction(.translate)
                }
                featureChip(id: "ai", symbol: "sparkles", title: "AI", hint: L10n.tr("AI Vision Q&A  A"), iconTint: Color(hex: 0x4F46E5)) {
                    onAction(.ai)
                }
                featureChip(id: "drive", symbol: "externaldrive.badge.icloud", title: "Drive", hint: L10n.tr("Save to Google Drive + AI Naming  G"), iconTint: Color(hex: 0x16A34A)) {
                    onAction(.googleDrive)
                }
            }
            .frame(minWidth: 578, maxWidth: .infinity, alignment: .center)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(AdaptiveFrostSurface(cornerRadius: 13, shadowRadius: 16, shadowY: 6))
    }

    // MARK: - 2. 辅助副胶囊行（贴纸选择器 / 调色线宽抽屉 / 二维码浮标 / 悬停提示）

    @ViewBuilder
    private var topAccessoryRow: some View {
        HStack(alignment: state.subBarOnTop ? .bottom : .top, spacing: 8) {
            if state.activeTool == .sticker {
                stickerPickerDrawer
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else if state.showsSubBar {
                annotationStyleDrawer
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }

            if let code = state.detectedBarcode {
                barcodePill(code)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }

            if let hint = state.hoveredHint, !hint.isEmpty, !state.showsSubBar {
                Text(hint)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(StudioTheme.inkPrimary)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(AdaptiveFrostSurface(cornerRadius: 8, shadowRadius: 8, shadowY: 3))
            }
            Spacer(minLength: 0)
        }
        .frame(minHeight: state.activeTool == .sticker ? 0 : 40, alignment: .leading)
        .animation(.easeOut(duration: 0.16), value: state.activeTool)
        .animation(.easeOut(duration: 0.16), value: state.detectedBarcode?.id)
    }

    // MARK: - 表情包 / 矢量图标 / 自定义贴纸选择器面板（平铺网格 + 无级大小滑块）

    private var stickerPickerDrawer: some View {
        let sizeBinding = Binding<Double>(
            get: { Double(min(240, max(18, state.stickerSize))) },
            set: { newVal in
                let rounded = CGFloat(round(newVal))
                state.stickerSize = rounded
                onAction(.selectStickerSize(rounded))
            }
        )

        return VStack(alignment: .leading, spacing: 9) {
            // 顶栏：分类标签 + 无级大小滑块与实时像素读数
            HStack(spacing: 10) {
                HStack(spacing: 2) {
                    ForEach(StickerPickerCategory.allCases) { cat in
                        let active = (state.stickerCategory == cat)
                        Button {
                            state.stickerCategory = cat
                            onAction(.selectStickerCategory(cat))
                        } label: {
                            Text(cat.title)
                                .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                                .foregroundStyle(active ? .white : StudioTheme.inkSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(
                                    RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                                        .fill(active ? StudioTheme.accent : .clear)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(2)
                .background(StudioTheme.surfaceHover, in: RoundedRectangle(cornerRadius: 8))

                Spacer(minLength: 8)

                // 无级自由尺寸控制（滑块 + 微调按钮 + 像素显示）
                HStack(spacing: 6) {
                    Text(L10n.tr("Size"))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(StudioTheme.inkSecondary)

                    Button {
                        let next = max(18, round(state.stickerSize - 8))
                        state.stickerSize = next
                        onAction(.selectStickerSize(next))
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(StudioTheme.inkPrimary)
                            .frame(width: 20, height: 20)
                            .background(StudioTheme.surfaceHover, in: RoundedRectangle(cornerRadius: 5))
                    }
                    .buttonStyle(.plain)

                    Slider(value: sizeBinding, in: 18...240)
                        .controlSize(.small)
                        .tint(StudioTheme.accent)
                        .frame(width: 118)

                    Button {
                        let next = min(240, round(state.stickerSize + 8))
                        state.stickerSize = next
                        onAction(.selectStickerSize(next))
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(StudioTheme.inkPrimary)
                            .frame(width: 20, height: 20)
                            .background(StudioTheme.surfaceHover, in: RoundedRectangle(cornerRadius: 5))
                    }
                    .buttonStyle(.plain)

                    Text("\(Int(round(state.stickerSize)))px")
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(StudioTheme.accent)
                        .frame(width: 42, alignment: .trailing)
                }
            }

            Rectangle().fill(StudioTheme.divider).frame(height: 1)

            // 中区：一屏全览平铺网格（无需左右滑动！）
            switch state.stickerCategory {
            case .emoji:
                VStack(alignment: .leading, spacing: 7) {
                    // 5 大表情子分类标签（共 170 个精选 Emoji）
                    HStack(spacing: 4) {
                        ForEach(EmojiSubCategory.allCases) { sub in
                            let active = (state.emojiSubCategory == sub)
                            Button {
                                state.emojiSubCategory = sub
                                onAction(.selectStickerCategory(.emoji))
                            } label: {
                                Text(sub.title)
                                    .font(.system(size: 10.5, weight: active ? .semibold : .medium))
                                    .foregroundStyle(active ? StudioTheme.accent : StudioTheme.inkSecondary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(
                                        RoundedRectangle(cornerRadius: 5.5, style: .continuous)
                                            .fill(active ? StudioTheme.accentSoft : StudioTheme.surfaceHover.opacity(0.45))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                        Text(L10n.tr("170 Built-In"))
                            .font(.system(size: 10))
                            .foregroundStyle(StudioTheme.inkMuted)
                    }

                    LazyVGrid(
                        columns: Array(repeating: GridItem(.fixed(38), spacing: 5), count: 10),
                        spacing: 5
                    ) {
                        ForEach(stickerLib.emojis(for: state.emojiSubCategory), id: \.self) { em in
                            let kind = StickerKind.emoji(em)
                            let selected = (state.selectedSticker == kind)
                            Button {
                                state.selectedSticker = kind
                                onAction(.selectSticker(kind))
                            } label: {
                                Text(em)
                                    .font(.system(size: 21))
                                    .frame(width: 38, height: 34)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(selected ? StudioTheme.accentSoft : StudioTheme.surfaceHover.opacity(0.42))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .strokeBorder(selected ? StudioTheme.accent : .clear, lineWidth: 1.5)
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

            case .symbol:
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text(L10n.tr("Icon Color"))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(StudioTheme.inkSecondary)
                        colorDotRow
                        Spacer()
                        if let lbl = state.hoveredStickerLabel {
                            Text(lbl)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(StudioTheme.accent)
                        }
                    }

                    LazyVGrid(
                        columns: Array(repeating: GridItem(.fixed(38), spacing: 5), count: 10),
                        spacing: 6
                    ) {
                        ForEach(stickerLib.builtInSymbols, id: \.name) { sym in
                            let kind = StickerKind.symbol(sym.name)
                            let selected = (state.selectedSticker == kind)
                            Button {
                                state.selectedSticker = kind
                                onAction(.selectSticker(kind))
                            } label: {
                                Image(systemName: sym.name)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(state.currentSwiftColor)
                                    .frame(width: 38, height: 34)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(selected ? StudioTheme.accentSoft : StudioTheme.surfaceHover.opacity(0.45))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .strokeBorder(selected ? StudioTheme.accent : .clear, lineWidth: 1.5)
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                            .help(sym.label)
                            .onHover { over in
                                state.hoveredStickerLabel = over ? sym.label : (state.hoveredStickerLabel == sym.label ? nil : state.hoveredStickerLabel)
                            }
                        }
                    }
                }

            case .custom:
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Button {
                            onAction(.importCustomSticker)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 12))
                                Text(L10n.tr("Import Custom Stickers / Transparent PNG Icons"))
                                    .font(.system(size: 11.5, weight: .semibold))
                            }
                            .foregroundStyle(StudioTheme.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(StudioTheme.accentSoft, in: RoundedRectangle(cornerRadius: 7))
                        }
                        .buttonStyle(.plain)

                        Spacer()
                        Text(L10n.tr("{count} saved", ["count": "\(stickerLib.customStickers.count)"]))
                            .font(.system(size: 11))
                            .foregroundStyle(StudioTheme.inkMuted)
                    }

                    if stickerLib.customStickers.isEmpty {
                        HStack {
                            Spacer()
                            Text(L10n.tr("Import PNG / JPG / WebP / GIF stickers or stamps once and reuse anytime"))
                                .font(.system(size: 11.5))
                                .foregroundStyle(StudioTheme.inkMuted)
                                .padding(.vertical, 24)
                            Spacer()
                        }
                        .background(StudioTheme.surfaceHover.opacity(0.35), in: RoundedRectangle(cornerRadius: 8))
                    } else {
                        ScrollView(.vertical, showsIndicators: true) {
                            LazyVGrid(
                                columns: Array(repeating: GridItem(.fixed(48), spacing: 6), count: 8),
                                spacing: 6
                            ) {
                                ForEach(stickerLib.customStickers) { item in
                                    let kind = StickerKind.customImage(item.filename)
                                    let selected = (state.selectedSticker == kind)
                                    Button {
                                        state.selectedSticker = kind
                                        onAction(.selectSticker(kind))
                                    } label: {
                                        Image(nsImage: item.image)
                                            .resizable()
                                            .aspectRatio(contentMode: .fit)
                                            .frame(width: 40, height: 40)
                                            .padding(4)
                                            .background(
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .fill(selected ? StudioTheme.accentSoft : StudioTheme.surfaceHover.opacity(0.45))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                            .strokeBorder(selected ? StudioTheme.accent : .clear, lineWidth: 1.5)
                                                    )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                        .frame(maxHeight: 116)
                    }
                }
            }

            // 底栏操作微提示 + 选中时一键删除按钮
            HStack(spacing: 8) {
                Text(L10n.tr("Click to stamp · Drag to size · Drag corners or scroll to resize"))
                    .font(.system(size: 10.5))
                    .foregroundStyle(StudioTheme.inkMuted)
                Spacer(minLength: 4)
                if state.hasSelectedAnnotation {
                    Button {
                        onAction(.deleteSelected)
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "trash")
                                .font(.system(size: 10, weight: .semibold))
                            Text(L10n.tr("Delete ⌫"))
                                .font(.system(size: 10.5, weight: .semibold))
                        }
                        .foregroundStyle(StudioTheme.danger)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(width: 456)
        .background(AdaptiveFrostSurface(cornerRadius: 12, shadowRadius: 14, shadowY: 5))
    }

    private var colorDotRow: some View {
        HStack(spacing: 6) {
            ForEach(Array(state.palette.enumerated()), id: \.offset) { idx, item in
                let selected = (idx == state.selectedColorIndex)
                Button {
                    state.selectedColorIndex = idx
                    onAction(.selectColor(item.nsColor))
                } label: {
                    ZStack {
                        if selected {
                            Circle()
                                .strokeBorder(StudioTheme.accent, lineWidth: 1.6)
                                .frame(width: 17, height: 17)
                        }
                        Circle()
                            .fill(item.color)
                            .frame(width: 11.5, height: 11.5)
                            .overlay(Circle().strokeBorder(StudioTheme.borderStrong, lineWidth: 0.6))
                    }
                    .frame(width: 17, height: 17)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var annotationStyleDrawer: some View {
        HStack(spacing: 10) {
            Text(state.activeToolSummary)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(StudioTheme.inkSecondary)
                .padding(.leading, 2)

            if state.activeTool == .select && state.hasSelectedAnnotation {
                Rectangle().fill(StudioTheme.divider).frame(width: 1, height: 14)
                Button {
                    onAction(.deleteSelected)
                } label: {
                    Label(L10n.tr("Delete Selected"), systemImage: "trash")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(StudioTheme.danger)
                }
                .buttonStyle(.plain)
            }

            if state.activeTool == .arrow {
                Rectangle().fill(StudioTheme.divider).frame(width: 1, height: 14)
                HStack(spacing: 3) {
                    ForEach(ArrowStyle.allCases) { style in
                        let active = (state.arrowStyle == style)
                        Button {
                            state.arrowStyle = style
                            onAction(.selectArrowStyle(style))
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: style.symbol)
                                    .font(.system(size: 10, weight: .semibold))
                                Text(style.title)
                                    .font(.system(size: 10.5, weight: active ? .semibold : .medium))
                            }
                            .foregroundStyle(active ? .white : StudioTheme.inkPrimary)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3.5)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(active ? StudioTheme.accent : StudioTheme.surfaceHover.opacity(0.65))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if state.activeTool == .rectangle || state.activeTool == .ellipse {
                Rectangle().fill(StudioTheme.divider).frame(width: 1, height: 14)
                HStack(spacing: 3) {
                    ForEach([(false, L10n.tr("Line")), (true, L10n.tr("Dashed"))], id: \.0) { dashed, title in
                        let active = (state.shapeDashed == dashed)
                        Button {
                            state.shapeDashed = dashed
                            onAction(.selectShapeDashed(dashed))
                        } label: {
                            Text(title)
                                .font(.system(size: 10.5, weight: active ? .semibold : .medium))
                                .foregroundStyle(active ? .white : StudioTheme.inkPrimary)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3.5)
                                .background(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(active ? StudioTheme.accent : StudioTheme.surfaceHover.opacity(0.65))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if ![.mosaic, .blur, .select].contains(state.activeTool) {
                Rectangle().fill(StudioTheme.divider).frame(width: 1, height: 14)
                colorDotRow
            }

            if [.rectangle, .ellipse, .arrow, .brush, .highlighter].contains(state.activeTool) {
                Rectangle().fill(StudioTheme.divider).frame(width: 1, height: 14)

                HStack(spacing: 6) {
                    let dotSizes: [CGFloat] = [4.5, 7, 9.5]
                    ForEach(0..<3, id: \.self) { idx in
                        let selected = (idx == state.selectedStrokeIndex)
                        Button {
                            state.selectedStrokeIndex = idx
                            onAction(.selectStrokeWidth(state.strokeWidths[idx]))
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(selected ? StudioTheme.accentSoft : Color.clear)
                                    .frame(width: 20, height: 20)
                                Circle()
                                    .fill(selected ? StudioTheme.accent : StudioTheme.inkSecondary)
                                    .frame(width: dotSizes[idx], height: dotSizes[idx])
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(AdaptiveFrostSurface(cornerRadius: 10, shadowRadius: 10, shadowY: 4))
    }

    private func barcodePill(_ code: DetectedBarcode) -> some View {
        Button {
            onAction(.openBarcode(code))
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 13.5, weight: .semibold))
                Text(code.url != nil ? L10n.tr("Open QR Link") : L10n.tr("Copy QR Code"))
                    .font(.system(size: 12, weight: .semibold))
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .bold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x2F7EF7), Color(hex: 0x1A64E2)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(.white.opacity(0.28), lineWidth: 1)
                    )
                    .shadow(color: StudioTheme.accent.opacity(0.32), radius: 8, y: 3)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 3. 自适应按钮原语

    private var selectionShapeToggleBtn: some View {
        let isEllipse = (state.selectionShape == .ellipse)
        let hovered = (state.hoveredID == "selShape")
        let hint = isEllipse ? L10n.tr("Mode: Circle/Ellipse Crop (Click or press X for Rectangle)") : L10n.tr("Toggle Circle/Ellipse Crop (Transparent PNG)  X")

        return Button {
            onAction(.toggleSelectionShape)
        } label: {
            Image(systemName: isEllipse ? "circle.inset.filled" : "circle.dashed")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(isEllipse ? .white : (hovered ? StudioTheme.inkPrimary : StudioTheme.inkSecondary))
                .frame(width: 28, height: 31)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(isEllipse ? StudioTheme.accent : (hovered ? StudioTheme.surfaceHover : .clear))
                )
        }
        .buttonStyle(.plain)
        .onHover { isOver in
            state.hoveredID = isOver ? "selShape" : (state.hoveredID == "selShape" ? nil : state.hoveredID)
            state.hoveredHint = isOver ? hint : (state.hoveredHint == hint ? nil : state.hoveredHint)
        }
    }

    private var opticalDivider: some View {
        Rectangle()
            .fill(StudioTheme.divider)
            .frame(width: 1, height: 22)
            .padding(.horizontal, 3)
    }

    private func toolIconBtn(id: String, tool: AnnotationTool, symbol: String, hint: String) -> some View {
        let active = (state.activeTool == tool)
        let hovered = (state.hoveredID == id)

        return Button {
            onAction(.selectTool(tool))
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: active ? .semibold : .medium))
                .foregroundStyle(active ? .white : (hovered ? StudioTheme.inkPrimary : StudioTheme.inkSecondary))
                .frame(width: 28, height: 31)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(active ? StudioTheme.accent : (hovered ? StudioTheme.surfaceHover : .clear))
                )
        }
        .buttonStyle(.plain)
        .onHover { isOver in
            state.hoveredID = isOver ? id : (state.hoveredID == id ? nil : state.hoveredID)
            state.hoveredHint = isOver ? hint : (state.hoveredHint == hint ? nil : state.hoveredHint)
        }
    }

    private func featureChip(
        id: String,
        symbol: String,
        title: String,
        hint: String,
        iconTint: Color,
        action: @escaping () -> Void
    ) -> some View {
        let hovered = (state.hoveredID == id)

        return Button(action: action) {
            HStack(spacing: 3.5) {
                Image(systemName: symbol)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(iconTint)
                Text(title)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(StudioTheme.inkPrimary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .padding(.horizontal, 6.5)
            .frame(height: 31)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(hovered ? StudioTheme.surfaceElevated : StudioTheme.surfaceHover.opacity(0.60))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(hovered ? StudioTheme.borderStrong : StudioTheme.borderSubtle, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .onHover { isOver in
            state.hoveredID = isOver ? id : (state.hoveredID == id ? nil : state.hoveredID)
            state.hoveredHint = isOver ? hint : (state.hoveredHint == hint ? nil : state.hoveredHint)
        }
    }

    private func actionIconBtn(
        id: String,
        symbol: String,
        hint: String,
        enabled: Bool,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        let hovered = (state.hoveredID == id && enabled)

        return Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(enabled ? (hovered ? StudioTheme.inkPrimary : tint) : StudioTheme.inkMuted.opacity(0.42))
                .frame(width: 28, height: 31)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(hovered ? StudioTheme.surfaceHover : .clear)
                )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .onHover { isOver in
            guard enabled else { return }
            state.hoveredID = isOver ? id : (state.hoveredID == id ? nil : state.hoveredID)
            state.hoveredHint = isOver ? hint : (state.hoveredHint == hint ? nil : state.hoveredHint)
        }
    }

    private var primaryCopyButton: some View {
        let hovered = (state.hoveredID == "copy")
        return Button {
            onAction(.copy)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                Text(L10n.tr("Copy"))
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 11)
            .frame(height: 31)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: hovered
                                ? [Color(hex: 0x3A87FF), Color(hex: 0x206BE8)]
                                : [Color(hex: 0x2D7CF6), Color(hex: 0x1A62DC)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(.white.opacity(0.28), lineWidth: 1)
                    )
                    .shadow(color: StudioTheme.accent.opacity(hovered ? 0.36 : 0.22), radius: 6, y: 2)
            )
        }
        .buttonStyle(.plain)
        .onHover { isOver in
            state.hoveredID = isOver ? "copy" : (state.hoveredID == "copy" ? nil : state.hoveredID)
            state.hoveredHint = isOver ? L10n.tr("Copy to Clipboard  ↩") : (state.hoveredHint == L10n.tr("Copy to Clipboard  ↩") ? nil : state.hoveredHint)
        }
    }
}
