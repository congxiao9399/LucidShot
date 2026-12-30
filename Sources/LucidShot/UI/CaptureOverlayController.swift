import Foundation
import AppKit
import CoreGraphics
import SwiftUI
import Combine
import LucidShotCore

enum CaptureIntent {
    case standard
    case ocr
    case translate
    case aiVision
    case googleDrive
}

enum CaptureAction {
    case copy(NSImage)
    case pin(NSImage, CGRect)
    case beautify(NSImage)
    case redact(NSImage)
    case scrollCapture(CapturedDisplay, CGRect, CGImage)
    case recordGif(CapturedDisplay, CGRect)
    case recordVideo(CapturedDisplay, CGRect)
    case ocr(NSImage)
    case table(NSImage)
    case translate(NSImage)
    case aiVision(NSImage)
    case googleDrive(NSImage)
    case saveLocal(NSImage)
    case barcodeDetected(DetectedBarcode)
    case colorPicked(String)
    case cancel
}

@MainActor
final class CaptureOverlayController {
    private var windows: [CaptureOverlayWindow] = []
    private var isActive = false
    private var completion: ((CaptureAction) -> Void)?

    func beginCapture(intent: CaptureIntent = .standard, completion: @escaping (CaptureAction) -> Void) {
        guard !isActive else { return }
        isActive = true
        self.completion = completion

        Task { @MainActor in
            // 窗口快照（后台线程）与 ScreenCaptureKit 截屏完全并行，大幅压低 ⌥A 唤起延迟
            async let windowsTask: [SnappableRegion] = Task.detached(priority: .userInitiated) {
                WindowInspector.snapshotWindows()
            }.value

            do {
                let displays = try await ScreenCaptureService.captureAllDisplays()
                let allWindows = await windowsTask
                self.presentOverlays(displays: displays, allWindows: allWindows, intent: intent)
            } catch {
                self.isActive = false
                let cb = self.completion
                self.completion = nil
                cb?(.cancel)
                HUDToast.show(
                    title: L10n.tr("Unable to Start Capture"),
                    subtitle: error.localizedDescription,
                    icon: "exclamationmark.triangle.fill",
                    accentColor: .systemOrange,
                    actionTitle: L10n.tr("Open System Settings"),
                    onAction: {
                        PermissionManager.shared.openScreenRecordingSettings()
                    }
                )
            }
        }
    }

    func dismissAll() {
        let oldWindows = windows
        windows.removeAll()
        isActive = false
        for win in oldWindows {
            win.overlayView.stopTimersAndQueries()
            win.ignoresMouseEvents = true
            win.orderOut(nil)
        }
        AnnotationRenderer.clearCaches(releaseContext: true)
        DispatchQueue.main.async {
            for win in oldWindows {
                win.contentView = nil
                win.close()
            }
            MemoryManager.scheduleIdleReclaim(delay: 1.2)
        }
    }

    private func presentOverlays(displays: [CapturedDisplay], allWindows: [SnappableRegion], intent: CaptureIntent) {
        NSApp.activate(ignoringOtherApps: true)
        let mouseAppKit = NSEvent.mouseLocation

        var keyCandidate: CaptureOverlayWindow?

        for display in displays {
            let screenOriginQ = display.quartzFrame.origin
            let localRegions: [SnappableRegion] = allWindows.compactMap { region in
                let shifted = region.rect.offsetBy(dx: -screenOriginQ.x, dy: -screenOriginQ.y)
                let screenLocalBounds = CGRect(origin: .zero, size: display.screen.frame.size)
                guard shifted.intersects(screenLocalBounds) else { return nil }
                return SnappableRegion(
                    rect: shifted,
                    label: region.label,
                    kind: region.kind,
                    ownerPID: region.ownerPID,
                    zIndex: region.zIndex
                )
            }

            let win = CaptureOverlayWindow(
                display: display,
                localRegions: localRegions,
                intent: intent,
                onFinish: { [weak self] action in
                    guard let self = self, self.isActive else { return }
                    self.dismissAll()
                    let cb = self.completion
                    self.completion = nil
                    DispatchQueue.main.async {
                        cb?(action)
                    }
                }
            )
            windows.append(win)
            win.makeKeyAndOrderFront(nil)

            if display.screen.frame.contains(mouseAppKit) {
                keyCandidate = win
            }
        }

        if let target = keyCandidate ?? windows.first {
            target.makeKeyAndOrderFront(nil)
            target.makeFirstResponder(target.overlayView)
        }
    }
}

// MARK: - Native Non-Flipped Retina Child Panel for Floating Toolbar

private final class CaptureToolbarPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

// MARK: - Fullscreen Borderless Overlay Window

final class CaptureOverlayWindow: NSWindow {
    let overlayView: CaptureOverlayView

