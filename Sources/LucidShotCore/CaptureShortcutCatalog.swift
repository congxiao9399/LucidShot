import Foundation
import Carbon

public enum CaptureShortcutScope: String, Codable, Sendable {
    case alwaysInOverlay
    case beforeSelection
    case afterSelection
}

public enum CaptureShortcutAction: String, CaseIterable, Codable, Sendable {
    // 选区前/通用
    case toggleSelectionShape   // X
    case reuseLastSelection     // Q（未选区时）
    case pickColor              // C（未选区时）

    // 选区后功能单键
    case pin                    // P
    case beautify               // U
    case scrollCapture          // W
    case recordGif              // I
    case recordVideo            // Y（R3 新增自动缩放录屏）
    case ocr                    // O
    case extractTable           // E
    case translate              // L
    case aiVision               // A
    case redactPII              // Z（v1.2 一键智能隐私脱敏）
    case googleDrive            // G
    case saveLocal              // S

    // 选区后标注工具单键
    case toolSelect             // D
    case toolRectangle          // R
    case toolEllipse            // C（已选区时）
    case toolArrow              // V
    case toolBrush              // B
    case toolHighlighter        // H
    case toolStepNumber         // N
    case toolText               // T
    case toolSticker            // K
    case toolMosaic             // M
    case toolBlur               // F
}

public struct CaptureShortcutDescriptor: Identifiable, Equatable, Sendable {
    public let action: CaptureShortcutAction
    public let key: String
    public let title: String
    public let scope: CaptureShortcutScope

    public var id: String { action.rawValue }

    public init(action: CaptureShortcutAction, key: String, title: String, scope: CaptureShortcutScope) {
        self.action = action
        self.key = key.lowercased()
        self.title = title
        self.scope = scope
    }
}

public struct CaptureShortcutConflict: Equatable, Sendable {
    public let key: String
    public let actions: [CaptureShortcutAction]
}

public enum CaptureShortcutCatalog {
    public static var allShortcuts: [CaptureShortcutDescriptor] {
        [
        // 选区形变与未选区快捷键
        CaptureShortcutDescriptor(action: .toggleSelectionShape, key: "x", title: L10n.tr("Toggle Rect / Circle Selection"), scope: .alwaysInOverlay),
        CaptureShortcutDescriptor(action: .reuseLastSelection, key: "q", title: L10n.tr("Reuse Last Selection"), scope: .beforeSelection),
        CaptureShortcutDescriptor(action: .pickColor, key: "c", title: L10n.tr("Pick & Copy HEX Color"), scope: .beforeSelection),

        // 功能单键（选区后）
        CaptureShortcutDescriptor(action: .pin, key: "p", title: L10n.tr("Pin"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .beautify, key: "u", title: L10n.tr("Beautify"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .scrollCapture, key: "w", title: L10n.tr("Scroll"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .recordGif, key: "i", title: L10n.tr("Record GIF"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .recordVideo, key: "y", title: L10n.tr("Auto-Zoom Recording"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .ocr, key: "o", title: L10n.tr("OCR Text"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .extractTable, key: "e", title: L10n.tr("Extract Table"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .translate, key: "l", title: L10n.tr("Translate Image"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .aiVision, key: "a", title: L10n.tr("AI Vision"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .redactPII, key: "z", title: L10n.tr("Auto-Redact PII"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .googleDrive, key: "g", title: L10n.tr("Save to Drive"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .saveLocal, key: "s", title: L10n.tr("Save Locally"), scope: .afterSelection),

        // 标注工具（选区后）
        CaptureShortcutDescriptor(action: .toolSelect, key: "d", title: L10n.tr("Select / Move"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolRectangle, key: "r", title: L10n.tr("Rectangle"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolEllipse, key: "c", title: L10n.tr("Ellipse"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolArrow, key: "v", title: L10n.tr("Arrow"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolBrush, key: "b", title: L10n.tr("Brush"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolHighlighter, key: "h", title: L10n.tr("Highlighter"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolStepNumber, key: "n", title: L10n.tr("Step Numbers"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolText, key: "t", title: L10n.tr("Text"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolSticker, key: "k", title: L10n.tr("Stickers"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolMosaic, key: "m", title: L10n.tr("Pixel Mosaic"), scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolBlur, key: "f", title: L10n.tr("Gaussian Blur"), scope: .afterSelection)
        ]
    }

    /// 全局录屏默认快捷键：⌥⇧R
    public static let defaultScreenRecordKeyCode: UInt32 = UInt32(kVK_ANSI_R)
    public static let defaultScreenRecordModifiers: UInt32 = UInt32(optionKey | shiftKey)

    public static func key(for action: CaptureShortcutAction) -> String? {
        allShortcuts.first(where: { $0.action == action })?.key
    }

    public static func action(forKey key: String, hasSelection: Bool) -> CaptureShortcutAction? {
        let lower = key.lowercased()
        if let always = allShortcuts.first(where: { $0.scope == .alwaysInOverlay && $0.key == lower }) {
            return always.action
        }
        let targetScope: CaptureShortcutScope = hasSelection ? .afterSelection : .beforeSelection
        return allShortcuts.first(where: { $0.scope == targetScope && $0.key == lower })?.action
    }

    /// 检查同一激活上下文下（未选区 vs 已选区）是否存在单键冲突
    public static func detectConflicts() -> [CaptureShortcutConflict] {
        var conflicts: [CaptureShortcutConflict] = []

        for isSelected in [false, true] {
            let activeScope: CaptureShortcutScope = isSelected ? .afterSelection : .beforeSelection
            let active = allShortcuts.filter { $0.scope == .alwaysInOverlay || $0.scope == activeScope }
            let grouped = Dictionary(grouping: active, by: \.key)
            for (k, items) in grouped where items.count > 1 {
                conflicts.append(CaptureShortcutConflict(key: k, actions: items.map(\.action)))
            }
        }
        return conflicts
    }
}
