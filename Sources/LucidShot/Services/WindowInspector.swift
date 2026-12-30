import Foundation
import AppKit
import CoreGraphics
import ApplicationServices
import LucidShotCore

enum SnapMode: Int, CaseIterable {
    case smartHybrid = 0
    case visualEdges = 1
    case windowOnly = 2
    case freeform = 3

    var label: String {
        switch self {
        case .smartHybrid: return L10n.tr("Smart Element + Vision Snap")
        case .visualEdges: return L10n.tr("Visual Edge Snap")
        case .windowOnly:  return L10n.tr("Window Snap")
        case .freeform:    return L10n.tr("Freeform")
        }
    }

    func next() -> SnapMode {
        let all = SnapMode.allCases
        return all[(rawValue + 1) % all.count]
    }
}

struct SnappableRegion: Sendable, Equatable {
    let rect: CGRect         // Quartz 坐标或已转换的 Flipped 视图坐标
    let label: String
    let kind: RegionKind
    let ownerPID: pid_t
    let zIndex: Int

    enum RegionKind: Sendable, Equatable {
        case axElement
        case visualBox
        case window
        case fullScreen
    }

    var area: CGFloat {
        rect.width * rect.height
    }

    var badgeIcon: String {
        switch kind {
        case .axElement:  return "❖"
        case .visualBox:  return "◈"
        case .window:     return "▢"
        case .fullScreen: return "▣"
        }
    }
}

struct SnapEdgeResult {
    let rect: CGRect
    let verticalGuides: [CGFloat]
    let horizontalGuides: [CGFloat]
}

// MARK: - 视觉边缘矩形检测器（对视频、PDF、画布、图片中的卡片/图表无障碍也能智能吸附！）

final class VisualBoxDetector {
    private let width: Int
    private let height: Int
    private let viewBounds: CGRect
    private let scaleX: CGFloat
    private let scaleY: CGFloat
    private let lum: [UInt8]
    private let gradH: [UInt8] // 水平边缘强度（上下颜色跳变，即横线）
    private let gradV: [UInt8] // 垂直边缘强度（左右颜色跳变，即竖线）

    init?(cgImage: CGImage, viewBounds: CGRect) {
        guard viewBounds.width > 40, viewBounds.height > 40 else { return nil }
        // 降采样到 0.5x 逻辑尺寸（约 720×450），初始化 < 4ms，单次查询 < 1ms
        let targetW = max(120, min(900, Int(viewBounds.width * 0.5)))
        let targetH = max(80, min(600, Int(viewBounds.height * 0.5)))
        self.width = targetW
        self.height = targetH
        self.viewBounds = viewBounds
        self.scaleX = CGFloat(targetW) / viewBounds.width
        self.scaleY = CGFloat(targetH) / viewBounds.height

        var gray = [UInt8](repeating: 0, count: targetW * targetH)
        let cs = CGColorSpaceCreateDeviceGray()
        guard let ctx = CGContext(
            data: &gray,
            width: targetW,
            height: targetH,
            bitsPerComponent: 8,
            bytesPerRow: targetW,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else {
            return nil
        }
        ctx.interpolationQuality = .low
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: targetW, height: targetH))

        var gh = [UInt8](repeating: 0, count: targetW * targetH)
        var gv = [UInt8](repeating: 0, count: targetW * targetH)

        // 预计算横纵梯度图
        for y in 1..<(targetH - 1) {
            let row = y * targetW
            let up = (y - 1) * targetW
            let dn = (y + 1) * targetW
            for x in 1..<(targetW - 1) {
                let dv = abs(Int(gray[row + x + 1]) - Int(gray[row + x - 1]))
                let dh = abs(Int(gray[dn + x]) - Int(gray[up + x]))
                gv[row + x] = UInt8(min(255, dv))
                gh[row + x] = UInt8(min(255, dh))
            }
        }