    init(
        display: CapturedDisplay,
        localRegions: [SnappableRegion],
        intent: CaptureIntent,
        onFinish: @escaping (CaptureAction) -> Void
    ) {
        self.overlayView = CaptureOverlayView(
            frame: CGRect(origin: .zero, size: display.screen.frame.size),
            display: display,
            localRegions: localRegions,
            intent: intent,
            onFinish: onFinish
        )

        // 使用指定构造器直接按目标屏全局 frame 创建，确保多屏混排下立即匹配该屏原生 backingScaleFactor
        super.init(
            contentRect: display.screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        self.level = .screenSaver
        self.appearance = NSApp.appearance
        self.isReleasedWhenClosed = false
        self.isOpaque = true
        self.hasShadow = false
        self.backgroundColor = .clear
        self.ignoresMouseEvents = false
        self.acceptsMouseMovedEvents = true
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        self.contentView = overlayView
        self.setFrame(display.screen.frame, display: true)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

// MARK: - Interactive Flipped Overlay View

final class CaptureOverlayView: NSView, NSTextFieldDelegate {
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    private let display: CapturedDisplay
    private let pixelSampler: FastPixelSampler
    private let localRegions: [SnappableRegion]
    private let intent: CaptureIntent
    private let onFinish: (CaptureAction) -> Void

    private enum DragMode {
        case none
        case creating(origin: CGPoint)
        case moving(lastPoint: CGPoint)
        case resizing(handle: ResizeHandle)
        case annotating
        case draggingAnnotation(index: Int, lastPoint: CGPoint)
        case resizingSticker(index: Int, corner: StickerResizeCorner, anchorOpposite: CGPoint)
        case stampingSticker(index: Int, origin: CGPoint)
    }

    private enum ResizeHandle: CaseIterable {
        case topLeft, top, topRight, right, bottomRight, bottom, bottomLeft, left
    }

    private var snapMode: SnapMode = AppSettings.shared.enableAutoSnap ? .smartHybrid : .freeform
    private var hoverHierarchy: [SnappableRegion] = []
    private var hoverLevelIndex: Int = 0
    private var hoveredRegion: SnappableRegion?
    private var displayedHoverRect: CGRect?
    private var visualDetector: VisualBoxDetector?
    private var snapAnimationTimer: Timer?
    private let snapQueryQueue = DispatchQueue(label: "io.github.congxiao9399.LucidShot.snapQuery", qos: .userInteractive)
    private var snapQueryTicket: Int = 0
    private var lastQueriedPoint: CGPoint = CGPoint(x: -999, y: -999)
    private var scrollAccumulator: CGFloat = 0

    private var selectionRect: CGRect?
    private var dragMode: DragMode = .none
    private var mouseLocation: CGPoint = .zero
    private var hasMouseEntered: Bool = false

    private var verticalGuides: [CGFloat] = []
    private var horizontalGuides: [CGFloat] = []

    // 标注状态（含矩形/圆形/5种箭头/画笔/荧光笔/序号①②③/文字/表情包图标贴纸/马赛克/模糊 + 3档线宽）
    private var selectionShape: CaptureSelectionShape = .rectangle
    private var activeTool: AnnotationTool = .none
    private var activeArrowStyle: ArrowStyle = .solid
    private var activeShapeDashed: Bool = false
    private var activeColor: NSColor = NSColor(srgbRed: 0.90, green: 0.16, blue: 0.30, alpha: 1)
    private var activeLineWidth: CGFloat = 3.5
    private var activeSticker: StickerKind = .emoji("🔥")
    private var activeStickerSize: CGFloat = 56
    private var annotations: [AnnotationItem] = []
    private var selectedAnnotationID: UUID? = nil
    private var currentAnnotation: AnnotationItem?
    private var nextStepNumber: Int = 1
    private var activeTextField: NSTextField?
    private var activeTextOrigin: CGPoint = .zero

    // 二维码自动检测任务
    private var qrScanTask: Task<Void, Never>?

    // 精美 SwiftUI 光学玻璃悬浮工具栏（独立无翻转原生 Retina NSPanel 子窗，彻底消除 1x 模糊与离屏发虚）
    private let toolbarState = CaptureToolbarState()
    private var toolbarPanel: CaptureToolbarPanel?
    private var toolbarHostView: NSHostingView<CaptureToolbarDockView>?
    private var toolbarLayoutSub: AnyCancellable?

    private var trackingAreaRef: NSTrackingArea?

    init(
        frame: NSRect,
        display: CapturedDisplay,
        localRegions: [SnappableRegion],
        intent: CaptureIntent,
        onFinish: @escaping (CaptureAction) -> Void
    ) {
        self.display = display
        self.pixelSampler = FastPixelSampler(cgImage: display.cgImage)
        self.localRegions = localRegions
        self.intent = intent
        self.onFinish = onFinish
        super.init(frame: frame)
        // 后台毫秒级预构建视觉边缘检测器，不阻塞遮罩弹出
        let cg = display.cgImage
        let viewFrame = CGRect(origin: .zero, size: frame.size)
        snapQueryQueue.async { [weak self] in
            let detector = VisualBoxDetector(cgImage: cg, viewBounds: viewFrame)
            DispatchQueue.main.async {
                self?.visualDetector = detector
                if self?.selectionRect == nil && self?.hasMouseEntered == true {
                    self?.requestLiveSnap(force: true)
                }
            }
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        snapAnimationTimer?.invalidate()
    }

    func stopTimersAndQueries() {
        snapQueryTicket += 1
        snapAnimationTimer?.invalidate()
        snapAnimationTimer = nil
        qrScanTask?.cancel()
        qrScanTask = nil
        toolbarLayoutSub?.cancel()
        toolbarLayoutSub = nil
        teardownToolbarPanel()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = trackingAreaRef {
            removeTrackingArea(existing)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.activeAlways, .mouseMoved, .mouseEnteredAndExited],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingAreaRef = area
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        syncBackingScale()
        if let win = window {
            let screenPt = NSEvent.mouseLocation
            let winPt = win.convertPoint(fromScreen: screenPt)
            let localPt = convert(winPt, from: nil)
            if bounds.contains(localPt) {
                mouseLocation = localPt
                hasMouseEntered = true
                updateHoverSnap()
                needsDisplay = true
            }
        }
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        syncBackingScale()
        needsDisplay = true
    }

    private func syncBackingScale() {
        let scale = window?.backingScaleFactor ?? display.backingScale
        layer?.contentsScale = scale
    }

    // MARK: - Keyboard Handling

    override func keyDown(with event: NSEvent) {
        let chars = event.charactersIgnoringModifiers?.lowercased() ?? ""
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)

        if event.keyCode == 53 { // Esc
            if activeTextField != nil {
                cancelPendingTextInput()
                return
            }
            if selectionRect != nil && activeTool != .none {
                activeTool = .none
                updateToolbarAppearance()
                return
            }
            if selectionRect != nil {
                clearSelection()
                return
            }
            onFinish(.cancel)
            return
        }

        if event.keyCode == 48 { // Tab：切换吸附模式
            snapMode = snapMode.next()
            hoverLevelIndex = 0
            if selectionRect == nil {
                requestLiveSnap(force: true)
            }
            needsDisplay = true
            return
        }

        // 未锁选区时，[ / ] 或 ↑ / ↓ 也可以逐层缩放嵌套吸附层级
        if selectionRect == nil {
            if chars == "]" || event.keyCode == 126 {
                stepHoverHierarchy(delta: 1)
                return
            }
            if chars == "[" || event.keyCode == 125 {
                stepHoverHierarchy(delta: -1)
                return
            }
        }

        // ⌘Z 撤销标注
        if flags.contains(.command) && chars == "z" {
            undoLastAnnotation()
            return
        }

        // 未锁选区时，按 Q 一键精准复用上一次选区坐标
        if selectionRect == nil && chars == "q" {
            if let lastRect = AppSettings.shared.lastCaptureFlippedRect {
                let clamped = lastRect.intersection(bounds)
                if !clamped.isNull && clamped.width >= 12 && clamped.height >= 12 {
                    stopSnapAnimation()
                    displayedHoverRect = nil
                    selectionRect = clamped
                    positionToolbar()
                    triggerBarcodeScanForSelection()
                    needsDisplay = true
                    return
                }
            }
        }

        // 选中标注状态下按 Delete / ForwardDelete 单条删除
        if (event.keyCode == 51 || event.keyCode == 117), selectedAnnotationID != nil {
            deleteSelectedAnnotation()
            return
        }

        // 贴纸模式下（或已选中贴纸时）按 [ / - 缩小，] / = / + 放大
        if selectionRect != nil, isStickerAdjustmentActive() {
            if chars == "[" || chars == "-" {
                applyStickerSizeDelta(-8)
                return
            }
            if chars == "]" || chars == "=" || chars == "+" {
                applyStickerSizeDelta(8)
                return
            }
        }

        // X 键：随时切换「矩形 ⇄ 圆形/椭圆」截图选区形状（框选前与框选后均可切换）
        if chars == "x" {
            toggleSelectionShape()
            return
        }

        // 未锁定选区时，按 C 复制取色 HEX
        if selectionRect == nil && chars == "c" {
            if let hex = sampledHexColor(at: mouseLocation) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(hex, forType: .string)
                onFinish(.colorPicked(hex))
            }
            return
        }

        // ⌘A 全选当前屏
        if flags.contains(.command) && chars == "a" {
            selectionRect = bounds
            positionToolbar()
            triggerBarcodeScanForSelection()
            needsDisplay = true
            return
        }

        // 方向键微调选区
        if let rect = selectionRect {
            let step: CGFloat = flags.contains(.shift) ? 10 : 1
            switch event.keyCode {
            case 123: selectionRect = rect.offsetBy(dx: -step, dy: 0).intersection(bounds); positionToolbar(); needsDisplay = true; return
            case 124: selectionRect = rect.offsetBy(dx: step, dy: 0).intersection(bounds); positionToolbar(); needsDisplay = true; return
            case 125: selectionRect = rect.offsetBy(dx: 0, dy: step).intersection(bounds); positionToolbar(); needsDisplay = true; return
            case 126: selectionRect = rect.offsetBy(dx: 0, dy: -step).intersection(bounds); positionToolbar(); needsDisplay = true; return
            default: break
            }
        }

        // Return / ⌘C 确认复制
        if event.keyCode == 36 || event.keyCode == 76 || (flags.contains(.command) && chars == "c") {
            executeAction(.copy)
            return
        }

        // 单键快捷触发
        switch chars {
        case "p": executeAction(.pin)
        case "u": executeAction(.beautify)
        case "z": executeAction(.redact)
        case "w": executeAction(.scroll)
        case "i": executeAction(.gif)
        case "y": executeAction(.recordVideo)
        case "o": executeAction(.ocr)
        case "e": executeAction(.table)
        case "l": executeAction(.translate)
        case "a": executeAction(.ai)
        case "g": executeAction(.googleDrive)
        case "s": executeAction(.save)
        case "d": if selectionRect != nil { toggleTool(.select) }
        case "r": if selectionRect != nil { toggleTool(.rectangle) }
        case "c": if selectionRect != nil { toggleTool(.ellipse) }
        case "v": if selectionRect != nil { toggleTool(.arrow) }
        case "b": if selectionRect != nil { toggleTool(.brush) }
        case "h": if selectionRect != nil { toggleTool(.highlighter) }
        case "n": if selectionRect != nil { toggleTool(.stepNumber) }
        case "t": if selectionRect != nil { toggleTool(.text) }
        case "k": if selectionRect != nil { toggleTool(.sticker) }
        case "m": if selectionRect != nil { toggleTool(.mosaic) }
        case "f": if selectionRect != nil { toggleTool(.blur) }
        default:
            super.keyDown(with: event)
        }
    }

    private func clearSelection() {
        cancelPendingTextInput()
        qrScanTask?.cancel()
        selectionRect = nil
        annotations.removeAll()
        selectedAnnotationID = nil
        nextStepNumber = 1
        activeTool = .none
        toolbarState.reset()
        hideToolbar()
        updateHoverSnap()
        needsDisplay = true
    }

    private func undoLastAnnotation() {
        commitPendingTextInput()
        if let removed = annotations.popLast() {
            if removed.id == selectedAnnotationID {
                selectedAnnotationID = nil
            }
            if removed.tool == .stepNumber {
                nextStepNumber = max(1, nextStepNumber - 1)
            }
            syncToolbarState()
            needsDisplay = true
        }
    }

    private func deleteSelectedAnnotation() {
        guard let selID = selectedAnnotationID,
              let idx = annotations.firstIndex(where: { $0.id == selID }) else { return }
        let removed = annotations.remove(at: idx)
        selectedAnnotationID = nil
        if removed.tool == .stepNumber {
            // 重新整理后续序号保持连续
            var num = 1
            for i in annotations.indices where annotations[i].tool == .stepNumber {
                annotations[i].stepIndex = num
                num += 1
            }
            nextStepNumber = num
        }
        syncToolbarState()
        needsDisplay = true
    }

    private func syncToolbarState() {
        toolbarState.activeTool = activeTool
        toolbarState.selectionShape = selectionShape
        toolbarState.arrowStyle = activeArrowStyle
        toolbarState.shapeDashed = activeShapeDashed
        toolbarState.canUndo = !annotations.isEmpty
        toolbarState.hasSelectedAnnotation = (selectedAnnotationID != nil)
        toolbarState.nextStepNumber = nextStepNumber
    }

    private func toggleSelectionShape() {
        selectionShape = (selectionShape == .rectangle) ? .ellipse : .rectangle
        toolbarState.selectionShape = selectionShape
        needsDisplay = true
    }

    // MARK: - Mouse Handling

    override func mouseEntered(with event: NSEvent) {
        hasMouseEntered = true
        window?.makeKey()
        if activeTextField == nil {
            window?.makeFirstResponder(self)
        }
        mouseLocation = convert(event.locationInWindow, from: nil)
        if selectionRect == nil {
            updateHoverSnap()
        }
        needsDisplay = true
    }

    override func mouseExited(with event: NSEvent) {
        hasMouseEntered = false
        if selectionRect == nil {
            stopSnapAnimation()
            hoverHierarchy = []
            hoveredRegion = nil
            displayedHoverRect = nil
            needsDisplay = true
        }
    }

    override func mouseMoved(with event: NSEvent) {
        hasMouseEntered = true
        mouseLocation = convert(event.locationInWindow, from: nil)
        if selectionRect == nil {
            updateHoverSnap()
            NSCursor.crosshair.set()
        } else {
            updateCursorForSelection(at: mouseLocation)
        }
        needsDisplay = true
    }

    override func rightMouseDown(with event: NSEvent) {
        if selectionRect != nil {
            clearSelection()
        } else {
            onFinish(.cancel)
        }
    }

    override func mouseDown(with event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        mouseLocation = pt

        // 先提交正在输入的文字标注
        if activeTextField != nil {
            commitPendingTextInput()
            window?.makeFirstResponder(self)
            return
        }

        // 双击选区内部快速复制
        if event.clickCount == 2, let rect = selectionRect, rect.contains(pt), activeTool == .none {
            executeAction(.copy)
            return
        }

        if let rect = selectionRect {
            // 优先检测已选中贴纸的四角自由缩放蓝点（即使角点贴近选区边缘也可轻松抓到）
            if let selID = selectedAnnotationID,
               let selIdx = annotations.firstIndex(where: { $0.id == selID }),
               annotations[selIdx].tool == .sticker,
               let corner = annotations[selIdx].hitTestStickerCorner(pt) {
                let anchor = annotations[selIdx].stickerOppositeCorner(corner)
                dragMode = .resizingSticker(index: selIdx, corner: corner, anchorOpposite: anchor)
                needsDisplay = true
                return
            }

            // 标注选择/移动模式（可点选任意已有标注拖动移位或 Delete 删除）
            if activeTool == .select && rect.contains(pt) {
                if let hitIdx = annotations.indices.reversed().first(where: { annotations[$0].hitTest(pt) }) {
                    selectedAnnotationID = annotations[hitIdx].id
                    if annotations[hitIdx].tool == .sticker {
                        activeStickerSize = annotations[hitIdx].stickerSize
                        toolbarState.stickerSize = activeStickerSize
                    }
                    dragMode = .draggingAnnotation(index: hitIdx, lastPoint: pt)
                    syncToolbarState()
                    needsDisplay = true
                    return
                } else {
                    selectedAnnotationID = nil
                    syncToolbarState()
                    needsDisplay = true
                    return
                }
            }

            // 表情包 / 贴纸模式：点已有贴纸可拖动移动与选中缩放；点空白处盖章并支持按住直接拉大小
            if activeTool == .sticker && rect.contains(pt) {
                if let hitIdx = annotations.indices.reversed().first(where: { annotations[$0].tool == .sticker && annotations[$0].hitTest(pt) }) {
                    selectedAnnotationID = annotations[hitIdx].id
                    activeStickerSize = annotations[hitIdx].stickerSize
                    toolbarState.stickerSize = activeStickerSize
                    dragMode = .draggingAnnotation(index: hitIdx, lastPoint: pt)
                    syncToolbarState()
                    needsDisplay = true
                    return
                }

                let newItem = AnnotationItem(
                    tool: .sticker,
                    color: activeColor,
                    lineWidth: 2,
                    startPoint: pt,
                    endPoint: pt,
                    points: [pt],
                    stickerKind: activeSticker,
                    stickerSize: activeStickerSize
                )
                annotations.append(newItem)
                selectedAnnotationID = newItem.id
                dragMode = .stampingSticker(index: annotations.count - 1, origin: pt)
                syncToolbarState()
                needsDisplay = true
                return
            }

            // 其他标注绘制模式
            if activeTool != .none && rect.contains(pt) {
                selectedAnnotationID = nil
                if activeTool == .stepNumber {
                    annotations.append(AnnotationItem(
                        tool: .stepNumber,
                        color: activeColor,
                        lineWidth: 2,
                        startPoint: pt,
                        endPoint: pt,
                        points: [pt],
                        stepIndex: nextStepNumber
                    ))
                    nextStepNumber += 1
                    syncToolbarState()
                    needsDisplay = true
                    return
                }
                if activeTool == .text {
                    spawnInlineTextField(at: pt)
                    return
                }

                dragMode = .annotating
                currentAnnotation = AnnotationItem(
                    tool: activeTool,
                    color: activeColor,
                    lineWidth: activeTool == .mosaic ? 18 : activeLineWidth,
                    startPoint: pt,
                    endPoint: pt,
                    points: [pt],
                    arrowStyle: activeArrowStyle,
                    isDashed: activeShapeDashed
                )
                needsDisplay = true
                return
            }

            if let handle = hitTestHandle(at: pt, in: rect) {
                dragMode = .resizing(handle: handle)
                hideToolbar()
                return
            }

            if rect.contains(pt) {
                dragMode = .moving(lastPoint: pt)
                hideToolbar()
                return
            }

            // 点击选区外重新框选
            annotations.removeAll()
            nextStepNumber = 1
            activeTool = .none
            toolbarState.reset()
            selectionRect = CGRect(origin: pt, size: .zero)
            dragMode = .creating(origin: pt)
            hideToolbar()
            needsDisplay = true
        } else {
            dragMode = .creating(origin: pt)
            hideToolbar()
        }
    }

    override func mouseDragged(with event: NSEvent) {
        let pt = clampedPoint(convert(event.locationInWindow, from: nil))
        let lockSquare = event.modifierFlags.contains(.shift)
        mouseLocation = pt
        verticalGuides = []
        horizontalGuides = []

        switch dragMode {
        case .creating(let origin):
            var dx = abs(pt.x - origin.x)
            var dy = abs(pt.y - origin.y)
            if dx > 4 || dy > 4 {
                if lockSquare {
                    let side = max(dx, dy)
                    dx = side
                    dy = side
                }
                let endX = pt.x >= origin.x ? origin.x + dx : origin.x - dx
                let endY = pt.y >= origin.y ? origin.y + dy : origin.y - dy
                let raw = CGRect(
                    x: min(origin.x, endX),
                    y: min(origin.y, endY),
                    width: max(1, abs(endX - origin.x)),
                    height: max(1, abs(endY - origin.y))
                ).intersection(bounds)
                if snapMode != .freeform && !lockSquare {
                    let res = WindowInspector.magneticSnap(rect: raw, localRegions: localRegions, extraGuides: hoverHierarchy, bounds: bounds)
                    selectionRect = res.rect
                    verticalGuides = res.verticalGuides
                    horizontalGuides = res.horizontalGuides
                } else {
                    selectionRect = raw
                }
            }

        case .moving(let lastPt):
            if var rect = selectionRect {
                let dx = pt.x - lastPt.x
                let dy = pt.y - lastPt.y
                rect.origin.x = min(max(0, rect.origin.x + dx), bounds.width - rect.width)
                rect.origin.y = min(max(0, rect.origin.y + dy), bounds.height - rect.height)
                if snapMode != .freeform {
                    let res = WindowInspector.magneticSnap(rect: rect, localRegions: localRegions, bounds: bounds, threshold: 6)
                    var aligned = rect
                    if let gx = res.verticalGuides.first {
                        if abs(rect.minX - gx) < 6 { aligned.origin.x = gx }
                        else if abs(rect.maxX - gx) < 6 { aligned.origin.x = gx - rect.width }
                    }
                    if let gy = res.horizontalGuides.first {
                        if abs(rect.minY - gy) < 6 { aligned.origin.y = gy }
                        else if abs(rect.maxY - gy) < 6 { aligned.origin.y = gy - rect.height }
                    }
                    selectionRect = aligned
                    verticalGuides = res.verticalGuides
                    horizontalGuides = res.horizontalGuides
                } else {
                    selectionRect = rect
                }
                dragMode = .moving(lastPoint: pt)
            }

        case .resizing(let handle):
            if let rect = selectionRect {
                var minX = rect.minX, maxX = rect.maxX
                var minY = rect.minY, maxY = rect.maxY

                switch handle {
                case .topLeft:     minX = pt.x; minY = pt.y
                case .top:         minY = pt.y
                case .topRight:    maxX = pt.x; minY = pt.y
                case .right:       maxX = pt.x
                case .bottomRight: maxX = pt.x; maxY = pt.y
                case .bottom:      maxY = pt.y
                case .bottomLeft:  minX = pt.x; maxY = pt.y
                case .left:        minX = pt.x
                }

                if lockSquare && (handle == .topLeft || handle == .topRight || handle == .bottomRight || handle == .bottomLeft) {
                    let side = max(12, max(abs(maxX - minX), abs(maxY - minY)))
                    switch handle {
                    case .topLeft:     minX = maxX - side; minY = maxY - side
                    case .topRight:    maxX = minX + side; minY = maxY - side
                    case .bottomRight: maxX = minX + side; maxY = minY + side
                    case .bottomLeft:  minX = maxX - side; maxY = minY + side
                    default: break
                    }
                }

                let raw = CGRect(
                    x: min(minX, maxX),
                    y: min(minY, maxY),
                    width: max(12, abs(maxX - minX)),
                    height: max(12, abs(maxY - minY))
                ).intersection(bounds)
                if snapMode != .freeform && !lockSquare {
                    let res = WindowInspector.magneticSnap(rect: raw, localRegions: localRegions, bounds: bounds, threshold: 6)
                    selectionRect = res.rect
                    verticalGuides = res.verticalGuides
                    horizontalGuides = res.horizontalGuides
                } else {
                    selectionRect = raw
                }
            }

        case .annotating:
            if var item = currentAnnotation {
                var targetPt = pt
                if lockSquare && (item.tool == .rectangle || item.tool == .ellipse) {
                    let dx = pt.x - item.startPoint.x
                    let dy = pt.y - item.startPoint.y
                    let side = max(abs(dx), abs(dy))
                    targetPt = CGPoint(
                        x: item.startPoint.x + (dx >= 0 ? side : -side),
                        y: item.startPoint.y + (dy >= 0 ? side : -side)
                    )
                }
                item.endPoint = targetPt
                if item.tool == .brush || item.tool == .highlighter || item.tool == .mosaic {
                    item.points.append(targetPt)
                }
                currentAnnotation = item
            }

        case .draggingAnnotation(let idx, let lastPt):
            if idx >= 0 && idx < annotations.count {
                annotations[idx].translateBy(dx: pt.x - lastPt.x, dy: pt.y - lastPt.y)
                dragMode = .draggingAnnotation(index: idx, lastPoint: pt)
            }

        case .resizingSticker(let idx, let corner, let anchor):
            if idx >= 0 && idx < annotations.count {
                annotations[idx].resizeSticker(draggingCorner: corner, to: pt, anchorOpposite: anchor)
                activeStickerSize = annotations[idx].stickerSize
                toolbarState.stickerSize = activeStickerSize
            }

        case .stampingSticker(let idx, let origin):
            if idx >= 0 && idx < annotations.count, hypot(pt.x - origin.x, pt.y - origin.y) > 7 {
                annotations[idx].resizeStickerCentered(toDragPoint: pt)
                activeStickerSize = annotations[idx].stickerSize
                toolbarState.stickerSize = activeStickerSize
            }

        case .none:
            break
        }

        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        let pt = clampedPoint(convert(event.locationInWindow, from: nil))
        verticalGuides = []
        horizontalGuides = []

        switch dragMode {
        case .creating(let origin):
            stopSnapAnimation()
            displayedHoverRect = nil
            let dist = hypot(pt.x - origin.x, pt.y - origin.y)
            if dist <= 5 {
                selectionRect = hoveredRegion?.rect ?? bounds
            }
            dragMode = .none
            if let rect = selectionRect, rect.width >= 6, rect.height >= 6 {
                if handleDirectIntentIfNeeded() { return }
                positionToolbar()
                triggerBarcodeScanForSelection()
            } else {
                selectionRect = nil
            }

        case .moving, .resizing:
            dragMode = .none
            positionToolbar()
            triggerBarcodeScanForSelection()

        case .annotating:
            if let item = currentAnnotation {
                annotations.append(item)
                currentAnnotation = nil
                syncToolbarState()
            }
            dragMode = .none

        case .draggingAnnotation, .resizingSticker, .stampingSticker:
            dragMode = .none

        case .none:
            break
        }

        needsDisplay = true
    }

    // MARK: - Inline Text Annotation

    private func spawnInlineTextField(at pt: CGPoint) {
        commitPendingTextInput()
        let tf = NSTextField(frame: NSRect(x: pt.x, y: pt.y - 12, width: 220, height: 28))
        tf.font = NSFont.systemFont(ofSize: 16, weight: .semibold)
        tf.textColor = activeColor
        tf.backgroundColor = StudioTheme.nsSurfaceHUD
        tf.isBezeled = true
        tf.focusRingType = .none
        tf.placeholderString = L10n.tr("Type text, press Enter")
        tf.delegate = self
        addSubview(tf)
        window?.makeFirstResponder(tf)
        activeTextField = tf
        activeTextOrigin = pt
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.insertNewline(_:)) {
            commitPendingTextInput()
            window?.makeFirstResponder(self)
            return true
        }
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
            cancelPendingTextInput()
            window?.makeFirstResponder(self)
            return true
        }
        return false
    }

