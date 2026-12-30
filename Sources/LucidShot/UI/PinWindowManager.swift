import Foundation
import AppKit
import LucidShotCore

struct PinActionCallbacks {
    let onBeautify: (NSImage) -> Void
    let onRedact: (NSImage) -> Void
    let onOCR: (NSImage) -> Void
    let onTable: (NSImage) -> Void
    let onTranslate: (NSImage) -> Void
    let onAI: (NSImage) -> Void
    let onGoogleDrive: (NSImage) -> Void
    let onSaveLocal: (NSImage) -> Void
}

@MainActor
final class PinWindowManager: ObservableObject {
    static let shared = PinWindowManager()

    @Published private(set) var pinCount: Int = 0
    private var panels: [PinPanel] = []
    var callbacks: PinActionCallbacks?

    private init() {}

    var hasExpandedPins: Bool {
        panels.contains(where: { !$0.isCollapsedToDot })
    }

    var hasCollapsedDots: Bool {
        panels.contains(where: { $0.isCollapsedToDot })
    }

    var hasClickThroughPins: Bool {
        panels.contains(where: { $0.isClickThrough })
    }

    func updateClickThroughHotKeyState() {
        HotKeyManager.shared.setGhostExitHotKeyEnabled(hasClickThroughPins)
    }

    func exitAllClickThrough() {
        for p in panels where p.isClickThrough {
            p.setClickThrough(false)
        }
        updateClickThroughHotKeyState()
        HUDToast.show(title: L10n.tr("Restored Interaction for All Pins"), icon: "hand.point.up.left.fill", accentColor: StudioTheme.nsAccent, duration: 2.0)
    }

    func pin(image: NSImage, at screenRect: CGRect? = nil) {
        let targetRect: CGRect
        if let rect = screenRect, rect.width >= 30, rect.height >= 30 {
            targetRect = rect
        } else {
            let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main
            let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
            let maxW = visible.width * 0.62
            let maxH = visible.height * 0.62
            let ratio = min(1.0, min(maxW / max(1, image.size.width), maxH / max(1, image.size.height)))
            let w = max(96, image.size.width * ratio)
            let h = max(72, image.size.height * ratio)
            let offset = CGFloat(panels.count % 7) * 26
            targetRect = CGRect(
                x: visible.midX - w / 2 + offset,
                y: visible.midY - h / 2 - offset,
                width: w,
                height: h
            )
        }

        let panel = PinPanel(
            image: image,
            initialRect: targetRect,
            callbacks: callbacks,
            onClosed: { [weak self] closed in
                self?.panels.removeAll(where: { $0 === closed })
                self?.pinCount = self?.panels.count ?? 0
                self?.updateClickThroughHotKeyState()
            }
        )
        panels.append(panel)
        pinCount = panels.count
        panel.makeKeyAndOrderFront(nil)
    }

    func collapseAllToDots() {
        for p in panels where !p.isCollapsedToDot {
            p.setCollapsed(true)
        }
    }

    /// 将所有置顶贴图缩成小点并整齐竖排停靠在屏幕右侧边缘（像灵感侧边停靠栏）
    func dockAllDotsToRightEdge() {
        guard !panels.isEmpty else { return }
        let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let dotD: CGFloat = 38
        let gap: CGFloat = 12
        let totalH = CGFloat(panels.count) * dotD + CGFloat(max(0, panels.count - 1)) * gap
        let topY = min(visible.maxY - 24, visible.midY + totalH / 2)
        let x = visible.maxX - dotD - 14

        for (idx, p) in panels.enumerated() {
            let y = max(visible.minY + 14, topY - dotD - CGFloat(idx) * (dotD + gap))
            p.collapseAndMoveDot(to: CGRect(x: x, y: y, width: dotD, height: dotD))
        }
    }

    /// 将所有置顶贴图展开并自动平铺对齐，互不重叠
    func tileAllPinsCleanly() {
        guard !panels.isEmpty else { return }
        let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        let count = panels.count
        let cols = max(1, Int(ceil(sqrt(Double(count)))))
        let rows = max(1, Int(ceil(Double(count) / Double(cols))))

        let outerPad: CGFloat = 24
        let gap: CGFloat = 16
        let cellW = (visible.width - outerPad * 2 - CGFloat(cols - 1) * gap) / CGFloat(cols)
        let cellH = (visible.height - outerPad * 2 - CGFloat(rows - 1) * gap) / CGFloat(rows)

        for (idx, p) in panels.enumerated() {
            let col = idx % cols
            let row = idx / cols
            let cellX = visible.minX + outerPad + CGFloat(col) * (cellW + gap)
            let cellTopY = visible.maxY - outerPad - CGFloat(row) * (cellH + gap)
            let cellRect = CGRect(x: cellX, y: cellTopY - cellH, width: cellW, height: cellH)
            p.expandAndFit(into: cellRect)
        }
    }

