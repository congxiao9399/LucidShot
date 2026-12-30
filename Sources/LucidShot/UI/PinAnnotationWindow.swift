import Foundation
import AppKit
import SwiftUI
import UniformTypeIdentifiers
import LucidShotCore

/// 贴图二次标注编辑器（支持矩形 / 箭头 / 画笔 / 荧光笔 / 序号 / 文字 / 表情包贴纸 / 马赛克 / 高斯模糊 / 撤销）
@MainActor
final class PinAnnotationWindowController {
    static func show(
        image: NSImage,
        onApplyToPin: @escaping (NSImage) -> Void,
        onGoogleDrive: @escaping (NSImage) -> Void
    ) {
        let screenVisible = (NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900))
        let maxW = screenVisible.width * 0.72
        let maxH = screenVisible.height * 0.72
        let ratio = min(1.0, min(maxW / max(1, image.size.width), (maxH - 64) / max(1, image.size.height)))
        let canvasW = max(480, min(maxW, image.size.width * ratio))
        let canvasH = max(300, min(maxH - 64, image.size.height * ratio))

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: max(680, canvasW + 32), height: canvasH + 92),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.tr("LucidShot · Pin Annotation")
        StudioWindowChrome.apply(to: window, floating: true)
        window.center()

        let editorView = PinAnnotationEditorContainer(
            frame: window.contentView?.bounds ?? NSRect(x: 0, y: 0, width: 720, height: 480),
            image: image,
            onApply: { [weak window] edited in
                onApplyToPin(edited)
                window?.orderOut(nil)
                window?.close()
            },
            onCopy: { edited in
                ScreenCaptureService.copyToPasteboard(edited)
                HUDToast.show(title: L10n.tr("Annotated Image Copied"), icon: "doc.on.doc.fill", accentColor: StudioTheme.nsAccent)
            },
            onGoogleDrive: { edited in
                onGoogleDrive(edited)
            }
        )
        window.contentView = editorView

        WindowLifecycleRegistry.shared.register(window) {
            AnnotationRenderer.clearCaches()
        }

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(editorView.canvas)
    }
}

private final class PinAnnotationEditorContainer: NSView {
    let canvas: PinAnnotationCanvasView
    private var toolButtons: [AnnotationTool: NSButton] = [:]
    private var colorDots: [NSButton] = []
    private let stickerState = PinStickerPickerState()
    private var stickerPopover: NSPopover?
    private let arrowStyleState = PinArrowStyleState()
    private var arrowStylePopover: NSPopover?
    private let palette: [NSColor] = [
        NSColor(srgbRed: 0.90, green: 0.16, blue: 0.30, alpha: 1),
        NSColor(srgbRed: 0.92, green: 0.54, blue: 0.06, alpha: 1),
        NSColor(srgbRed: 0.04, green: 0.65, blue: 0.42, alpha: 1),
        StudioTheme.nsAccent,
        StudioTheme.nsInkPrimary
    ]

    private let onApply: (NSImage) -> Void
    private let onCopy: (NSImage) -> Void
    private let onGoogleDrive: (NSImage) -> Void