    private func commitPendingTextInput() {
        guard let tf = activeTextField else { return }
        let val = tf.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        tf.removeFromSuperview()
        activeTextField = nil
        if !val.isEmpty {
            annotations.append(AnnotationItem(
                tool: .text,
                color: activeColor,
                lineWidth: 2,
                startPoint: activeTextOrigin,
                endPoint: activeTextOrigin,
                points: [activeTextOrigin],
                text: val
            ))
            syncToolbarState()
            needsDisplay = true
        }
    }

    private func cancelPendingTextInput() {
        activeTextField?.removeFromSuperview()
        activeTextField = nil
    }

    // MARK: - Live Background QR Code Detection

    private func triggerBarcodeScanForSelection() {
        qrScanTask?.cancel()
        toolbarState.detectedBarcode = nil

        guard let rect = selectionRect,
              let cropped = ScreenCaptureService.crop(
                cgImage: display.cgImage,
                flippedRect: rect,
                viewBounds: bounds,
                backingScale: display.backingScale
              ) else { return }

        qrScanTask = Task { @MainActor [weak self] in
            let codes = await SmartDetectorService.detectBarcodes(in: cropped)
            guard !Task.isCancelled, let self = self, let first = codes.first else {
                return
            }
            self.toolbarState.detectedBarcode = first
            self.positionToolbar()
        }
    }