        self.lum = gray
        self.gradH = gh
        self.gradV = gv
    }

    /// 给定鼠标视图坐标与限制容器（如当前窗口），用多射线+连续直边验证找出视觉边框矩形
    func detectBox(at localPoint: CGPoint, within container: CGRect) -> CGRect? {
        let clampedContainer = container.intersection(viewBounds)
        guard !clampedContainer.isNull, clampedContainer.width >= 48, clampedContainer.height >= 48 else { return nil }

        let cx = Int(localPoint.x * scaleX)
        let cy = Int(localPoint.y * scaleY)
        let minX = max(2, Int(clampedContainer.minX * scaleX) + 1)
        let maxX = min(width - 3, Int(clampedContainer.maxX * scaleX) - 1)
        let minY = max(2, Int(clampedContainer.minY * scaleY) + 1)
        let maxY = min(height - 3, Int(clampedContainer.maxY * scaleY) - 1)

        guard cx > minX + 6, cx < maxX - 6, cy > minY + 6, cy < maxY - 6 else { return nil }

        // 先尝试找包含指针的清晰直线边界（卡片、图片框、弹窗、图表框、分栏线）
        let leftX = findStrongVerticalLine(from: cx, step: -1, limit: minX, anchorY: cy, minY: minY, maxY: maxY)
        let rightX = findStrongVerticalLine(from: cx, step: 1, limit: maxX, anchorY: cy, minY: minY, maxY: maxY)
        let topY = findStrongHorizontalLine(from: cy, step: -1, limit: minY, anchorX: cx, minX: minX, maxX: maxX)
        let bottomY = findStrongHorizontalLine(from: cy, step: 1, limit: maxY, anchorX: cx, minX: minX, maxX: maxX)

        guard let lx = leftX, let rx = rightX, let ty = topY, let by = bottomY else {
            return nil
        }

        let boxW = CGFloat(rx - lx) / scaleX
        let boxH = CGFloat(by - ty) / scaleY

        // 过滤过小噪点与几乎等同外框的冗余结果
        guard boxW >= 36, boxH >= 28 else { return nil }
        if boxW > clampedContainer.width * 0.94 && boxH > clampedContainer.height * 0.94 {
            return nil
        }

        // 精修四边使对齐外缘，并返回视图坐标矩形
        let rect = CGRect(
            x: CGFloat(lx) / scaleX,
            y: CGFloat(ty) / scaleY,
            width: boxW,
            height: boxH
        ).integral.intersection(clampedContainer)

        return rect.contains(localPoint) ? rect : nil
    }

    private func findStrongVerticalLine(from startX: Int, step: Int, limit: Int, anchorY: Int, minY: Int, maxY: Int) -> Int? {
        let probeHalf = min(36, max(12, (maxY - minY) / 10))
        let y0 = max(minY, anchorY - probeHalf)
        let y1 = min(maxY, anchorY + probeHalf)
        let span = max(1, y1 - y0 + 1)

        var x = startX + step * 5
        while (step < 0 ? x >= limit : x <= limit) {
            var edgeHits = 0
            var totalGrad = 0
            for y in y0...y1 {
                let g = Int(gradV[y * width + x])
                totalGrad += g
                if g >= 16 { edgeHits += 1 }
            }
            let ratio = Double(edgeHits) / Double(span)
            let avg = Double(totalGrad) / Double(span)
            // 连续直线边界特征：大多数采样点都有清晰垂直跳变
            if ratio >= 0.62 && avg >= 15.0 {
                return x
            }
            x += step
        }
        return nil
    }

    private func findStrongHorizontalLine(from startY: Int, step: Int, limit: Int, anchorX: Int, minX: Int, maxX: Int) -> Int? {
        let probeHalf = min(44, max(14, (maxX - minX) / 10))
        let x0 = max(minX, anchorX - probeHalf)
        let x1 = min(maxX, anchorX + probeHalf)
        let span = max(1, x1 - x0 + 1)

        var y = startY + step * 5
        while (step < 0 ? y >= limit : y <= limit) {
            var edgeHits = 0
            var totalGrad = 0
            let row = y * width
            for x in x0...x1 {
                let g = Int(gradH[row + x])
                totalGrad += g
                if g >= 16 { edgeHits += 1 }
            }
            let ratio = Double(edgeHits) / Double(span)
            let avg = Double(totalGrad) / Double(span)
            if ratio >= 0.62 && avg >= 15.0 {
                return y
            }
            y += step
        }
        return nil
    }
}