    init(
        frame: NSRect,
        image: NSImage,
        onApply: @escaping (NSImage) -> Void,
        onCopy: @escaping (NSImage) -> Void,
        onGoogleDrive: @escaping (NSImage) -> Void
    ) {
        self.onApply = onApply
        self.onCopy = onCopy
        self.onGoogleDrive = onGoogleDrive
        self.canvas = PinAnnotationCanvasView(image: image)
        super.init(frame: frame)

        wantsLayer = true
        layer?.backgroundColor = StudioTheme.nsSurfaceCanvas.cgColor

        setupLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupLayout() {
        let topBar = NSView()
        topBar.wantsLayer = true
        topBar.layer?.backgroundColor = StudioTheme.nsSurfaceSidebar.cgColor
        topBar.translatesAutoresizingMaskIntoConstraints = false
        addSubview(topBar)

        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.spacing = 6
        stack.edgeInsets = NSEdgeInsets(top: 8, left: 14, bottom: 8, right: 14)
        stack.translatesAutoresizingMaskIntoConstraints = false
        topBar.addSubview(stack)

        let tools: [(AnnotationTool, String, String)] = [
            (.select, "cursorarrow", L10n.tr("Select / Move / Delete (D)")),
            (.rectangle, "rectangle", L10n.tr("Rectangle (Hold Shift for Square) (R)")),
            (.ellipse, "circle", L10n.tr("Ellipse (Hold Shift for Circle) (C)")),
            (.arrow, "arrow.up.right", L10n.tr("Arrow (Click for 5 Styles) (V)")),
            (.brush, "scribble.variable", L10n.tr("Brush (B)")),
            (.highlighter, "highlighter", L10n.tr("Highlighter (H)")),
            (.stepNumber, "1.circle.fill", L10n.tr("Step Numbers ①②③ (N)")),
            (.text, "character.cursor.ibeam", L10n.tr("Text Annotation (T)")),
            (.sticker, "face.smiling", L10n.tr("Emoji / Icon Stickers (K)")),
            (.mosaic, "checkerboard.rectangle", L10n.tr("Pixel Mosaic (M)")),
            (.blur, "drop.halffull", L10n.tr("Gaussian Blur (F)"))
        ]

        for (tool, sym, tip) in tools {
            let btn = NSButton()
            btn.isBordered = false
            btn.image = NSImage(systemSymbolName: sym, accessibilityDescription: tip)
            btn.contentTintColor = StudioTheme.nsInkPrimary
            btn.toolTip = tip
            btn.target = self
            btn.action = #selector(onSelectTool(_:))
            btn.tag = tools.firstIndex(where: { $0.0 == tool }) ?? 0
            btn.wantsLayer = true
            btn.layer?.cornerRadius = 6
            btn.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                btn.widthAnchor.constraint(equalToConstant: 30),
                btn.heightAnchor.constraint(equalToConstant: 28)
            ])
            toolButtons[tool] = btn
            stack.addArrangedSubview(btn)
        }