    func expandAllFromDots() {
        for p in panels where p.isCollapsedToDot {
            p.setCollapsed(false)
        }
    }

    func closeAllPins() {
        let copy = panels
        panels.removeAll()
        pinCount = 0
        for p in copy {
            p.closePin()
        }
    }
}

enum PinQuickAction {
    case collapseToggle, clickThrough, annotate, beautify, redact, ocr, table, translate, ai, googleDrive, copy, saveLocal, reset, close
}

final class PinPanel: NSPanel {
    private var pinImage: NSImage
    private let baseSize: NSSize
    private let imageAspectRatio: CGFloat
    private var currentScale: CGFloat = 1.0
    private var currentOpacity: CGFloat = 1.0
    private let callbacks: PinActionCallbacks?
    private let onClosed: (PinPanel) -> Void

    private(set) var isCollapsedToDot: Bool = false
    private(set) var isClickThrough: Bool = false
    private var preGhostOpacity: CGFloat = 1.0
    private var savedExpandedSize: NSSize
    private var isClosed = false

    private let dotDiameter: CGFloat = 38
    private let pinContentView: PinContentView

    init(
        image: NSImage,
        initialRect: CGRect,
        callbacks: PinActionCallbacks?,
        onClosed: @escaping (PinPanel) -> Void
    ) {
        self.pinImage = image
        self.baseSize = initialRect.size
        self.savedExpandedSize = initialRect.size
        self.imageAspectRatio = max(0.1, initialRect.width / max(1, initialRect.height))
        self.callbacks = callbacks
        self.onClosed = onClosed
        self.pinContentView = PinContentView(frame: CGRect(origin: .zero, size: initialRect.size), image: image)

        super.init(
            contentRect: initialRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        self.level = .floating
        self.appearance = NSApp.appearance
        self.isReleasedWhenClosed = false
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = true
        self.isMovableByWindowBackground = false
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        self.contentView = pinContentView

        pinContentView.onAction = { [weak self] action in
            self?.handleAction(action)
        }
        pinContentView.onScroll = { [weak self] event in
            self?.handleScroll(event)
        }
        pinContentView.onDoubleClick = { [weak self] modifiers in
            guard let self = self else { return }
            if modifiers.contains(.option) {
                self.setCollapsed(!self.isCollapsedToDot)
            } else if self.isCollapsedToDot {
                self.setCollapsed(false)
            } else {
                self.closePin()
            }
        }
        pinContentView.onDotClick = { [weak self] in
            self?.setCollapsed(false)
        }
        pinContentView.onResizeFrame = { [weak self] newRect in
            self?.applyResizedFrame(newRect)
        }
    }

    override var canBecomeKey: Bool { true }

    override func keyDown(with event: NSEvent) {
        let chars = event.charactersIgnoringModifiers?.lowercased() ?? ""
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)

        if event.keyCode == 53 { // Esc
            closePin()
            return
        }
        if chars == "m" || chars == " " {
            setCollapsed(!isCollapsedToDot)
            return
        }
        if chars == "x" {
            setClickThrough(!isClickThrough)
            return
        }
        if flags.contains(.command) && chars == "c" {
            handleAction(.copy)
            return
        }
        if flags.contains(.command) && chars == "w" {
            closePin()
            return
        }
        if chars == "0" && flags.contains(.command) {
            resetTransform()
            return
        }
        super.keyDown(with: event)
    }

    // MARK: - 一键缩成小点 / 丝滑展开