// MARK: - 三层混合智能吸附引擎（实时 AX 层级链路 + 视觉边框检测 + 窗口 Z 序）

final class WindowInspector {
    /// 快照全部可见窗口（按从前到后的精确 Z 序），并唤醒前景 Chromium/Electron 应用的深度无障碍树
    static func snapshotWindows(excludingPID: pid_t = ProcessInfo.processInfo.processIdentifier) -> [SnappableRegion] {
        var windows: [SnappableRegion] = []
        var awakenedPIDs = Set<pid_t>()

        guard let infoList = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] else {
            return []
        }

        let trusted = AXIsProcessTrusted()
        var z = 0

        for info in infoList {
            guard let boundsDict = info[kCGWindowBounds as String] as? [String: Any],
                  let rect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) else {
                continue
            }
            let pid = (info[kCGWindowOwnerPID as String] as? pid_t) ?? 0
            if pid == excludingPID { continue }

            let layer = (info[kCGWindowLayer as String] as? Int) ?? 0
            if layer < 0 || layer > 25 { continue }
            if rect.width < 28 || rect.height < 28 { continue }
            let alpha = (info[kCGWindowAlpha as String] as? Double) ?? 1.0
            if alpha <= 0.05 { continue }

            let ownerName = (info[kCGWindowOwnerName as String] as? String) ?? ""
            if ownerName == "Window Server" || (ownerName == "Dock" && rect.height > 360) {
                continue
            }

            let windowName = (info[kCGWindowName as String] as? String) ?? ""
            let label = windowName.isEmpty ? ownerName : "\(ownerName) · \(windowName)"
            windows.append(SnappableRegion(
                rect: rect,
                label: label,
                kind: .window,
                ownerPID: pid,
                zIndex: z
            ))
            z += 1