        let undoBtn = NSButton()
        undoBtn.isBordered = false
        undoBtn.image = NSImage(systemSymbolName: "arrow.uturn.backward", accessibilityDescription: L10n.tr("Undo"))
        undoBtn.contentTintColor = StudioTheme.nsInkPrimary
        undoBtn.toolTip = L10n.tr("Undo (⌘Z)")
        undoBtn.target = self
        undoBtn.action = #selector(onUndo)
        undoBtn.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            undoBtn.widthAnchor.constraint(equalToConstant: 28),
            undoBtn.heightAnchor.constraint(equalToConstant: 28)
        ])
        stack.addArrangedSubview(undoBtn)

        // 颜色点
        let colorStack = NSStackView()
        colorStack.orientation = .horizontal
        colorStack.spacing = 5
        for (idx, c) in palette.enumerated() {
            let d = NSButton()
            d.isBordered = false
            d.title = ""
            d.tag = idx
            d.target = self
            d.action = #selector(onColor(_:))
            d.wantsLayer = true
            d.layer?.cornerRadius = 7
            d.layer?.backgroundColor = c.cgColor
            d.layer?.borderWidth = idx == 0 ? 2 : 1
            d.layer?.borderColor = NSColor.white.withAlphaComponent(idx == 0 ? 0.95 : 0.35).cgColor
            d.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                d.widthAnchor.constraint(equalToConstant: 14),
                d.heightAnchor.constraint(equalToConstant: 14)
            ])
            colorDots.append(d)
            colorStack.addArrangedSubview(d)
        }
        stack.addArrangedSubview(colorStack)

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        stack.addArrangedSubview(spacer)

        stack.addArrangedSubview(makeActionBtn(L10n.tr("Copy"), primary: false, sel: #selector(onCopyClick)))
        stack.addArrangedSubview(makeActionBtn(L10n.tr("Save to Drive"), primary: false, sel: #selector(onDriveClick)))
        stack.addArrangedSubview(makeActionBtn(L10n.tr("Apply to Pin"), primary: true, sel: #selector(onApplyClick)))

        canvas.translatesAutoresizingMaskIntoConstraints = false
        addSubview(canvas)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: topAnchor),
            topBar.leadingAnchor.constraint(equalTo: leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 46),

            stack.leadingAnchor.constraint(equalTo: topBar.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: topBar.trailingAnchor),
            stack.topAnchor.constraint(equalTo: topBar.topAnchor),
            stack.bottomAnchor.constraint(equalTo: topBar.bottomAnchor),

            canvas.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 16),
            canvas.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
            canvas.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            canvas.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16)
        ])

        canvas.activeTool = .arrow
        canvas.onStickerSizeSynced = { [weak self] sz in
            self?.stickerState.stickerSize = sz
        }
        updateToolSelectionUI()
    }

    private func makeActionBtn(_ title: String, primary: Bool, sel: Selector) -> NSButton {
        let btn = NSButton()
        btn.isBordered = false
        btn.attributedTitle = NSAttributedString(
            string: " \(title) ",
            attributes: [
                .foregroundColor: primary ? NSColor.white : StudioTheme.nsInkPrimary,
                .font: NSFont.systemFont(ofSize: 12, weight: .medium)
            ]
        )
        btn.target = self
        btn.action = sel
        btn.wantsLayer = true
        btn.layer?.cornerRadius = 7
        btn.layer?.backgroundColor = (primary ? StudioTheme.nsAccent : NSColor.white).cgColor
        btn.layer?.borderWidth = primary ? 0 : 0.8
        btn.layer?.borderColor = StudioTheme.nsBorderSubtle.cgColor
        btn.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            btn.heightAnchor.constraint(equalToConstant: 28),
            btn.widthAnchor.constraint(greaterThanOrEqualToConstant: primary ? 86 : 56)
        ])
        return btn
    }

    private func updateToolSelectionUI() {
        for (tool, btn) in toolButtons {
            let selected = (tool == canvas.activeTool)
            btn.layer?.backgroundColor = selected ? StudioTheme.nsAccent.cgColor : NSColor.clear.cgColor
            btn.contentTintColor = selected ? .white : StudioTheme.nsInkPrimary
        }
    }

    @objc private func onSelectTool(_ sender: NSButton) {
        let ordered: [AnnotationTool] = [.select, .rectangle, .ellipse, .arrow, .brush, .highlighter, .stepNumber, .text, .sticker, .mosaic, .blur]
        guard sender.tag >= 0 && sender.tag < ordered.count else { return }
        canvas.commitPendingText()
        let picked = ordered[sender.tag]
        canvas.activeTool = picked
        updateToolSelectionUI()
        if picked == .sticker {
            arrowStylePopover?.performClose(nil)
            toggleStickerPopover(relativeTo: sender)
        } else if picked == .arrow {
            stickerPopover?.performClose(nil)
            toggleArrowStylePopover(relativeTo: sender)
        } else {
            stickerPopover?.performClose(nil)
            arrowStylePopover?.performClose(nil)
        }
    }

    private func toggleArrowStylePopover(relativeTo button: NSButton) {
        if let pop = arrowStylePopover, pop.isShown {
            pop.performClose(nil)
            return
        }
        let pop = NSPopover()
        pop.behavior = .transient
        pop.animates = true
        let view = PinArrowStylePopoverView(state: arrowStyleState) { [weak self] style in
            self?.canvas.activeArrowStyle = style
            self?.arrowStylePopover?.performClose(nil)
        }
        pop.contentViewController = NSHostingController(rootView: LocalizedRootContainer { view })
        pop.contentSize = NSSize(width: 296, height: 64)
        pop.show(relativeTo: button.bounds, of: button, preferredEdge: .maxY)
        arrowStylePopover = pop
    }

    private func toggleStickerPopover(relativeTo button: NSButton) {
        if let pop = stickerPopover, pop.isShown {
            pop.performClose(nil)
            return
        }
        let pop = NSPopover()
        pop.behavior = .transient
        pop.animates = true
        let pickerView = PinStickerPopoverView(
            state: stickerState,
            tintColor: Color(nsColor: canvas.activeColor),
            onPick: { [weak self] kind, size in
                guard let self = self else { return }
                self.canvas.activeSticker = kind
                self.canvas.applyStickerSize(size)
                self.canvas.activeTool = .sticker
                self.updateToolSelectionUI()
            },
            onSizeChange: { [weak self] size in
                self?.canvas.applyStickerSize(size)
            },
            onImport: { [weak self] in
                self?.importStickerImage()
            }
        )
        pop.contentViewController = NSHostingController(rootView: LocalizedRootContainer { pickerView })
        pop.contentSize = NSSize(width: 432, height: 308)
        pop.show(relativeTo: button.bounds, of: button, preferredEdge: .maxY)
        stickerPopover = pop
    }

    private func importStickerImage() {
        stickerPopover?.performClose(nil)
        let panel = NSOpenPanel()
        panel.title = L10n.tr("Import Custom Stickers / Transparent PNG Icons")
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.png, .jpeg, .gif, .webP, .tiff]
        if panel.runModal() == .OK {
            var lastImported: CustomStickerItem?
            for url in panel.urls {
                if let item = StickerLibrary.shared.importCustomSticker(from: url) {
                    lastImported = item
                }
            }
            if let last = lastImported {
                stickerState.category = .custom
                stickerState.selectedSticker = .customImage(last.filename)
                canvas.activeSticker = .customImage(last.filename)
                canvas.activeTool = .sticker
                updateToolSelectionUI()
                HUDToast.show(title: L10n.tr("Custom Sticker Imported"), subtitle: L10n.tr("Click anywhere on the pin to stamp"), icon: "face.smiling.fill", accentColor: StudioTheme.nsAccent, duration: 2.0)
            }
        }
    }

    @objc private func onColor(_ sender: NSButton) {
        guard sender.tag >= 0 && sender.tag < palette.count else { return }
        canvas.activeColor = palette[sender.tag]
        for (i, d) in colorDots.enumerated() {
            d.layer?.borderWidth = i == sender.tag ? 2 : 1
            d.layer?.borderColor = NSColor.white.withAlphaComponent(i == sender.tag ? 0.95 : 0.35).cgColor
        }
    }

    @objc private func onUndo() { canvas.undoLast() }
    @objc private func onApplyClick() { onApply(canvas.exportAnnotatedImage()) }
    @objc private func onCopyClick() { onCopy(canvas.exportAnnotatedImage()) }
    @objc private func onDriveClick() { onGoogleDrive(canvas.exportAnnotatedImage()) }
}

