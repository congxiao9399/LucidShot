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
    public static let allShortcuts: [CaptureShortcutDescriptor] = [
        // 选区形变与未选区快捷键
        CaptureShortcutDescriptor(action: .toggleSelectionShape, key: "x", title: "切换矩形/圆形选区", scope: .alwaysInOverlay),
        CaptureShortcutDescriptor(action: .reuseLastSelection, key: "q", title: "复用上次选区", scope: .beforeSelection),
        CaptureShortcutDescriptor(action: .pickColor, key: "c", title: "取色复制 HEX", scope: .beforeSelection),

        // 功能单键（选区后）
        CaptureShortcutDescriptor(action: .pin, key: "p", title: "置顶贴图", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .beautify, key: "u", title: "美化出图", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .scrollCapture, key: "w", title: "滚动长图", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .recordGif, key: "i", title: "录制 GIF", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .recordVideo, key: "y", title: "自动缩放录屏", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .ocr, key: "o", title: "OCR 提字", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .extractTable, key: "e", title: "提取表格", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .translate, key: "l", title: "识图翻译", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .aiVision, key: "a", title: "AI 识图", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .googleDrive, key: "g", title: "存 Google Drive", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .saveLocal, key: "s", title: "保存到本地", scope: .afterSelection),

        // 标注工具（选区后）
        CaptureShortcutDescriptor(action: .toolSelect, key: "d", title: "点选/移动", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolRectangle, key: "r", title: "矩形框", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolEllipse, key: "c", title: "圆形/椭圆框", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolArrow, key: "v", title: "箭头标注", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolBrush, key: "b", title: "自由画笔", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolHighlighter, key: "h", title: "荧光笔", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolStepNumber, key: "n", title: "序号标号", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolText, key: "t", title: "文字标注", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolSticker, key: "k", title: "表情/贴纸", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolMosaic, key: "m", title: "像素马赛克", scope: .afterSelection),
        CaptureShortcutDescriptor(action: .toolBlur, key: "f", title: "高斯模糊", scope: .afterSelection)
    ]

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