            // 异步唤醒前 3 个前景应用（Chrome / Arc / 飞书 / VS Code 等）增强 AX 树，且加 120ms 硬超时防卡死
            if trusted && layer == 0 && awakenedPIDs.count < 3 && awakenedPIDs.insert(pid).inserted {
                let targetPID = pid
                DispatchQueue.global(qos: .userInitiated).async {
                    let appEl = AXUIElementCreateApplication(targetPID)
                    AXUIElementSetMessagingTimeout(appEl, 0.12)
                    AXUIElementSetAttributeValue(appEl, "AXEnhancedUserInterface" as CFString, kCFBooleanTrue)
                }
            }
        }

        return windows
    }

    /// 实时查询鼠标下方完整的嵌套候选链（从小到大：精确 UI 元素 → 父容器卡片 → 视觉边框 → 窗口 → 全屏）
    /// 直接针对目标窗口所属的 PID 调用 AXUIElementCopyElementAtPosition，彻底穿透我们的全屏截图遮罩层！
    static func liveHierarchyChain(
        atLocalPoint localPoint: CGPoint,
        screenQuartzOrigin: CGPoint,
        screenBounds: CGRect,
        localWindows: [SnappableRegion],
        visualDetector: VisualBoxDetector?,
        mode: SnapMode
    ) -> [SnappableRegion] {
        switch mode {
        case .freeform:
            return []

        case .windowOnly:
            var chain: [SnappableRegion] = []
            if let topWin = topWindow(at: localPoint, in: localWindows) {
                chain.append(clipped(topWin, to: screenBounds))
            }
            appendIfDistinct(
                SnappableRegion(rect: screenBounds, label: L10n.tr("Full Screen"), kind: .fullScreen, ownerPID: 0, zIndex: 999),
                into: &chain
            )
            return chain

        case .visualEdges:
            var chain: [SnappableRegion] = []
            let topWin = topWindow(at: localPoint, in: localWindows).map { clipped($0, to: screenBounds) }
            let searchBounds = topWin?.rect ?? screenBounds
            if let detector = visualDetector,
               let visualRect = detector.detectBox(at: localPoint, within: searchBounds) {
                appendIfDistinct(
                    SnappableRegion(rect: visualRect, label: L10n.tr("Visual Region"), kind: .visualBox, ownerPID: topWin?.ownerPID ?? 0, zIndex: -1),
                    into: &chain
                )
            }
            if let win = topWin {
                appendIfDistinct(win, into: &chain)
            }
            appendIfDistinct(
                SnappableRegion(rect: screenBounds, label: L10n.tr("Full Screen"), kind: .fullScreen, ownerPID: 0, zIndex: 999),
                into: &chain
            )
            return chain

        case .smartHybrid:
            var candidates: [SnappableRegion] = []
            let topWin = topWindow(at: localPoint, in: localWindows).map { clipped($0, to: screenBounds) }
            let clipBox = topWin?.rect ?? screenBounds

            // 1. 实时无障碍元素命中 + 向上回溯父级容器链（最精准、穿透遮罩层、任意深度！）
            if let win = topWin, win.ownerPID > 0, AXIsProcessTrusted() {
                let qx = Float(screenQuartzOrigin.x + localPoint.x)
                let qy = Float(screenQuartzOrigin.y + localPoint.y)
                let axChain = liveAXChain(
                    pid: win.ownerPID,
                    quartzX: qx,
                    quartzY: qy,
                    screenQuartzOrigin: screenQuartzOrigin,
                    clipBox: clipBox,
                    zIndex: win.zIndex
                )
                for item in axChain {
                    appendIfDistinct(item, into: &candidates)
                }
            }

            // 2. 视觉边框补全（当 AX 仅返回整块大画布/网页区/图片预览，或目标 App 不支持 AX 时精准切出内部卡片与图表！）
            if let detector = visualDetector {
                let searchContainer = candidates.first(where: { $0.area > clipBox.width * clipBox.height * 0.25 })?.rect ?? clipBox
                if let visualRect = detector.detectBox(at: localPoint, within: searchContainer) {
                    let vRegion = SnappableRegion(
                        rect: visualRect,
                        label: L10n.tr("Smart Visual Region"),
                        kind: .visualBox,
                        ownerPID: topWin?.ownerPID ?? 0,
                        zIndex: (topWin?.zIndex ?? 0)
                    )
                    appendIfDistinct(vRegion, into: &candidates)
                }
            }

            // 3. 加入窗口本身与全屏
            if let win = topWin {
                appendIfDistinct(win, into: &candidates)
            }
            appendIfDistinct(
                SnappableRegion(rect: screenBounds, label: L10n.tr("Full Screen"), kind: .fullScreen, ownerPID: 0, zIndex: 999),
                into: &candidates
            )

            // 按面积从小到大排列，方便用户滚轮无缝逐层放大/缩小选区！
            return candidates.sorted { $0.area < $1.area }
        }
    }

    private static func topWindow(at localPoint: CGPoint, in localWindows: [SnappableRegion]) -> SnappableRegion? {
        localWindows
            .filter { $0.rect.contains(localPoint) }
            .min(by: { $0.zIndex < $1.zIndex })
    }

    /// 直接对目标 PID 调用 AXUIElementCopyElementAtPosition，并沿 kAXParentAttribute 向上收集有意义的容器层级
    private static func liveAXChain(
        pid: pid_t,
        quartzX: Float,
        quartzY: Float,
        screenQuartzOrigin: CGPoint,
        clipBox: CGRect,
        zIndex: Int
    ) -> [SnappableRegion] {
        let appEl = AXUIElementCreateApplication(pid)
        // 120ms 严格 IPC 超时，即使第三方 App 卡死也绝不拖慢 LucidShot 吸附流畅度
        AXUIElementSetMessagingTimeout(appEl, 0.12)
        var hit: AXUIElement?
        let status = AXUIElementCopyElementAtPosition(appEl, quartzX, quartzY, &hit)
        guard status == .success, var current = hit else {
            return []
        }

        var results: [SnappableRegion] = []
        var steps = 0
        let maxParentSteps = 14

        while steps < maxParentSteps {
            steps += 1
            AXUIElementSetMessagingTimeout(current, 0.08)

            let role = axString(current, attribute: kAXRoleAttribute) ?? ""
            if role == "AXApplication" { break }

            if let qFrame = axFrame(of: current) {
                let localRect = qFrame
                    .offsetBy(dx: -screenQuartzOrigin.x, dy: -screenQuartzOrigin.y)
                    .intersection(clipBox)

                if !localRect.isNull &&
                   localRect.width >= 22 && localRect.height >= 16 &&
                   isMeaningfulAXRole(role, rect: localRect) {
                    let friendly = friendlyRoleName(role: role, element: current)
                    let region = SnappableRegion(
                        rect: localRect.integral,
                        label: friendly,
                        kind: .axElement,
                        ownerPID: pid,
                        zIndex: zIndex
                    )
                    appendIfDistinct(region, into: &results)
                }
            }

            if role == "AXWindow" { break }

            var parentObj: CFTypeRef?
            guard AXUIElementCopyAttributeValue(current, kAXParentAttribute as CFString, &parentObj) == .success,
                  let parentRef = parentObj,
                  CFGetTypeID(parentRef) == AXUIElementGetTypeID() else {
                break
            }
            current = (parentRef as! AXUIElement)
        }

        return results
    }

    private static func isMeaningfulAXRole(_ role: String, rect: CGRect) -> Bool {
        // 过滤无意义碎字符与极细装饰线，优先保留结构化元素
        let ignored: Set<String> = ["AXSplitter", "AXGrowArea", "AXValueIndicator", "AXUnknown"]
        if ignored.contains(role) { return false }
        if role == "AXStaticText" && (rect.width < 42 || rect.height < 18) { return false }
        return true
    }

    private static func friendlyRoleName(role: String, element: AXUIElement) -> String {
        let roleMap: [String: String] = [
            "AXImage": L10n.tr("Image"),
            "AXButton": L10n.tr("Button"),
            "AXTextField": L10n.tr("Text Field"),
            "AXTextArea": L10n.tr("Text Area"),
            "AXWebArea": L10n.tr("Web Content"),
            "AXScrollArea": L10n.tr("Scroll Area"),
            "AXToolbar": L10n.tr("Toolbar"),
            "AXTable": L10n.tr("Table"),
            "AXOutline": L10n.tr("Sidebar List"),
            "AXRow": L10n.tr("List Row"),
            "AXCell": L10n.tr("Cell"),
            "AXGroup": L10n.tr("Card Container"),
            "AXSplitGroup": L10n.tr("Split View"),
            "AXTabGroup": L10n.tr("Tab Bar"),
            "AXSheet": L10n.tr("Popover Panel"),
            "AXPopover": L10n.tr("Overlay Card"),
            "AXLink": L10n.tr("Link"),
            "AXHeading": L10n.tr("Heading"),
            "AXStaticText": L10n.tr("Text Block"),
            "AXWindow": L10n.tr("Window")
        ]
        let cnRole = roleMap[role] ?? role.replacingOccurrences(of: "AX", with: "")
        let title = (axString(element, attribute: kAXTitleAttribute) ?? axString(element, attribute: kAXDescriptionAttribute) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !title.isEmpty && title.count <= 20 {
            return "\(cnRole) · \(title)"
        }
        return cnRole
    }

    private static func appendIfDistinct(_ candidate: SnappableRegion, into list: inout [SnappableRegion]) {
        guard candidate.rect.width >= 16, candidate.rect.height >= 14 else { return }
        for existing in list {
            let sameOrigin = abs(existing.rect.minX - candidate.rect.minX) <= 5 &&
                             abs(existing.rect.minY - candidate.rect.minY) <= 5
            let sameSize = abs(existing.rect.width - candidate.rect.width) <= 8 &&
                           abs(existing.rect.height - candidate.rect.height) <= 8
            if sameOrigin && sameSize {
                return
            }
        }
        list.append(candidate)
    }

    private static func clipped(_ region: SnappableRegion, to bounds: CGRect) -> SnappableRegion {
        let inter = region.rect.intersection(bounds)
        if inter.isNull || inter.width < 12 || inter.height < 12 {
            return SnappableRegion(rect: bounds, label: L10n.tr("Full Screen"), kind: .fullScreen, ownerPID: 0, zIndex: 999)
        }
        return SnappableRegion(rect: inter.integral, label: region.label, kind: region.kind, ownerPID: region.ownerPID, zIndex: region.zIndex)
    }

    private static func axFrame(of element: AXUIElement) -> CGRect? {
        var posVal: CFTypeRef?
        var sizeVal: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &posVal) == .success,
              AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &sizeVal) == .success,
              let posRef = posVal,
              let sizeRef = sizeVal,
              CFGetTypeID(posRef) == AXValueGetTypeID(),
              CFGetTypeID(sizeRef) == AXValueGetTypeID() else {
            return nil
        }
        var point = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(posRef as! AXValue, .cgPoint, &point),
              AXValueGetValue(sizeRef as! AXValue, .cgSize, &size) else {
            return nil
        }
        return CGRect(origin: point, size: size)
    }

    private static func axString(_ element: AXUIElement, attribute: String) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else {
            return nil
        }
        return value as? String
    }

    /// 拖动/调整选区时，边缘磁吸对齐附近窗口边线、已探测元素边线与屏幕中线
    static func magneticSnap(
        rect: CGRect,
        localRegions: [SnappableRegion],
        extraGuides: [SnappableRegion] = [],
        bounds: CGRect,
        threshold: CGFloat = 7
    ) -> SnapEdgeResult {
        var xCandidates: [CGFloat] = [0, bounds.midX, bounds.maxX]
        var yCandidates: [CGFloat] = [0, bounds.midY, bounds.maxY]

        for region in (localRegions + extraGuides) {
            let r = region.rect.intersection(bounds)
            guard !r.isNull else { continue }
            xCandidates.append(r.minX)
            xCandidates.append(r.maxX)
            yCandidates.append(r.minY)
            yCandidates.append(r.maxY)
        }

        var minX = rect.minX
        var maxX = rect.maxX
        var minY = rect.minY
        var maxY = rect.maxY
        var vGuides: [CGFloat] = []
        var hGuides: [CGFloat] = []

        if let snap = closest(to: minX, in: xCandidates, threshold: threshold) {
            minX = snap
            vGuides.append(snap)
        }
        if let snap = closest(to: maxX, in: xCandidates, threshold: threshold), snap > minX + 10 {
            maxX = snap
            vGuides.append(snap)
        }
        if let snap = closest(to: minY, in: yCandidates, threshold: threshold) {
            minY = snap
            hGuides.append(snap)
        }
        if let snap = closest(to: maxY, in: yCandidates, threshold: threshold), snap > minY + 10 {
            maxY = snap
            hGuides.append(snap)
        }

        let snapped = CGRect(x: minX, y: minY, width: max(1, maxX - minX), height: max(1, maxY - minY))
        return SnapEdgeResult(rect: snapped, verticalGuides: vGuides, horizontalGuides: hGuides)
    }

    private static func closest(to value: CGFloat, in candidates: [CGFloat], threshold: CGFloat) -> CGFloat? {
        var best: CGFloat?
        var bestDist = threshold
        for c in candidates {
            let d = abs(c - value)
            if d < bestDist {
                bestDist = d
                best = c
            }
        }
        return best
    }
}