private final class PinAnnotationCanvasView: NSView, NSTextFieldDelegate {
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    private let baseImage: NSImage
    private let baseCG: CGImage?
    var activeTool: AnnotationTool = .arrow
    var activeArrowStyle: ArrowStyle = .solid
    var activeColor: NSColor = NSColor(srgbRed: 0.96, green: 0.26, blue: 0.28, alpha: 1)
    var activeSticker: StickerKind = .emoji("🔥")
    var activeStickerSize: CGFloat = 56
    var onStickerSizeSynced: ((CGFloat) -> Void)?

    private var annotations: [AnnotationItem] = []
    private var selectedAnnotationID: UUID? = nil
    private var draggingIndex: Int? = nil
    private var resizingStickerState: (index: Int, corner: StickerResizeCorner, anchor: CGPoint)? = nil
    private var stampingStickerState: (index: Int, origin: CGPoint)? = nil
    private var lastDragLocalPoint: CGPoint = .zero
    private var currentItem: AnnotationItem?
    private var nextStepNumber: Int = 1
    private var pendingTextField: NSTextField?
    private var pendingTextOrigin: CGPoint = .zero

    init(image: NSImage) {
        self.baseImage = image
        self.baseCG = ScreenCaptureService.cgImage(from: image)
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 8
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        layer?.borderColor = StudioTheme.nsBorderSubtle.cgColor
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private var imageDrawRect: CGRect {
        let imgSize = baseImage.size
        guard imgSize.width > 0, imgSize.height > 0, bounds.width > 0, bounds.height > 0 else { return bounds }
        let ratio = min(bounds.width / imgSize.width, bounds.height / imgSize.height)
        let w = imgSize.width * ratio
        let h = imgSize.height * ratio
        return CGRect(x: (bounds.width - w) / 2, y: (bounds.height - h) / 2, width: w, height: h)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext, let cg = baseCG else { return }
        ctx.setFillColor(StudioTheme.nsSurfaceSidebar.cgColor)
        ctx.fill(bounds)

        let drawRect = imageDrawRect
        ctx.saveGState()
        ctx.translateBy(x: 0, y: drawRect.minY + drawRect.maxY)
        ctx.scaleBy(x: 1, y: -1)
        ctx.draw(cg, in: drawRect)
        ctx.restoreGState()

        ctx.saveGState()
        ctx.clip(to: drawRect)
        ctx.translateBy(x: drawRect.minX, y: drawRect.minY)
        let localBounds = CGRect(origin: .zero, size: drawRect.size)
        for item in annotations {
            AnnotationRenderer.draw(item: item, in: ctx, sourceCGImage: cg, viewBounds: localBounds, scale: 1.0, isSelected: false)
        }
        if let curr = currentItem {
            AnnotationRenderer.draw(item: curr, in: ctx, sourceCGImage: cg, viewBounds: localBounds, scale: 1.0)
        }
        ctx.restoreGState()

        if let selID = selectedAnnotationID,
           let selectedItem = annotations.first(where: { $0.id == selID }) {
            ctx.saveGState()
            ctx.translateBy(x: drawRect.minX, y: drawRect.minY)
            AnnotationRenderer.drawSelectionChrome(for: selectedItem, in: ctx, scale: 1.0)
            ctx.restoreGState()
        }
    }

    func applyStickerSize(_ size: CGFloat) {
        let clamped = min(AnnotationItem.maxStickerSize, max(AnnotationItem.minStickerSize, size))
        activeStickerSize = clamped
        if let selID = selectedAnnotationID,
           let idx = annotations.firstIndex(where: { $0.id == selID }),
           annotations[idx].tool == .sticker {
            annotations[idx].stickerSize = clamped
            needsDisplay = true
        }
    }

    override func scrollWheel(with event: NSEvent) {
        let isStickerSelected = selectedAnnotationID.flatMap { id in
            annotations.first(where: { $0.id == id })?.tool == .sticker
        } ?? false
        if activeTool == .sticker || isStickerSelected {
            let dy = event.scrollingDeltaY
            guard abs(dy) > 0.05 else { return }
            let delta: CGFloat = event.hasPreciseScrollingDeltas ? (dy * 0.65) : (dy * 5.0)
            applyStickerSize(activeStickerSize + delta)
            onStickerSizeSynced?(activeStickerSize)
            return
        }
        super.scrollWheel(with: event)
    }

    override func keyDown(with event: NSEvent) {
        let chars = event.charactersIgnoringModifiers?.lowercased() ?? ""
        if event.modifierFlags.contains(.command) && chars == "z" {
            undoLast()
            return
        }
        if (event.keyCode == 51 || event.keyCode == 117), let selID = selectedAnnotationID,
           let idx = annotations.firstIndex(where: { $0.id == selID }) {
            annotations.remove(at: idx)
            selectedAnnotationID = nil
            needsDisplay = true
            return
        }
        super.keyDown(with: event)
    }

    override func mouseDown(with event: NSEvent) {
        commitPendingText()
        let pt = convert(event.locationInWindow, from: nil)
        let drawRect = imageDrawRect
        let localPt = CGPoint(x: pt.x - drawRect.minX, y: pt.y - drawRect.minY)

        if let selID = selectedAnnotationID,
           let selIdx = annotations.firstIndex(where: { $0.id == selID }),
           annotations[selIdx].tool == .sticker,
           let corner = annotations[selIdx].hitTestStickerCorner(localPt) {
            resizingStickerState = (selIdx, corner, annotations[selIdx].stickerOppositeCorner(corner))
            needsDisplay = true
            return
        }

        guard drawRect.contains(pt) else { return }

        if activeTool == .select {
            if let hitIdx = annotations.indices.reversed().first(where: { annotations[$0].hitTest(localPt) }) {
                selectedAnnotationID = annotations[hitIdx].id
                if annotations[hitIdx].tool == .sticker {
                    activeStickerSize = annotations[hitIdx].stickerSize
                    onStickerSizeSynced?(activeStickerSize)
                }
                draggingIndex = hitIdx
                lastDragLocalPoint = localPt
            } else {
                selectedAnnotationID = nil
                draggingIndex = nil
            }
            needsDisplay = true
            return
        }

        if activeTool == .sticker {
            if let hitIdx = annotations.indices.reversed().first(where: { annotations[$0].tool == .sticker && annotations[$0].hitTest(localPt) }) {
                selectedAnnotationID = annotations[hitIdx].id
                activeStickerSize = annotations[hitIdx].stickerSize
                onStickerSizeSynced?(activeStickerSize)
                draggingIndex = hitIdx
                lastDragLocalPoint = localPt
                needsDisplay = true
                return
            }
            let item = AnnotationItem(
                tool: .sticker,
                color: activeColor,
                lineWidth: 2,
                startPoint: localPt,
                endPoint: localPt,
                points: [localPt],
                stickerKind: activeSticker,
                stickerSize: activeStickerSize
            )
            annotations.append(item)
            selectedAnnotationID = item.id
            stampingStickerState = (annotations.count - 1, localPt)
            needsDisplay = true
            return
        }

        selectedAnnotationID = nil
        draggingIndex = nil

        switch activeTool {
        case .stepNumber:
            let item = AnnotationItem(
                tool: .stepNumber,
                color: activeColor,
                lineWidth: 2,
                startPoint: localPt,
                endPoint: localPt,
                points: [localPt],
                stepIndex: nextStepNumber
            )
            annotations.append(item)
            nextStepNumber += 1
            needsDisplay = true

        case .text:
            spawnTextInput(atViewPoint: pt, localPoint: localPt)

        case .rectangle, .ellipse, .arrow, .brush, .highlighter, .mosaic, .blur:
            currentItem = AnnotationItem(
                tool: activeTool,
                color: activeColor,
                lineWidth: activeTool == .mosaic ? 18 : 3.5,
                startPoint: localPt,
                endPoint: localPt,
                points: [localPt],
                arrowStyle: activeArrowStyle
            )
            needsDisplay = true

        case .none, .select, .sticker:
            break
        }
    }

    override func mouseDragged(with event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        let drawRect = imageDrawRect
        let rawLocalPt = CGPoint(x: pt.x - drawRect.minX, y: pt.y - drawRect.minY)
        let localPt = CGPoint(
            x: min(max(0, rawLocalPt.x), drawRect.width),
            y: min(max(0, rawLocalPt.y), drawRect.height)
        )
        if let rs = resizingStickerState, rs.index >= 0 && rs.index < annotations.count {
            annotations[rs.index].resizeSticker(draggingCorner: rs.corner, to: rawLocalPt, anchorOpposite: rs.anchor)
            activeStickerSize = annotations[rs.index].stickerSize
            onStickerSizeSynced?(activeStickerSize)
            needsDisplay = true
            return
        }
        if let st = stampingStickerState, st.index >= 0 && st.index < annotations.count {
            if hypot(rawLocalPt.x - st.origin.x, rawLocalPt.y - st.origin.y) > 7 {
                annotations[st.index].resizeStickerCentered(toDragPoint: rawLocalPt)
                activeStickerSize = annotations[st.index].stickerSize
                onStickerSizeSynced?(activeStickerSize)
                needsDisplay = true
            }
            return
        }
        if let idx = draggingIndex, idx >= 0 && idx < annotations.count {
            annotations[idx].translateBy(dx: localPt.x - lastDragLocalPoint.x, dy: localPt.y - lastDragLocalPoint.y)
            lastDragLocalPoint = localPt
            needsDisplay = true
            return
        }
        guard var item = currentItem else { return }
        var targetPt = localPt
        if event.modifierFlags.contains(.shift) && (item.tool == .rectangle || item.tool == .ellipse) {
            let dx = localPt.x - item.startPoint.x
            let dy = localPt.y - item.startPoint.y
            let side = max(abs(dx), abs(dy))
            targetPt = CGPoint(
                x: min(max(0, item.startPoint.x + (dx >= 0 ? side : -side)), drawRect.width),
                y: min(max(0, item.startPoint.y + (dy >= 0 ? side : -side)), drawRect.height)
            )
        }
        item.endPoint = targetPt
        if item.tool == .brush || item.tool == .highlighter || item.tool == .mosaic {
            item.points.append(targetPt)
        }
        currentItem = item
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        draggingIndex = nil
        resizingStickerState = nil
        stampingStickerState = nil
        if let item = currentItem {
            annotations.append(item)
            currentItem = nil
            needsDisplay = true
        }
    }

    private func spawnTextInput(atViewPoint pt: CGPoint, localPoint: CGPoint) {
        let tf = NSTextField(frame: NSRect(x: pt.x, y: pt.y - 12, width: 220, height: 28))
        tf.font = NSFont.systemFont(ofSize: 16, weight: .semibold)
        tf.textColor = activeColor
        tf.backgroundColor = NSColor(white: 0.08, alpha: 0.85)
        tf.isBezeled = true
        tf.focusRingType = .none
        tf.placeholderString = L10n.tr("Type text, press Enter")
        tf.delegate = self
        addSubview(tf)
        window?.makeFirstResponder(tf)
        pendingTextField = tf
        pendingTextOrigin = localPoint
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.insertNewline(_:)) {
            commitPendingText()
            return true
        }
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
            pendingTextField?.removeFromSuperview()
            pendingTextField = nil
            return true
        }
        return false
    }

    func commitPendingText() {
        guard let tf = pendingTextField else { return }
        let value = tf.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        tf.removeFromSuperview()
        pendingTextField = nil
        if !value.isEmpty {
            annotations.append(AnnotationItem(
                tool: .text,
                color: activeColor,
                lineWidth: 2,
                startPoint: pendingTextOrigin,
                endPoint: pendingTextOrigin,
                points: [pendingTextOrigin],
                text: value
            ))
            needsDisplay = true
        }
    }

    func undoLast() {
        commitPendingText()
        if let removed = annotations.popLast() {
            if removed.tool == .stepNumber {
                nextStepNumber = max(1, nextStepNumber - 1)
            }
            needsDisplay = true
        }
    }

    func exportAnnotatedImage() -> NSImage {
        commitPendingText()
        let drawRect = imageDrawRect
        return AnnotationRenderer.bake(
            annotations: annotations,
            onto: baseImage,
            canvasBounds: CGRect(origin: .zero, size: drawRect.size)
        )
    }
}