    func setCollapsed(_ collapse: Bool) {
        guard collapse != isCollapsedToDot else { return }
        isCollapsedToDot = collapse

        let screen = self.screen ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        if collapse {
            savedExpandedSize = frame.size
            // 锚定在贴图右上角（靠近收起按钮的位置，视觉最自然）
            let targetX = min(max(visible.minX + 8, frame.maxX - dotDiameter), visible.maxX - dotDiameter - 8)
            let targetY = min(max(visible.minY + 8, frame.maxY - dotDiameter), visible.maxY - dotDiameter - 8)
            let dotRect = CGRect(x: targetX, y: targetY, width: dotDiameter, height: dotDiameter)

            pinContentView.applyCollapsedAppearance(true, diameter: dotDiameter)
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.20
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                self.animator().setFrame(dotRect, display: true)
                self.animator().alphaValue = 1.0
            }
        } else {
            // 从当前小点位置平滑展开回上次尺寸，并智能保证完整落在屏幕可见区域内
            let w = max(72, savedExpandedSize.width)
            let h = max(56, savedExpandedSize.height)
            var x = frame.maxX - w
            var y = frame.maxY - h
            if x < visible.minX + 8 { x = frame.minX }
            if x + w > visible.maxX - 8 { x = max(visible.minX + 8, visible.maxX - w - 8) }
            if y < visible.minY + 8 { y = frame.minY }
            if y + h > visible.maxY - 8 { y = max(visible.minY + 8, visible.maxY - h - 8) }

            let expandedRect = CGRect(x: x, y: y, width: w, height: h)
            pinContentView.applyCollapsedAppearance(false, diameter: dotDiameter)
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.22
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                self.animator().setFrame(expandedRect, display: true)
                self.animator().alphaValue = currentOpacity
            }
        }
    }

    func collapseAndMoveDot(to dotRect: CGRect) {
        if isClickThrough {
            setClickThrough(false)
        }
        if !isCollapsedToDot {
            savedExpandedSize = frame.size
            isCollapsedToDot = true
            pinContentView.applyCollapsedAppearance(true, diameter: dotDiameter)
        }
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.24
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            self.animator().setFrame(dotRect, display: true)
            self.animator().alphaValue = 1.0
        }
    }

    func expandAndFit(into cellRect: CGRect) {
        if isClickThrough {
            setClickThrough(false)
        }
        if isCollapsedToDot {
            isCollapsedToDot = false
            pinContentView.applyCollapsedAppearance(false, diameter: dotDiameter)
        }
        let ratio = min(1.0, min(cellRect.width / max(1, baseSize.width), cellRect.height / max(1, baseSize.height)))
        let targetW = max(96, baseSize.width * ratio)
        let targetH = max(72, baseSize.height * ratio)
        let targetRect = CGRect(
            x: cellRect.midX - targetW / 2,
            y: cellRect.midY - targetH / 2,
            width: targetW,
            height: targetH
        )
        currentScale = targetW / max(1, baseSize.width)
        savedExpandedSize = targetRect.size
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.24
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            self.animator().setFrame(targetRect, display: true)
            self.animator().alphaValue = currentOpacity
        }
    }

    // MARK: - 边角直接拖拽调大小（保持原始比例）

    private func applyResizedFrame(_ rawRect: CGRect) {
        guard !isCollapsedToDot else { return }
        let minDim: CGFloat = 76
        let maxDim: CGFloat = 2400

        // 等比约束，确保截图永不变形
        var targetW = max(minDim, min(maxDim, rawRect.width))
        var targetH = targetW / imageAspectRatio
        if targetH < minDim {
            targetH = minDim
            targetW = targetH * imageAspectRatio
        } else if targetH > maxDim {
            targetH = maxDim
            targetW = targetH * imageAspectRatio
        }

        // 依据被拖动边自动保持对角锚点不动
        let newX = abs(rawRect.minX - frame.minX) > 0.5 ? (frame.maxX - targetW) : frame.minX
        let newY = abs(rawRect.minY - frame.minY) > 0.5 ? (frame.maxY - targetH) : frame.minY
        let clamped = CGRect(x: newX, y: newY, width: targetW, height: targetH)

        setFrame(clamped, display: true)
        currentScale = targetW / max(1, baseSize.width)
        savedExpandedSize = clamped.size
        pinContentView.showBadge("\(Int(round(targetW))) × \(Int(round(targetH))) · \(Int(round(currentScale * 100)))%")
    }

    private func handleScroll(_ event: NSEvent) {
        guard !isCollapsedToDot else { return }
        let delta = event.scrollingDeltaY
        guard abs(delta) > 0.05 else { return }

        if event.modifierFlags.contains(.option) {
            let step: CGFloat = event.hasPreciseScrollingDeltas ? delta * 0.004 : delta * 0.04
            currentOpacity = min(1.0, max(0.2, currentOpacity + step))
            alphaValue = currentOpacity
            pinContentView.showBadge(L10n.tr("Opacity {percent}%", ["percent": "\(Int(round(currentOpacity * 100)))"]))
        } else {
            let factor: CGFloat = event.hasPreciseScrollingDeltas ? (1.0 + delta * 0.005) : (1.0 + delta * 0.06)
            let newScale = min(4.0, max(0.2, currentScale * factor))
            guard abs(newScale - currentScale) > 0.001 else { return }
            currentScale = newScale

            let newW = max(76, baseSize.width * currentScale)
            let newH = max(56, baseSize.height * currentScale)
            let old = frame
            let newRect = CGRect(
                x: old.midX - newW / 2,
                y: old.midY - newH / 2,
                width: newW,
                height: newH
            )
            setFrame(newRect, display: true)
            savedExpandedSize = newRect.size
            pinContentView.showBadge("\(Int(round(currentScale * 100)))%")
        }
    }

    private func resetTransform() {
        if isCollapsedToDot {
            setCollapsed(false)
        }
        currentScale = 1.0
        currentOpacity = 1.0
        alphaValue = 1.0
        let old = frame
        let rect = CGRect(
            x: old.midX - baseSize.width / 2,
            y: old.midY - baseSize.height / 2,
            width: baseSize.width,
            height: baseSize.height
        )
        setFrame(rect, display: true)
        savedExpandedSize = rect.size
        pinContentView.showBadge("100%")
    }

    // MARK: - 鼠标穿透模式（Ghost Mode，对照抄数据/临摹神器）

    func setClickThrough(_ enabled: Bool) {
        guard enabled != isClickThrough else { return }
        if enabled && isCollapsedToDot {
            setCollapsed(false)
        }
        isClickThrough = enabled
        ignoresMouseEvents = enabled
        if enabled {
            preGhostOpacity = currentOpacity
            if currentOpacity > 0.72 {
                currentOpacity = 0.52
                alphaValue = currentOpacity
            }
            pinContentView.applyClickThroughAppearance(true)
            HUDToast.show(
                title: L10n.tr("Click-Through Mode Enabled"),
                subtitle: L10n.tr("Clicks pass through to windows below · Press ⌥⇧X or use the menu bar to restore"),
                icon: "cursorarrow.rays",
                accentColor: StudioTheme.nsAccent,
                duration: 3.6
            )
        } else {
            currentOpacity = preGhostOpacity
            alphaValue = currentOpacity
            pinContentView.applyClickThroughAppearance(false)
        }
        PinWindowManager.shared.updateClickThroughHotKeyState()
    }

    func updateImage(_ newImage: NSImage) {
        pinImage = newImage
        pinContentView.updateImage(newImage)
        pinContentView.showBadge(L10n.tr("Annotations Applied"))
    }

    private func handleAction(_ action: PinQuickAction) {
        switch action {
        case .collapseToggle:
            setCollapsed(!isCollapsedToDot)
        case .clickThrough:
            setClickThrough(!isClickThrough)
        case .annotate:
            PinAnnotationWindowController.show(
                image: pinImage,
                onApplyToPin: { [weak self] edited in
                    self?.updateImage(edited)
                },
                onGoogleDrive: { [weak self] edited in
                    self?.callbacks?.onGoogleDrive(edited)
                }
            )
        case .beautify:
            callbacks?.onBeautify(pinImage)
        case .redact:
            callbacks?.onRedact(pinImage)
        case .ocr:
            callbacks?.onOCR(pinImage)
        case .table:
            callbacks?.onTable(pinImage)
        case .translate:
            callbacks?.onTranslate(pinImage)
        case .ai:
            callbacks?.onAI(pinImage)
        case .googleDrive:
            callbacks?.onGoogleDrive(pinImage)
        case .copy:
            ScreenCaptureService.copyToPasteboard(pinImage)
            pinContentView.showBadge(L10n.tr("Copied"))
        case .saveLocal:
            callbacks?.onSaveLocal(pinImage)
        case .reset:
            resetTransform()
        case .close:
            closePin()
        }
    }

    func closePin() {
        guard !isClosed else { return }
        isClosed = true
        orderOut(nil)
        DispatchQueue.main.async { [self] in
            self.close()
            self.onClosed(self)
        }
    }
}