    private func handleDirectIntentIfNeeded() -> Bool {
        switch intent {
        case .standard:    return false
        case .ocr:         executeAction(.ocr); return true
        case .translate:   executeAction(.translate); return true
        case .aiVision:    executeAction(.ai); return true
        case .googleDrive: executeAction(.googleDrive); return true
        }
    }

    override func scrollWheel(with event: NSEvent) {
        // 已锁选区且处于贴纸模式或已选中贴纸：滚轮自由微调大小
        if selectionRect != nil, isStickerAdjustmentActive() {
            let dy = event.scrollingDeltaY
            guard abs(dy) > 0.05 else { return }
            let delta: CGFloat = event.hasPreciseScrollingDeltas ? (dy * 0.65) : (dy * 5.0)
            applyStickerSizeDelta(delta)
            return
        }

        guard selectionRect == nil, !hoverHierarchy.isEmpty else {
            super.scrollWheel(with: event)
            return
        }
        let dy = event.scrollingDeltaY
        guard abs(dy) > 0.1 else { return }

        // 触控板细粒度滚动累加阈值，鼠标滚轮单格即响应
        let threshold: CGFloat = event.hasPreciseScrollingDeltas ? 14.0 : 0.8
        scrollAccumulator += dy
        if scrollAccumulator >= threshold {
            scrollAccumulator = 0
            stepHoverHierarchy(delta: 1) // 向上滚：扩大到上一级父容器
        } else if scrollAccumulator <= -threshold {
            scrollAccumulator = 0
            stepHoverHierarchy(delta: -1) // 向下滚：下钻到更精细的子元素
        }
    }