@MainActor
private final class PinArrowStyleState: ObservableObject {
    @Published var selected: ArrowStyle = .solid
}

private struct PinArrowStylePopoverView: View {
    @ObservedObject var state: PinArrowStyleState
    let onSelect: (ArrowStyle) -> Void

    var body: some View {
        HStack(spacing: 5) {
            ForEach(ArrowStyle.allCases) { style in
                let active = (state.selected == style)
                Button {
                    state.selected = style
                    onSelect(style)
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: style.symbol)
                            .font(.system(size: 13, weight: .semibold))
                        Text(style.title)
                            .font(.system(size: 10.5, weight: active ? .semibold : .medium))
                    }
                    .foregroundStyle(active ? .white : StudioTheme.inkPrimary)
                    .frame(width: 50, height: 42)
                    .background(active ? StudioTheme.accent : StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 7))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .frame(width: 296, height: 64)
        .background(StudioTheme.canvasBG)
    }
}

@MainActor
private final class PinStickerPickerState: ObservableObject {
    @Published var category: StickerPickerCategory = .emoji
    @Published var emojiSubCategory: EmojiSubCategory = .popular
    @Published var selectedSticker: StickerKind = .emoji("🔥")
    @Published var stickerSize: CGFloat = 56
}

private struct PinStickerPopoverView: View {
    @ObservedObject var state: PinStickerPickerState
    @ObservedObject private var lib = StickerLibrary.shared
    let tintColor: Color
    let onPick: (StickerKind, CGFloat) -> Void
    let onSizeChange: (CGFloat) -> Void
    let onImport: () -> Void