// MARK: - Pin Content View（支持边角拖拽缩放 + 小点态渲染 + 悬浮操作栏）

private final class PinContentView: NSView {
    private enum EdgeZone {
        case none, topLeft, topRight, bottomLeft, bottomRight, left, right, top, bottom
    }

    private let imageView: NSImageView
    private let hoverBar: NSVisualEffectView
    private let quickCollapseBtn: NSButton
    private let resizeGripView: NSView
    private let badgeLabel: NSTextField
    private var trackingAreaRef: NSTrackingArea?
    private var badgeTimer: Timer?

    private var isCollapsed: Bool = false
    private var activeResizeZone: EdgeZone = .none
    private var dragStartScreenPoint: NSPoint = .zero
    private var dragStartWindowFrame: NSRect = .zero
    private var dotMouseDownScreenPoint: NSPoint = .zero
    private var dotDidDrag: Bool = false

    var onAction: ((PinQuickAction) -> Void)?
    var onScroll: ((NSEvent) -> Void)?
    var onDoubleClick: ((NSEvent.ModifierFlags) -> Void)?
    var onDotClick: (() -> Void)?
    var onResizeFrame: ((CGRect) -> Void)?

    private var isTransparentShapeImage: Bool = false

    init(frame: NSRect, image: NSImage) {
        self.imageView = NSImageView(frame: frame)
        self.hoverBar = NSVisualEffectView()
        self.quickCollapseBtn = NSButton()
        self.resizeGripView = NSView()
        self.badgeLabel = NSTextField(labelWithString: "")
        super.init(frame: frame)

        self.isTransparentShapeImage = Self.detectTransparentCorners(in: image)
        wantsLayer = true
        layer?.cornerRadius = isTransparentShapeImage ? 0 : 8
        layer?.masksToBounds = true
        layer?.borderWidth = isTransparentShapeImage ? 0 : 1.2
        layer?.borderColor = StudioTheme.nsBorderSubtle.cgColor

        imageView.image = image
        imageView.imageScaling = .scaleAxesIndependently
        imageView.autoresizingMask = [.width, .height]
        addSubview(imageView)

        setupQuickCollapseCornerButton()
        setupResizeGripIndicator()
        setupHoverBar()
        setupBadge()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        badgeTimer?.invalidate()
    }