    private func isStickerAdjustmentActive() -> Bool {
        if activeTool == .sticker { return true }
        if let selID = selectedAnnotationID,
           let item = annotations.first(where: { $0.id == selID }),
           item.tool == .sticker {
            return true
        }
        return false
    }

    private func applyStickerSizeDelta(_ delta: CGFloat) {
        if let selID = selectedAnnotationID,
           let idx = annotations.firstIndex(where: { $0.id == selID }),
           annotations[idx].tool == .sticker {
            let updated = min(AnnotationItem.maxStickerSize, max(AnnotationItem.minStickerSize, annotations[idx].stickerSize + delta))
            annotations[idx].stickerSize = updated
            activeStickerSize = updated
            toolbarState.stickerSize = updated
            needsDisplay = true
        } else {
            let updated = min(AnnotationItem.maxStickerSize, max(AnnotationItem.minStickerSize, activeStickerSize + delta))
            activeStickerSize = updated
            toolbarState.stickerSize = updated
        }
    }

    private func stepHoverHierarchy(delta: Int) {
        guard !hoverHierarchy.isEmpty else { return }
        let nextIdx = min(max(0, hoverLevelIndex + delta), hoverHierarchy.count - 1)
        guard nextIdx != hoverLevelIndex else { return }
        hoverLevelIndex = nextIdx
        applyActiveHoverRegion(hoverHierarchy[hoverLevelIndex])
    }

    private func updateHoverSnap() {
        requestLiveSnap(force: false)
    }

    private func requestLiveSnap(force: Bool) {
        if snapMode == .freeform {
            hoverHierarchy = []
            hoveredRegion = nil
            displayedHoverRect = nil
            stopSnapAnimation()
            needsDisplay = true
            return
        }

        let pt = mouseLocation
        if !force && hypot(pt.x - lastQueriedPoint.x, pt.y - lastQueriedPoint.y) < 3.5 {
            return
        }
        lastQueriedPoint = pt
        snapQueryTicket += 1
        let ticket = snapQueryTicket

        let screenOriginQ = display.quartzFrame.origin
        let viewBounds = bounds
        let windowsCopy = localRegions
        let detector = visualDetector
        let mode = snapMode

        snapQueryQueue.async { [weak self] in
            let chain = WindowInspector.liveHierarchyChain(
                atLocalPoint: pt,
                screenQuartzOrigin: screenOriginQ,
                screenBounds: viewBounds,
                localWindows: windowsCopy,
                visualDetector: detector,
                mode: mode
            )
            DispatchQueue.main.async {
                guard let self = self, self.snapQueryTicket == ticket, self.selectionRect == nil else { return }
                self.hoverHierarchy = chain
                self.hoverLevelIndex = 0
                if let first = chain.first {
                    self.applyActiveHoverRegion(first)
                } else {
                    self.hoveredRegion = nil
                    self.displayedHoverRect = nil
                    self.stopSnapAnimation()
                    self.needsDisplay = true
                }
            }
        }
    }

    private func applyActiveHoverRegion(_ region: SnappableRegion) {
        hoveredRegion = region
        if displayedHoverRect == nil {
            displayedHoverRect = region.rect
            needsDisplay = true
            return
        }
        startSnapAnimation()
    }