    var body: some View {
        let sizeBinding = Binding<Double>(
            get: { Double(min(240, max(18, state.stickerSize))) },
            set: { val in
                let rounded = CGFloat(round(val))
                state.stickerSize = rounded
                onSizeChange(rounded)
            }
        )

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                ForEach(StickerPickerCategory.allCases) { cat in
                    let active = (state.category == cat)
                    Button {
                        state.category = cat
                    } label: {
                        Text(cat.title)
                            .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                            .foregroundStyle(active ? .white : StudioTheme.inkPrimary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(active ? StudioTheme.accent : StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 4)

                HStack(spacing: 5) {
                    Text(L10n.tr("Size"))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(StudioTheme.inkSecondary)
                    Slider(value: sizeBinding, in: 18...240)
                        .controlSize(.small)
                        .tint(StudioTheme.accent)
                        .frame(width: 96)
                    Text("\(Int(round(state.stickerSize)))px")
                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(StudioTheme.accent)
                        .frame(width: 38, alignment: .trailing)
                }
            }

            ScrollView(.vertical, showsIndicators: true) {
                switch state.category {
                case .emoji:
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(spacing: 4) {
                            ForEach(EmojiSubCategory.allCases) { sub in
                                let active = (state.emojiSubCategory == sub)
                                Button {
                                    state.emojiSubCategory = sub
                                } label: {
                                    Text(sub.title)
                                        .font(.system(size: 10.5, weight: active ? .semibold : .medium))
                                        .foregroundStyle(active ? StudioTheme.accent : StudioTheme.inkSecondary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(active ? StudioTheme.accentSoft : StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 5.5))
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer()
                            Text(L10n.tr("170 Built-In"))
                                .font(.system(size: 10))
                                .foregroundStyle(StudioTheme.inkMuted)
                        }

                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 10), spacing: 5) {
                            ForEach(lib.emojis(for: state.emojiSubCategory), id: \.self) { emo in
                                let kind = StickerKind.emoji(emo)
                                let selected = (state.selectedSticker == kind)
                                Button {
                                    state.selectedSticker = kind
                                    onPick(kind, state.stickerSize)
                                } label: {
                                    Text(emo)
                                        .font(.system(size: 20))
                                        .frame(height: 34)
                                        .frame(maxWidth: .infinity)
                                        .background(selected ? StudioTheme.accentSoft : StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 7))
                                        .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(selected ? StudioTheme.accent : .clear, lineWidth: 1.5))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                case .symbol:
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 5), spacing: 6) {
                        ForEach(lib.builtInSymbols, id: \.name) { sym in
                            let kind = StickerKind.symbol(sym.name)
                            let selected = (state.selectedSticker == kind)
                            Button {
                                state.selectedSticker = kind
                                onPick(kind, state.stickerSize)
                            } label: {
                                VStack(spacing: 2) {
                                    Image(systemName: sym.name)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(tintColor)
                                    Text(sym.label)
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(StudioTheme.inkSecondary)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(selected ? StudioTheme.accentSoft : StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 7))
                                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(selected ? StudioTheme.accent : .clear, lineWidth: 1.5))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                case .custom:
                    VStack(alignment: .leading, spacing: 8) {
                        Button(action: onImport) {
                            HStack(spacing: 5) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 12))
                                Text(L10n.tr("Import Custom Stickers / PNG Icons"))
                                    .font(.system(size: 11.5, weight: .medium))
                            }
                            .foregroundStyle(StudioTheme.accent)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(StudioTheme.accentSoft, in: RoundedRectangle(cornerRadius: 7))
                        }
                        .buttonStyle(.plain)

                        if lib.customStickers.isEmpty {
                            Text(L10n.tr("No custom stickers imported yet (PNG / JPG / WebP / GIF)"))
                                .font(.system(size: 11))
                                .foregroundStyle(StudioTheme.inkMuted)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, 16)
                        } else {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
                                ForEach(lib.customStickers) { item in
                                    let kind = StickerKind.customImage(item.filename)
                                    let selected = (state.selectedSticker == kind)
                                    Button {
                                        state.selectedSticker = kind
                                        onPick(kind, state.stickerSize)
                                    } label: {
                                        Image(nsImage: item.image)
                                            .resizable()
                                            .aspectRatio(contentMode: .fit)
                                            .frame(width: 44, height: 44)
                                            .padding(4)
                                            .background(selected ? StudioTheme.accentSoft : StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 7))
                                            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(selected ? StudioTheme.accent : .clear, lineWidth: 1.5))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }

            Text(L10n.tr("Click to stamp · Hold & drag to size · Drag corners or scroll to scale"))
                .font(.system(size: 10))
                .foregroundStyle(StudioTheme.inkMuted)
        }
        .padding(12)
        .frame(width: 432, height: 308)
        .background(StudioTheme.canvasBG)
    }
}