    func updateImage(_ img: NSImage) {
        imageView.image = img
        isTransparentShapeImage = Self.detectTransparentCorners(in: img)
        if !isCollapsed {
            layer?.cornerRadius = isTransparentShapeImage ? 0 : 8
            layer?.borderWidth = isTransparentShapeImage ? 0 : 1.2
        }
    }

    private static func detectTransparentCorners(in image: NSImage) -> Bool {
        guard let cg = ScreenCaptureService.cgImage(from: image),
              cg.width >= 4, cg.height >= 4 else { return false }
        let alphaInfo = cg.alphaInfo
        guard alphaInfo != .none && alphaInfo != .noneSkipFirst && alphaInfo != .noneSkipLast else { return false }
        var pixel: [UInt8] = [0, 0, 0, 0]
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let cornerCG = cg.cropping(to: CGRect(x: 0, y: 0, width: 1, height: 1)),
              let ctx = CGContext(
                data: &pixel,
                width: 1,
                height: 1,
                bitsPerComponent: 8,
                bytesPerRow: 4,
                space: cs,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else { return false }
        ctx.draw(cornerCG, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        // 圆形/椭圆透明裁剪时，外接矩形四角像素完全透明
        return pixel[3] < 8
    }

    func applyClickThroughAppearance(_ ghost: Bool) {
        if ghost {
            hoverBar.alphaValue = 0
            quickCollapseBtn.alphaValue = 0
            resizeGripView.alphaValue = 0
            layer?.borderWidth = 1.6
            layer?.borderColor = StudioTheme.nsAccent.withAlphaComponent(0.75).cgColor
        } else {
            layer?.borderWidth = isTransparentShapeImage ? 0 : 1.2
            layer?.borderColor = StudioTheme.nsBorderSubtle.cgColor
        }
    }

    func applyCollapsedAppearance(_ collapsed: Bool, diameter: CGFloat) {
        isCollapsed = collapsed
        if collapsed {
            hoverBar.alphaValue = 0
            hoverBar.isHidden = true
            quickCollapseBtn.alphaValue = 0
            quickCollapseBtn.isHidden = true
            resizeGripView.alphaValue = 0
            badgeLabel.alphaValue = 0

            imageView.imageScaling = .scaleProportionallyUpOrDown
            layer?.cornerRadius = diameter / 2
            layer?.borderWidth = 2.2
            layer?.borderColor = StudioTheme.nsAccent.cgColor
            toolTip = L10n.tr("Click to expand · Drag to move · Right-click for more")
        } else {
            hoverBar.isHidden = false
            quickCollapseBtn.isHidden = false
            imageView.imageScaling = .scaleAxesIndependently
            layer?.cornerRadius = isTransparentShapeImage ? 0 : 8
            layer?.borderWidth = isTransparentShapeImage ? 0 : 1.2
            layer?.borderColor = StudioTheme.nsBorderSubtle.cgColor
            toolTip = nil
        }
    }

    private func setupQuickCollapseCornerButton() {
        quickCollapseBtn.isBordered = false
        quickCollapseBtn.image = NSImage(systemSymbolName: "minus.circle.fill", accessibilityDescription: L10n.tr("Collapse to Dot"))
        quickCollapseBtn.contentTintColor = StudioTheme.nsInkPrimary
        quickCollapseBtn.toolTip = L10n.tr("Collapse to Dot (M)")
        quickCollapseBtn.target = self
        quickCollapseBtn.action = #selector(actCollapseToggle)
        quickCollapseBtn.wantsLayer = true
        quickCollapseBtn.layer?.backgroundColor = StudioTheme.nsSurfaceHUD.cgColor
        quickCollapseBtn.layer?.cornerRadius = 11
        quickCollapseBtn.layer?.borderWidth = 0.8
        quickCollapseBtn.layer?.borderColor = StudioTheme.nsBorderSubtle.cgColor
        quickCollapseBtn.alphaValue = 0
        quickCollapseBtn.translatesAutoresizingMaskIntoConstraints = false
        addSubview(quickCollapseBtn)
        NSLayoutConstraint.activate([
            quickCollapseBtn.topAnchor.constraint(equalTo: topAnchor, constant: 7),
            quickCollapseBtn.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -7),
            quickCollapseBtn.widthAnchor.constraint(equalToConstant: 22),
            quickCollapseBtn.heightAnchor.constraint(equalToConstant: 22)
        ])
    }

    private func setupResizeGripIndicator() {
        resizeGripView.wantsLayer = true
        resizeGripView.layer?.backgroundColor = NSColor.clear.cgColor
        resizeGripView.alphaValue = 0
        resizeGripView.translatesAutoresizingMaskIntoConstraints = false

        let gripIcon = NSImageView()
        gripIcon.image = NSImage(systemSymbolName: "arrow.up.left.and.arrow.down.right", accessibilityDescription: L10n.tr("Drag to resize"))
        gripIcon.contentTintColor = StudioTheme.nsInkPrimary
        gripIcon.translatesAutoresizingMaskIntoConstraints = false
        resizeGripView.addSubview(gripIcon)
        resizeGripView.layer?.backgroundColor = StudioTheme.nsSurfaceHUD.cgColor
        resizeGripView.layer?.cornerRadius = 6
        resizeGripView.layer?.borderWidth = 0.8
        resizeGripView.layer?.borderColor = StudioTheme.nsBorderSubtle.cgColor

        addSubview(resizeGripView)
        NSLayoutConstraint.activate([
            resizeGripView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            resizeGripView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -6),
            resizeGripView.widthAnchor.constraint(equalToConstant: 20),
            resizeGripView.heightAnchor.constraint(equalToConstant: 20),
            gripIcon.centerXAnchor.constraint(equalTo: resizeGripView.centerXAnchor),
            gripIcon.centerYAnchor.constraint(equalTo: resizeGripView.centerYAnchor),
            gripIcon.widthAnchor.constraint(equalToConstant: 11),
            gripIcon.heightAnchor.constraint(equalToConstant: 11)
        ])
    }