    private func startSnapAnimation() {
        guard snapAnimationTimer == nil else { return }
        snapAnimationTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                self?.tickSnapAnimation()
            }
        }
    }

    private func stopSnapAnimation() {
        snapAnimationTimer?.invalidate()
        snapAnimationTimer = nil
    }

    private func tickSnapAnimation() {
        guard selectionRect == nil, let target = hoveredRegion?.rect, let current = displayedHoverRect else {
            stopSnapAnimation()
            return
        }
        let t: CGFloat = 0.36
        let nx = current.origin.x + (target.origin.x - current.origin.x) * t
        let ny = current.origin.y + (target.origin.y - current.origin.y) * t
        let nw = current.width + (target.width - current.width) * t
        let nh = current.height + (target.height - current.height) * t

        let diff = abs(nx - target.origin.x) + abs(ny - target.origin.y) + abs(nw - target.width) + abs(nh - target.height)
        if diff < 1.2 {
            displayedHoverRect = target
            stopSnapAnimation()
        } else {
            displayedHoverRect = CGRect(x: nx, y: ny, width: nw, height: nh)
        }
        needsDisplay = true
    }

    private func clampedPoint(_ pt: CGPoint) -> CGPoint {
        CGPoint(x: min(max(0, pt.x), bounds.width), y: min(max(0, pt.y), bounds.height))
    }

    // MARK: - Drawing

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }

        ctx.setShouldAntialias(true)
        ctx.setAllowsFontSmoothing(true)
        ctx.setShouldSmoothFonts(true)

        // 1:1 像素精确绘制截获的原生屏帧，不做二次软化插值
        ctx.saveGState()
        ctx.interpolationQuality = .none
        ctx.translateBy(x: 0, y: bounds.height)
        ctx.scaleBy(x: 1, y: -1)
        ctx.draw(display.cgImage, in: bounds)
        ctx.restoreGState()

        let activeRect = selectionRect ?? displayedHoverRect ?? hoveredRegion?.rect

        ctx.saveGState()
        ctx.setFillColor(NSColor.black.withAlphaComponent(0.46).cgColor)
        if let hole = activeRect, hole.width >= 2, hole.height >= 2 {
            let path = CGMutablePath()
            path.addRect(bounds)
            if selectionShape == .ellipse {
                path.addEllipse(in: hole)
            } else {
                path.addRect(hole)
            }
            ctx.addPath(path)
            ctx.fillPath(using: .evenOdd)
        } else {
            ctx.fill(bounds)
        }
        ctx.restoreGState()

        if let rect = selectionRect {
            ctx.saveGState()
            if selectionShape == .ellipse {
                ctx.addEllipse(in: rect)
                ctx.clip()
            } else {
                ctx.clip(to: rect)
            }
            for item in annotations {
                AnnotationRenderer.draw(
                    item: item,
                    in: ctx,
                    sourceCGImage: display.cgImage,
                    viewBounds: bounds,
                    scale: 1.0,
                    isSelected: false,
                    pixelSampler: pixelSampler
                )
            }
            if let curr = currentAnnotation {
                AnnotationRenderer.draw(
                    item: curr,
                    in: ctx,
                    sourceCGImage: display.cgImage,
                    viewBounds: bounds,
                    scale: 1.0,
                    pixelSampler: pixelSampler
                )
            }
            ctx.restoreGState()

            // 在选区裁剪外绘制选中虚线框与贴纸四角缩放蓝点，确保边缘贴纸的缩放点不被裁断
            if let selID = selectedAnnotationID,
               let selectedItem = annotations.first(where: { $0.id == selID }) {
                AnnotationRenderer.drawSelectionChrome(for: selectedItem, in: ctx, scale: 1.0)
            }
        }

        if !verticalGuides.isEmpty || !horizontalGuides.isEmpty {
            ctx.saveGState()
            ctx.setStrokeColor(StudioTheme.nsAccent.withAlphaComponent(0.9).cgColor)
            ctx.setLineWidth(1.0)
            ctx.setLineDash(phase: 0, lengths: [4, 4])
            for x in verticalGuides {
                ctx.move(to: CGPoint(x: x, y: 0))
                ctx.addLine(to: CGPoint(x: x, y: bounds.height))
            }
            for y in horizontalGuides {
                ctx.move(to: CGPoint(x: 0, y: y))
                ctx.addLine(to: CGPoint(x: bounds.width, y: y))
            }
            ctx.strokePath()
            ctx.restoreGState()
        }

        if let rect = activeRect, rect.width >= 2, rect.height >= 2 {
            let isLocked = (selectionRect != nil)
            let accent = isLocked
                ? StudioTheme.nsAccent
                : NSColor(srgbRed: 0.31, green: 0.60, blue: 0.98, alpha: 0.96)

            ctx.saveGState()
            ctx.setStrokeColor(accent.cgColor)
            ctx.setLineWidth(isLocked ? 1.8 : 2.2)
            if selectionShape == .ellipse {
                ctx.strokeEllipse(in: rect.insetBy(dx: 0.5, dy: 0.5))
                if !isLocked {
                    ctx.setStrokeColor(StudioTheme.nsAccentGlow.cgColor)
                    ctx.setLineWidth(5.5)
                    ctx.strokeEllipse(in: rect)
                } else {
                    // 圆形选区锁定时，绘制轻柔虚线外接辅助框承托 8 个拖拽控点
                    ctx.setStrokeColor(accent.withAlphaComponent(0.38).cgColor)
                    ctx.setLineWidth(1.0)
                    ctx.setLineDash(phase: 0, lengths: [4, 4])
                    ctx.stroke(rect.insetBy(dx: 0.5, dy: 0.5))
                }
            } else {
                ctx.stroke(rect.insetBy(dx: 0.5, dy: 0.5))
                if !isLocked {
                    ctx.setStrokeColor(StudioTheme.nsAccentGlow.cgColor)
                    ctx.setLineWidth(5.5)
                    ctx.stroke(rect)
                }
            }
            ctx.restoreGState()

            if isLocked {
                drawHandles(for: rect, in: ctx, accent: accent)
            }
            drawInfoPill(for: rect, isLocked: isLocked, in: ctx)
        }

        if selectionRect == nil && hasMouseEntered {
            drawTopHintBanner(in: ctx)
            if AppSettings.shared.showMagnifier {
                drawMagnifier(at: mouseLocation, in: ctx)
            }
        }
    }

    private func drawHandles(for rect: CGRect, in ctx: CGContext, accent: NSColor) {
        let size: CGFloat = 8
        for handle in ResizeHandle.allCases {
            let center = handleCenter(handle, in: rect)
            let box = CGRect(x: center.x - size / 2, y: center.y - size / 2, width: size, height: size)
            ctx.saveGState()
            ctx.setFillColor(NSColor.white.cgColor)
            ctx.setStrokeColor(accent.cgColor)
            ctx.setLineWidth(1.5)
            ctx.fillEllipse(in: box)
            ctx.strokeEllipse(in: box)
            ctx.restoreGState()
        }
    }

    private func drawInfoPill(for rect: CGRect, isLocked: Bool, in ctx: CGContext) {
        let pixelW = Int(round(rect.width * display.backingScale))
        let pixelH = Int(round(rect.height * display.backingScale))
        let shapeBadge = (selectionShape == .ellipse) ? L10n.tr("◯ Circle  ·  ") : ""
        var text = "\(shapeBadge)\(Int(round(rect.width))) × \(Int(round(rect.height)))"
        if display.backingScale > 1 {
            text += "  (\(pixelW)×\(pixelH)px)"
        }
        if !isLocked, let region = hoveredRegion, !region.label.isEmpty {
            let levelText = hoverHierarchy.count > 1 ? L10n.tr("  [{index}/{total} · Scroll for depth]", ["index": "\(hoverLevelIndex + 1)", "total": "\(hoverHierarchy.count)"]) : ""
            text = "\(region.badgeIcon) \(region.label.prefix(24))  ·  \(text)\(levelText)"
        }

        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .medium),
            .foregroundColor: StudioTheme.nsInkPrimary
        ]
        let attrStr = NSAttributedString(string: text, attributes: attrs)
        let textSize = attrStr.size()
        let pillW = textSize.width + 18
        let pillH: CGFloat = 24

        var pillX = rect.minX
        var pillY = rect.minY - pillH - 8
        if pillY < 10 { pillY = rect.minY + 10 }
        pillX = min(max(10, pillX), bounds.width - pillW - 10)

        let pillRect = CGRect(x: floor(pillX), y: floor(pillY), width: ceil(pillW), height: pillH)
        let path = CGPath(roundedRect: pillRect.insetBy(dx: 0.5, dy: 0.5), cornerWidth: 7, cornerHeight: 7, transform: nil)
        ctx.saveGState()
        ctx.setFillColor(StudioTheme.resolvedCGColor(StudioTheme.nsSurfaceHUD))
        ctx.addPath(path)
        ctx.fillPath()
        ctx.setStrokeColor(StudioTheme.resolvedCGColor(StudioTheme.nsBorderSubtle))
        ctx.setLineWidth(1)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()

        attrStr.draw(at: CGPoint(x: floor(pillRect.minX + 9), y: floor(pillRect.minY + (pillH - textSize.height) / 2)))
    }

    private func drawTopHintBanner(in ctx: CGContext) {
        let reuseHint = AppSettings.shared.lastCaptureFlippedRect != nil ? L10n.tr(" · Q Reuse") : ""
        let shapeHint = selectionShape == .ellipse ? L10n.tr("[Circle Crop]") : L10n.tr("X Circle Selection")
        let hint = L10n.tr(
            "LucidShot · {mode} · {shape}  |  Shift for Square/Circle · Scroll depth · Tab mode{reuse} · C color · Esc exit",
            ["mode": snapMode.label, "shape": shapeHint, "reuse": reuseHint]
        )
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .medium),
            .foregroundColor: StudioTheme.nsInkPrimary
        ]
        let str = NSAttributedString(string: hint, attributes: attrs)
        let sz = str.size()
        let w = sz.width + 28
        let h: CGFloat = 30
        let rect = CGRect(x: floor((bounds.width - w) / 2), y: 18, width: ceil(w), height: h)
        let path = CGPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), cornerWidth: 15, cornerHeight: 15, transform: nil)

        ctx.saveGState()
        ctx.setFillColor(StudioTheme.resolvedCGColor(StudioTheme.nsSurfaceHUD))
        ctx.addPath(path)
        ctx.fillPath()
        ctx.setStrokeColor(StudioTheme.resolvedCGColor(StudioTheme.nsBorderSubtle))
        ctx.setLineWidth(1)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()

        str.draw(at: CGPoint(x: floor(rect.minX + 14), y: floor(rect.minY + (h - sz.height) / 2)))
    }

    private func drawMagnifier(at pt: CGPoint, in ctx: CGContext) {
        let boxW: CGFloat = 124
        let previewH: CGFloat = 86
        let infoH: CGFloat = 36
        let totalH = previewH + infoH

        var mx = floor(pt.x + 22)
        var my = floor(pt.y + 22)
        if mx + boxW > bounds.width - 12 { mx = floor(pt.x - boxW - 22) }
        if my + totalH > bounds.height - 12 { my = floor(pt.y - totalH - 22) }

        let cardRect = CGRect(x: mx, y: my, width: boxW, height: totalH)
        let previewRect = CGRect(x: mx, y: my, width: boxW, height: previewH)
        let cardPath = CGPath(roundedRect: cardRect, cornerWidth: 10, cornerHeight: 10, transform: nil)

        ctx.saveGState()
        ctx.addPath(cardPath)
        ctx.clip()

        let scaleX = CGFloat(display.cgImage.width) / bounds.width
        let scaleY = CGFloat(display.cgImage.height) / bounds.height
        let sampleSpan: CGFloat = 18
        let pixelCenterX = pt.x * scaleX
        let pixelCenterY = pt.y * scaleY
        let cropRect = CGRect(
            x: max(0, min(CGFloat(display.cgImage.width) - sampleSpan, pixelCenterX - sampleSpan / 2)),
            y: max(0, min(CGFloat(display.cgImage.height) - sampleSpan, pixelCenterY - sampleSpan / 2)),
            width: sampleSpan,
            height: sampleSpan * (previewH / boxW)
        ).integral

        if let sub = display.cgImage.cropping(to: cropRect) {
            ctx.saveGState()
            ctx.interpolationQuality = .none
            ctx.translateBy(x: 0, y: previewRect.minY + previewRect.maxY)
            ctx.scaleBy(x: 1, y: -1)
            ctx.draw(sub, in: previewRect)
            ctx.restoreGState()
        }

        ctx.setStrokeColor(StudioTheme.nsAccent.cgColor)
        ctx.setLineWidth(1)
        ctx.move(to: CGPoint(x: previewRect.midX, y: previewRect.minY))
        ctx.addLine(to: CGPoint(x: previewRect.midX, y: previewRect.maxY))
        ctx.move(to: CGPoint(x: previewRect.minX, y: previewRect.midY))
        ctx.addLine(to: CGPoint(x: previewRect.maxX, y: previewRect.midY))
        ctx.strokePath()

        let footerRect = CGRect(x: mx, y: my + previewH, width: boxW, height: infoH)
        ctx.setFillColor(StudioTheme.resolvedCGColor(StudioTheme.nsSurfaceHUD))
        ctx.fill(footerRect)

        let hex = sampledHexColor(at: pt) ?? "#------"
        let rgb = sampledNSColor(at: pt) ?? .gray

        let swatchRect = CGRect(x: mx + 9, y: footerRect.minY + 10, width: 14, height: 14)
        ctx.setFillColor(rgb.cgColor)
        ctx.fillEllipse(in: swatchRect)
        ctx.setStrokeColor(StudioTheme.nsBorderSubtle.cgColor)
        ctx.setLineWidth(1)
        ctx.strokeEllipse(in: swatchRect)

        let hexAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 10.5, weight: .semibold),
            .foregroundColor: StudioTheme.nsInkPrimary
        ]
        NSAttributedString(string: hex, attributes: hexAttrs)
            .draw(at: CGPoint(x: mx + 29, y: footerRect.minY + 5))

        let coordAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 9.5, weight: .regular),
            .foregroundColor: StudioTheme.nsInkSecondary
        ]
        NSAttributedString(string: L10n.tr("({x}, {y})  Press C to copy", ["x": "\(Int(pt.x))", "y": "\(Int(pt.y))"]), attributes: coordAttrs)
            .draw(at: CGPoint(x: mx + 29, y: footerRect.minY + 19))

        ctx.restoreGState()

        ctx.saveGState()
        ctx.setStrokeColor(StudioTheme.nsBorderSubtle.cgColor)
        ctx.setLineWidth(1)
        ctx.addPath(cardPath)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private func sampledNSColor(at pt: CGPoint) -> NSColor? {
        let scaleX = CGFloat(display.cgImage.width) / max(1, bounds.width)
        let scaleY = CGFloat(display.cgImage.height) / max(1, bounds.height)
        let px = Int(pt.x * scaleX)
        let py = Int(pt.y * scaleY)
        return pixelSampler.srgbColor(atPixelX: px, pixelY: py)
    }

    private func sampledHexColor(at pt: CGPoint) -> String? {
        guard let c = sampledNSColor(at: pt) else { return nil }
        return String(format: "#%02X%02X%02X", Int(round(c.redComponent * 255)), Int(round(c.greenComponent * 255)), Int(round(c.blueComponent * 255)))
    }

    // MARK: - Handles & Cursor

    private func handleCenter(_ handle: ResizeHandle, in rect: CGRect) -> CGPoint {
        switch handle {
        case .topLeft:     return CGPoint(x: rect.minX, y: rect.minY)
        case .top:         return CGPoint(x: rect.midX, y: rect.minY)
        case .topRight:    return CGPoint(x: rect.maxX, y: rect.minY)
        case .right:       return CGPoint(x: rect.maxX, y: rect.midY)
        case .bottomRight: return CGPoint(x: rect.maxX, y: rect.maxY)
        case .bottom:      return CGPoint(x: rect.midX, y: rect.maxY)
        case .bottomLeft:  return CGPoint(x: rect.minX, y: rect.maxY)
        case .left:        return CGPoint(x: rect.minX, y: rect.midY)
        }
    }

    private func hitTestHandle(at pt: CGPoint, in rect: CGRect) -> ResizeHandle? {
        for handle in ResizeHandle.allCases {
            let c = handleCenter(handle, in: rect)
            if hypot(pt.x - c.x, pt.y - c.y) <= 10 {
                return handle
            }
        }
        return nil
    }

    private func updateCursorForSelection(at pt: CGPoint) {
        guard let rect = selectionRect else { NSCursor.crosshair.set(); return }
        if let selID = selectedAnnotationID,
           let item = annotations.first(where: { $0.id == selID }),
           item.tool == .sticker,
           item.hitTestStickerCorner(pt) != nil {
            NSCursor.crosshair.set()
            return
        }
        if activeTool == .sticker && rect.contains(pt) {
            if annotations.contains(where: { $0.tool == .sticker && $0.hitTest(pt) }) {
                NSCursor.openHand.set()
            } else {
                NSCursor.crosshair.set()
            }
            return
        }
        if activeTool == .select && rect.contains(pt) {
            if annotations.contains(where: { $0.hitTest(pt) }) {
                NSCursor.openHand.set()
            } else {
                NSCursor.arrow.set()
            }
            return
        }
        if activeTool == .text && rect.contains(pt) { NSCursor.iBeam.set(); return }
        if activeTool != .none && rect.contains(pt) { NSCursor.crosshair.set(); return }
        if let handle = hitTestHandle(at: pt, in: rect) {
            switch handle {
            case .left, .right: NSCursor.resizeLeftRight.set()
            case .top, .bottom: NSCursor.resizeUpDown.set()
            default: NSCursor.crosshair.set()
            }
        } else if rect.contains(pt) {
            NSCursor.openHand.set()
        } else {
            NSCursor.crosshair.set()
        }
    }

    // MARK: - Floating Action Toolbar (Adaptive Optical Glass Dock)

    private enum ToolbarCommand {
        case pin, beautify, redact, scroll, gif, recordVideo, ocr, table, translate, ai, googleDrive, save, copy, cancel
    }

    private func ensureToolbarPanel() -> (CaptureToolbarPanel, NSHostingView<CaptureToolbarDockView>)? {
        if let panel = toolbarPanel, let host = toolbarHostView {
            return (panel, host)
        }
        guard let parentWin = window else { return nil }

        let dock = CaptureToolbarDockView(state: toolbarState) { [weak self] action in
            self?.handleToolbarAction(action)
        }
        let host = NSHostingView(rootView: dock)
        host.autoresizingMask = [.width, .height]

        let panel = CaptureToolbarPanel(
            contentRect: NSRect(x: display.screen.frame.minX, y: display.screen.frame.minY, width: 640, height: 80),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .screenSaver
        panel.appearance = NSApp.appearance
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.acceptsMouseMovedEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.contentView = host

        parentWin.addChildWindow(panel, ordered: .above)
        self.toolbarPanel = panel
        self.toolbarHostView = host
        return (panel, host)
    }

    private func hideToolbar() {
        toolbarPanel?.orderOut(nil)
    }

    private func teardownToolbarPanel() {
        guard let panel = toolbarPanel else { return }
        toolbarPanel = nil
        toolbarHostView = nil
        panel.parent?.removeChildWindow(panel)
        panel.ignoresMouseEvents = true
        panel.orderOut(nil)
        DispatchQueue.main.async {
            panel.contentView = nil
            panel.close()
        }
    }

    private func handleToolbarAction(_ action: CaptureToolbarAction) {
        switch action {
        case .selectTool(let tool):
            toggleTool(tool)
        case .selectColor(let color):
            activeColor = color
            activeTextField?.textColor = color
            if let selID = selectedAnnotationID,
               let idx = annotations.firstIndex(where: { $0.id == selID }),
               annotations[idx].tool == .sticker {
                annotations[idx].color = color
                needsDisplay = true
            }
        case .selectStrokeWidth(let w):
            activeLineWidth = w
        case .selectArrowStyle(let style):
            activeArrowStyle = style
        case .selectShapeDashed(let dashed):
            activeShapeDashed = dashed
        case .toggleSelectionShape:
            toggleSelectionShape()
        case .selectSticker(let kind):
            activeSticker = kind
        case .selectStickerSize(let size):
            let clamped = min(AnnotationItem.maxStickerSize, max(AnnotationItem.minStickerSize, size))
            activeStickerSize = clamped
            if let selID = selectedAnnotationID,
               let idx = annotations.firstIndex(where: { $0.id == selID }),
               annotations[idx].tool == .sticker {
                annotations[idx].stickerSize = clamped
                needsDisplay = true
            }
        case .selectStickerCategory:
            DispatchQueue.main.async { [weak self] in
                self?.positionToolbar()
            }
        case .importCustomSticker:
            importCustomStickerFromOverlay()
        case .undo:
            undoLastAnnotation()
        case .deleteSelected:
            deleteSelectedAnnotation()
        case .pin:
            executeAction(.pin)
        case .beautify:
            executeAction(.beautify)
        case .redact:
            executeAction(.redact)
        case .scroll:
            executeAction(.scroll)
        case .gif:
            executeAction(.gif)
        case .recordVideo:
            executeAction(.recordVideo)
        case .ocr:
            executeAction(.ocr)
        case .table:
            executeAction(.table)
        case .translate:
            executeAction(.translate)
        case .ai:
            executeAction(.ai)
        case .googleDrive:
            executeAction(.googleDrive)
        case .save:
            executeAction(.save)
        case .copy:
            executeAction(.copy)
        case .cancel:
            onFinish(.cancel)
        case .openBarcode(let code):
            onFinish(.barcodeDetected(code))
        }
    }

    private func importCustomStickerFromOverlay() {
        guard let win = window else { return }
        let prevLevel = win.level
        hideToolbar()
        win.level = .normal
        let panel = NSOpenPanel()
        panel.title = L10n.tr("Import Custom Stickers / Icons (Transparent PNG supported)")
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.png, .jpeg, .webP, .gif]
        let response = panel.runModal()
        win.level = prevLevel
        win.makeKeyAndOrderFront(nil)
        win.makeFirstResponder(self)

        if response == .OK {
            var lastAdded: CustomStickerItem?
            for url in panel.urls {
                if let item = StickerLibrary.shared.importCustomSticker(from: url) {
                    lastAdded = item
                }
            }
            if let added = lastAdded {
                let kind = StickerKind.customImage(added.filename)
                activeSticker = kind
                toolbarState.selectedSticker = kind
                toolbarState.stickerCategory = .custom
            }
        }
        positionToolbar()
        DispatchQueue.main.async { [weak self] in
            self?.positionToolbar()
        }
    }

    private func positionToolbar() {
        guard let rect = selectionRect,
              let parentWin = window,
              let (panel, host) = ensureToolbarPanel() else { return }

        let neededSpace: CGFloat = (activeTool == .sticker) ? 380 : 166
        let spaceBelow = bounds.height - rect.maxY
        let placeAbove = (spaceBelow < neededSpace) && (rect.minY >= neededSpace)
        if toolbarState.subBarOnTop != placeAbove {
            toolbarState.subBarOnTop = placeAbove
        }

        host.layoutSubtreeIfNeeded()
        let fitting = host.fittingSize
        var w = ceil(max(120, fitting.width))
        var h = ceil(max(92, fitting.height))

        let shadowPadX: CGFloat = 18
        let shadowPadY: CGFloat = 16

        var lx = rect.maxX - w + shadowPadX
        if lx < 4 { lx = rect.minX - shadowPadX }
        lx = min(max(2, lx), bounds.width - w - 2)

        var ly: CGFloat
        if placeAbove {
            // 锚定在选区正上方：主栏紧贴选区上缘，副抽屉向上展开不跳动
            ly = rect.minY - h + shadowPadY - 8
        } else if spaceBelow >= neededSpace || (spaceBelow >= 110 && activeTool != .sticker) {
            // 锚定在选区正下方：主栏紧贴选区下缘，副抽屉向下展开不跳动
            ly = rect.maxY - shadowPadY + 8
        } else {
            // 全屏或超大选区：优雅悬浮在选区底部内侧，副面板向上展开完整可见
            toolbarState.subBarOnTop = true
            host.layoutSubtreeIfNeeded()
            w = ceil(max(120, host.fittingSize.width))
            h = ceil(max(92, host.fittingSize.height))
            lx = min(max(2, rect.maxX - w + shadowPadX), bounds.width - w - 2)
            ly = max(4, min(rect.maxY, bounds.height - 4) - h - 4)
        }

        ly = min(max(2, ly), bounds.height - h - 2)

        // 严格整数像素对齐到目标屏幕 AppKit 坐标系，杜绝任何小数亚像素发虚
        let sf = display.screen.frame
        let screenRect = NSRect(
            x: floor(sf.minX + lx),
            y: floor(sf.maxY - (ly + h)),
            width: w,
            height: h
        )
        panel.setFrame(screenRect, display: true)
        if panel.parent !== parentWin {
            parentWin.addChildWindow(panel, ordered: .above)
        }
        panel.orderFront(nil)
    }

    private func toggleTool(_ tool: AnnotationTool) {
        commitPendingTextInput()
        activeTool = (activeTool == tool) ? .none : tool
        syncToolbarState()
        positionToolbar()
        DispatchQueue.main.async { [weak self] in
            self?.positionToolbar()
        }
    }

    private func updateToolbarAppearance() {
        syncToolbarState()
        positionToolbar()
        DispatchQueue.main.async { [weak self] in
            self?.positionToolbar()
        }
    }

    // MARK: - Final Retina Image Compositing

    private func renderFinalImage(for rect: CGRect) -> NSImage? {
        commitPendingTextInput()
        guard let baseImage = ScreenCaptureService.crop(
            cgImage: display.cgImage,
            flippedRect: rect,
            viewBounds: bounds,
            backingScale: display.backingScale
        ) else {
            return nil
        }

        let needsEllipseMask = (selectionShape == .ellipse)
        guard (!annotations.isEmpty || needsEllipseMask), let baseCG = ScreenCaptureService.cgImage(from: baseImage) else {
            return baseImage
        }

        let pw = baseCG.width
        let ph = baseCG.height
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: pw,
            height: ph,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return baseImage
        }

        // 清空透明底并在圆形选区时应用抗锯齿椭圆裁剪遮罩
        ctx.clear(CGRect(x: 0, y: 0, width: pw, height: ph))
        if needsEllipseMask {
            ctx.addEllipse(in: CGRect(x: 0, y: 0, width: pw, height: ph))
            ctx.clip()
        }

        ctx.draw(baseCG, in: CGRect(x: 0, y: 0, width: pw, height: ph))
        ctx.saveGState()
        ctx.translateBy(x: 0, y: CGFloat(ph))
        ctx.scaleBy(x: 1, y: -1)
        ctx.translateBy(x: -rect.minX * display.backingScale, y: -rect.minY * display.backingScale)
        for item in annotations {
            AnnotationRenderer.draw(
                item: item,
                in: ctx,
                sourceCGImage: display.cgImage,
                viewBounds: bounds,
                scale: display.backingScale
            )
        }
        ctx.restoreGState()

        guard let finalCG = ctx.makeImage() else { return baseImage }
        let logicalSize = NSSize(
            width: CGFloat(pw) / display.backingScale,
            height: CGFloat(ph) / display.backingScale
        )
        let out = NSImage(size: logicalSize)
        let rep = NSBitmapImageRep(cgImage: finalCG)
        rep.size = logicalSize
        out.addRepresentation(rep)
        return out
    }

    private func appKitScreenRect(for flippedRect: CGRect) -> CGRect {
        let screenFrame = display.screen.frame
        let ax = screenFrame.minX + flippedRect.minX
        let ay = screenFrame.maxY - flippedRect.maxY
        return CGRect(x: ax, y: ay, width: flippedRect.width, height: flippedRect.height)
    }

    private func executeAction(_ cmd: ToolbarCommand) {
        let targetRect = selectionRect ?? hoveredRegion?.rect
        guard let rect = targetRect, rect.width >= 4, rect.height >= 4 else {
            onFinish(.cancel)
            return
        }

        // 记住本次选区，方便下次按 Q 一键精准复用
        AppSettings.shared.rememberLastSelection(displayID: display.displayID, flippedRect: rect)

        if cmd == .scroll {
            guard let initialImage = renderFinalImage(for: rect),
                  let initialCG = ScreenCaptureService.cgImage(from: initialImage) else {
                onFinish(.cancel)
                return
            }
            onFinish(.scrollCapture(display, rect, initialCG))
            return
        }

        if cmd == .gif {
            onFinish(.recordGif(display, rect))
            return
        }

        if cmd == .recordVideo {
            onFinish(.recordVideo(display, rect))
            return
        }

        guard let image = renderFinalImage(for: rect) else {
            onFinish(.cancel)
            return
        }

        if AppSettings.shared.playCaptureSound {
            NSSound(named: NSSound.Name("Pop"))?.play()
        }

        switch cmd {
        case .copy:        onFinish(.copy(image))
        case .pin:         onFinish(.pin(image, appKitScreenRect(for: rect)))
        case .beautify:    onFinish(.beautify(image))
        case .redact:      onFinish(.redact(image))
        case .ocr:         onFinish(.ocr(image))
        case .table:       onFinish(.table(image))
        case .translate:   onFinish(.translate(image))
        case .ai:          onFinish(.aiVision(image))
        case .googleDrive: onFinish(.googleDrive(image))
        case .save:        onFinish(.saveLocal(image))
        case .scroll, .gif, .recordVideo: break
        case .cancel:      onFinish(.cancel)
        }
    }
}