    private func setupHoverBar() {
        hoverBar.material = .popover
        hoverBar.blendingMode = .withinWindow
        hoverBar.state = .active
        hoverBar.appearance = NSApp.appearance
        hoverBar.wantsLayer = true
        hoverBar.layer?.cornerRadius = 9
        hoverBar.layer?.borderWidth = 0.8
        hoverBar.layer?.borderColor = StudioTheme.nsBorderSubtle.cgColor
        hoverBar.alphaValue = 0
        hoverBar.translatesAutoresizingMaskIntoConstraints = false

        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.spacing = 2
        stack.edgeInsets = NSEdgeInsets(top: 4, left: 6, bottom: 4, right: 6)
        stack.translatesAutoresizingMaskIntoConstraints = false
        hoverBar.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: hoverBar.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: hoverBar.trailingAnchor),
            stack.topAnchor.constraint(equalTo: hoverBar.topAnchor),
            stack.bottomAnchor.constraint(equalTo: hoverBar.bottomAnchor)
        ])

        stack.addArrangedSubview(miniBtn("arrow.down.right.and.arrow.up.left", tip: L10n.tr("Collapse to Dot (M)"), sel: #selector(actCollapseToggle)))
        stack.addArrangedSubview(miniBtn("cursorarrow.rays", tip: L10n.tr("Click-Through Mode (X)"), sel: #selector(actClickThrough)))
        stack.addArrangedSubview(miniBtn("pencil.tip.crop.circle", tip: L10n.tr("Annotate (Text / Steps / Redact)"), sel: #selector(actAnnotate)))
        stack.addArrangedSubview(miniBtn("doc.text.viewfinder", tip: L10n.tr("Extract Text (OCR)"), sel: #selector(actOCR)))
        stack.addArrangedSubview(miniBtn("character.bubble", tip: L10n.tr("Translate Image"), sel: #selector(actTranslate)))
        stack.addArrangedSubview(miniBtn("sparkles", tip: L10n.tr("AI Vision Q&A"), sel: #selector(actAI)))
        stack.addArrangedSubview(miniBtn("externaldrive.badge.icloud", tip: L10n.tr("Save to Drive"), sel: #selector(actDrive)))
        stack.addArrangedSubview(miniBtn("doc.on.doc", tip: L10n.tr("Copy Image (⌘C)"), sel: #selector(actCopy)))
        stack.addArrangedSubview(miniBtn("xmark", tip: L10n.tr("Close Pin (Esc)"), sel: #selector(actClose)))

        addSubview(hoverBar)
        NSLayoutConstraint.activate([
            hoverBar.centerXAnchor.constraint(equalTo: centerXAnchor),
            hoverBar.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8)
        ])
    }

    private func miniBtn(_ symbol: String, tip: String, sel: Selector) -> NSButton {
        let b = NSButton()
        b.isBordered = false
        b.image = NSImage(systemSymbolName: symbol, accessibilityDescription: tip)
        b.contentTintColor = StudioTheme.nsInkPrimary
        b.toolTip = tip
        b.target = self
        b.action = sel
        b.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            b.widthAnchor.constraint(equalToConstant: 24),
            b.heightAnchor.constraint(equalToConstant: 24)
        ])
        return b
    }

    private func setupBadge() {
        badgeLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .semibold)
        badgeLabel.textColor = StudioTheme.nsInkPrimary
        badgeLabel.alignment = .center
        badgeLabel.wantsLayer = true
        badgeLabel.layer?.backgroundColor = StudioTheme.nsSurfaceHUD.cgColor
        badgeLabel.layer?.cornerRadius = 6
        badgeLabel.layer?.borderWidth = 0.8
        badgeLabel.layer?.borderColor = StudioTheme.nsBorderSubtle.cgColor
        badgeLabel.alphaValue = 0
        badgeLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(badgeLabel)
        NSLayoutConstraint.activate([
            badgeLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            badgeLabel.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            badgeLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 64),
            badgeLabel.heightAnchor.constraint(equalToConstant: 22)
        ])
    }

    func showBadge(_ text: String) {
        guard !isCollapsed else { return }
        badgeLabel.stringValue = "  \(text)  "
        badgeLabel.alphaValue = 1
        badgeTimer?.invalidate()
        badgeTimer = Timer.scheduledTimer(withTimeInterval: 1.1, repeats: false) { [weak self] _ in
            DispatchQueue.main.async {
                NSAnimationContext.runAnimationGroup { ctx in
                    ctx.duration = 0.2
                    self?.badgeLabel.animator().alphaValue = 0
                }
            }
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = trackingAreaRef {
            removeTrackingArea(existing)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.activeAlways, .mouseEnteredAndExited, .mouseMoved, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingAreaRef = area
    }

    private func detectEdgeZone(at pt: NSPoint) -> EdgeZone {
        guard !isCollapsed else { return .none }
        let m: CGFloat = 12
        let nearL = pt.x <= m
        let nearR = pt.x >= bounds.width - m
        let nearB = pt.y <= m
        let nearT = pt.y >= bounds.height - m

        if nearL && nearT { return .topLeft }
        if nearR && nearT { return .topRight }
        if nearL && nearB { return .bottomLeft }
        if nearR && nearB { return .bottomRight }
        if nearL { return .left }
        if nearR { return .right }
        if nearT { return .top }
        if nearB { return .bottom }
        return .none
    }

    private func updateCursor(for zone: EdgeZone) {
        switch zone {
        case .left, .right:
            NSCursor.resizeLeftRight.set()
        case .top, .bottom:
            NSCursor.resizeUpDown.set()
        case .topLeft, .topRight, .bottomLeft, .bottomRight:
            NSCursor.crosshair.set()
        case .none:
            if isCollapsed {
                NSCursor.pointingHand.set()
            } else {
                NSCursor.openHand.set()
            }
        }
    }

    override func mouseMoved(with event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        if !isCollapsed && (hoverBar.frame.contains(pt) || quickCollapseBtn.frame.contains(pt)) {
            NSCursor.arrow.set()
            return
        }
        updateCursor(for: detectEdgeZone(at: pt))
    }

    override func mouseEntered(with event: NSEvent) {
        if isCollapsed {
            layer?.borderColor = NSColor(srgbRed: 0.35, green: 0.65, blue: 1.0, alpha: 1.0).cgColor
            NSCursor.pointingHand.set()
            return
        }
        layer?.borderColor = StudioTheme.nsAccent.withAlphaComponent(0.9).cgColor
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.16
            quickCollapseBtn.animator().alphaValue = 1
            resizeGripView.animator().alphaValue = 0.92
            hoverBar.animator().alphaValue = bounds.width >= 256 ? 1 : 0
        }
    }

    override func mouseExited(with event: NSEvent) {
        NSCursor.arrow.set()
        if isCollapsed {
            layer?.borderColor = StudioTheme.nsAccent.cgColor
            return
        }
        layer?.borderColor = StudioTheme.nsBorderSubtle.cgColor
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            quickCollapseBtn.animator().alphaValue = 0
            resizeGripView.animator().alphaValue = 0
            hoverBar.animator().alphaValue = 0
        }
    }

    override func mouseDown(with event: NSEvent) {
        guard let win = window else { return }

        if isCollapsed {
            dotMouseDownScreenPoint = NSEvent.mouseLocation
            dragStartWindowFrame = win.frame
            dotDidDrag = false
            return
        }

        if event.clickCount == 2 {
            onDoubleClick?(event.modifierFlags)
            return
        }

        let pt = convert(event.locationInWindow, from: nil)
        // 右下角缩放抓手区域也支持直接拉大缩小
        let zone: EdgeZone = resizeGripView.frame.insetBy(dx: -4, dy: -4).contains(pt)
            ? .bottomRight
            : detectEdgeZone(at: pt)

        if zone != .none {
            activeResizeZone = zone
            dragStartScreenPoint = NSEvent.mouseLocation
            dragStartWindowFrame = win.frame
            return
        }

        activeResizeZone = .none
        win.performDrag(with: event)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let win = window else { return }
        let cur = NSEvent.mouseLocation

        if isCollapsed {
            let dx = cur.x - dotMouseDownScreenPoint.x
            let dy = cur.y - dotMouseDownScreenPoint.y
            if hypot(dx, dy) >= 4 {
                dotDidDrag = true
                let newOrigin = NSPoint(x: dragStartWindowFrame.minX + dx, y: dragStartWindowFrame.minY + dy)
                win.setFrameOrigin(newOrigin)
            }
            return
        }

        guard activeResizeZone != .none else { return }
        let dx = cur.x - dragStartScreenPoint.x
        let dy = cur.y - dragStartScreenPoint.y
        var f = dragStartWindowFrame

        switch activeResizeZone {
        case .right:
            f.size.width += dx
        case .left:
            f.origin.x += dx
            f.size.width -= dx
        case .top:
            f.size.height += dy
            f.size.width = dragStartWindowFrame.width * (f.size.height / max(1, dragStartWindowFrame.height))
        case .bottom:
            f.origin.y += dy
            f.size.height -= dy
            f.size.width = dragStartWindowFrame.width * (f.size.height / max(1, dragStartWindowFrame.height))
        case .bottomRight:
            f.size.width += dx
            f.origin.y += dy
            f.size.height -= dy
        case .topRight:
            f.size.width += dx
            f.size.height += dy
        case .bottomLeft:
            f.origin.x += dx
            f.size.width -= dx
            f.origin.y += dy
            f.size.height -= dy
        case .topLeft:
            f.origin.x += dx
            f.size.width -= dx
            f.size.height += dy
        case .none:
            break
        }

        onResizeFrame?(f)
    }

    override func mouseUp(with event: NSEvent) {
        if isCollapsed {
            if !dotDidDrag {
                onDotClick?()
            }
            dotDidDrag = false
            return
        }
        activeResizeZone = .none
    }

    override func scrollWheel(with event: NSEvent) {
        onScroll?(event)
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        if isCollapsed {
            menu.addItem(withTitle: L10n.tr("Expand Pin"), action: #selector(actCollapseToggle), keyEquivalent: "")
            menu.addItem(.separator())
            menu.addItem(withTitle: L10n.tr("Copy Original"), action: #selector(actCopy), keyEquivalent: "")
            menu.addItem(withTitle: L10n.tr("Save to Google Drive"), action: #selector(actDrive), keyEquivalent: "")
            menu.addItem(.separator())
            menu.addItem(withTitle: L10n.tr("Close Pin"), action: #selector(actClose), keyEquivalent: "")
        } else {
            menu.addItem(withTitle: L10n.tr("Collapse to Dot (M)"), action: #selector(actCollapseToggle), keyEquivalent: "")
            menu.addItem(withTitle: L10n.tr("Enable Click-Through Mode (X)"), action: #selector(actClickThrough), keyEquivalent: "")
            menu.addItem(withTitle: L10n.tr("Annotate (Highlighter / Steps / Text / Blur)"), action: #selector(actAnnotate), keyEquivalent: "")
            menu.addItem(withTitle: L10n.tr("Beautify (Corners / Shadow / Backdrop)"), action: #selector(actBeautify), keyEquivalent: "")
            menu.addItem(withTitle: L10n.tr("Auto-Redact Sensitive Info"), action: #selector(actRedact), keyEquivalent: "")
            menu.addItem(.separator())
            menu.addItem(withTitle: L10n.tr("OCR Text & QR Scan"), action: #selector(actOCR), keyEquivalent: "")
            menu.addItem(withTitle: L10n.tr("Extract Table (Excel / CSV)"), action: #selector(actTable), keyEquivalent: "")
            menu.addItem(withTitle: L10n.tr("Translate Image"), action: #selector(actTranslate), keyEquivalent: "")
            menu.addItem(withTitle: L10n.tr("Ask AI"), action: #selector(actAI), keyEquivalent: "")
            menu.addItem(.separator())
            menu.addItem(withTitle: L10n.tr("Save to Google Drive"), action: #selector(actDrive), keyEquivalent: "")
            menu.addItem(withTitle: L10n.tr("Copy Image"), action: #selector(actCopy), keyEquivalent: "")
            menu.addItem(withTitle: L10n.tr("Save Locally…"), action: #selector(actSave), keyEquivalent: "")
            menu.addItem(.separator())
            menu.addItem(withTitle: L10n.tr("Reset 100% & Opaque"), action: #selector(actReset), keyEquivalent: "")
            menu.addItem(withTitle: L10n.tr("Close Pin"), action: #selector(actClose), keyEquivalent: "")
        }
        for item in menu.items {
            item.target = self
        }
        return menu
    }

    @objc private func actCollapseToggle() { onAction?(.collapseToggle) }
    @objc private func actClickThrough() { onAction?(.clickThrough) }
    @objc private func actAnnotate() { onAction?(.annotate) }
    @objc private func actBeautify() { onAction?(.beautify) }
    @objc private func actRedact() { onAction?(.redact) }
    @objc private func actOCR() { onAction?(.ocr) }
    @objc private func actTable() { onAction?(.table) }
    @objc private func actTranslate() { onAction?(.translate) }
    @objc private func actAI() { onAction?(.ai) }
    @objc private func actDrive() { onAction?(.googleDrive) }
    @objc private func actCopy() { onAction?(.copy) }
    @objc private func actSave() { onAction?(.saveLocal) }
    @objc private func actReset() { onAction?(.reset) }
    @objc private func actClose() { onAction?(.close) }
}
