import Foundation
import AppKit
import SwiftUI
import CoreGraphics
import LucidShotCore

enum ScrollCaptureOutputAction {
    case copy(NSImage)
    case pin(NSImage)
    case googleDrive(NSImage)
    case aiSummary(NSImage)
    case cancel
}

/// 滚动长截图交互控制器（虚线选区指示框 + 实时预览悬浮控制条 + 自动/手动滚屏拼接）
@MainActor
final class ScrollCaptureController {
    private var frameOverlayWindow: NSPanel?
    private var hudWindow: NSPanel?
    private var pollingTask: Task<Void, Never>?
    private var viewModel: ScrollCaptureHUDViewModel?
    private var onComplete: ((ScrollCaptureOutputAction) -> Void)?

    private let stitcher = ScrollStitcher()
    private let stitchQueue = DispatchQueue(label: "io.github.congxiao9399.LucidShot.scrollStitch", qos: .userInitiated)
    private var captureSession: RegionCaptureSession?
    private var backingScale: CGFloat = 2.0
    private var displayID: CGDirectDisplayID = 0
    private var flippedRect: CGRect = .zero
    private var screenSize: CGSize = .zero
    private var quartzCenterPoint: CGPoint = .zero
    private var consecutiveUnchangedInAuto: Int = 0

    func start(
        display: CapturedDisplay,
        flippedRect: CGRect,
        initialImage: CGImage,
        onComplete: @escaping (ScrollCaptureOutputAction) -> Void
    ) {
        stopInternal()

        self.displayID = display.displayID
        self.flippedRect = flippedRect
        self.screenSize = display.screen.frame.size
        self.backingScale = display.backingScale
        self.onComplete = onComplete
        self.consecutiveUnchangedInAuto = 0
        self.stitcher.reset(initialFrame: initialImage)
        self.captureSession = RegionCaptureSession(
            displayID: display.displayID,
            flippedRect: flippedRect,
            backingScale: display.backingScale
        )

        // Quartz 绝对中心点（用于发送滚轮事件）
        self.quartzCenterPoint = CGPoint(
            x: display.quartzFrame.minX + flippedRect.midX,
            y: display.quartzFrame.minY + flippedRect.midY
        )

        // AppKit 选区屏幕框
        let appKitRect = CGRect(
            x: display.screen.frame.minX + flippedRect.minX,
            y: display.screen.frame.maxY - flippedRect.maxY,
            width: flippedRect.width,
            height: flippedRect.height
        )

        showBorderOverlay(appKitRect: appKitRect)

        let vm = ScrollCaptureHUDViewModel(
            preview: stitcher.makeSafePreviewImage(),
            pixelWidth: initialImage.width,
            pixelHeight: initialImage.height,
            frameCount: 1,
            canAutoScroll: AXIsProcessTrusted()
        )
        self.viewModel = vm
        showHUDPanel(anchorRect: appKitRect, screenFrame: display.screen.visibleFrame, viewModel: vm)

        startCaptureLoop()
    }

    private func showBorderOverlay(appKitRect: CGRect) {
        let padded = appKitRect.insetBy(dx: -3, dy: -3)
        let panel = NSPanel(
            contentRect: padded,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = ScrollFrameBorderView(frame: CGRect(origin: .zero, size: padded.size))
        panel.orderFrontRegardless()
        self.frameOverlayWindow = panel
    }

    private func showHUDPanel(anchorRect: CGRect, screenFrame: CGRect, viewModel: ScrollCaptureHUDViewModel) {
        let hudView = ScrollCaptureHUDView(
            model: viewModel,
            onFinishCopy: { [weak self] in self?.finish(mode: .copy) },
            onFinishPin: { [weak self] in self?.finish(mode: .pin) },
            onFinishDrive: { [weak self] in self?.finish(mode: .googleDrive) },
            onFinishAI: { [weak self] in self?.finish(mode: .ai) },
            onCancel: { [weak self] in self?.cancel() }
        )

        let hudW: CGFloat = 250
        let hudH: CGFloat = 340
        var hx = anchorRect.maxX + 14
        if hx + hudW > screenFrame.maxX - 10 {
            hx = anchorRect.minX - hudW - 14
        }
        if hx < screenFrame.minX + 10 {
            hx = screenFrame.maxX - hudW - 16
        }
        let hy = min(max(screenFrame.minY + 14, anchorRect.maxY - hudH), screenFrame.maxY - hudH - 14)

        let panel = NSPanel(
            contentRect: NSRect(x: floor(hx), y: floor(hy), width: hudW, height: hudH),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .statusBar
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentViewController = NSHostingController(rootView: LocalizedRootContainer { hudView })
        panel.orderFrontRegardless()
        self.hudWindow = panel
    }

    private func startCaptureLoop() {
        pollingTask?.cancel()
        pollingTask = Task { @MainActor [weak self] in
            guard let self = self, let session = self.captureSession else { return }
            await session.prepareFilter()

            while !Task.isCancelled {
                guard let vm = self.viewModel else { break }

                if vm.isAutoScrolling {
                    self.sendScrollDownTick()
                    try? await Task.sleep(nanoseconds: 310_000_000)
                } else {
                    try? await Task.sleep(nanoseconds: 240_000_000)
                }

                if Task.isCancelled { break }
                guard let frameCG = await session.captureNextFrame() else { continue }

                // 将重度像素比对与大图合并放到后台串行队列，主线程 0 卡顿
                let stitcherRef = self.stitcher
                let (outcome, frameCount, safePreview) = await withCheckedContinuation { cont in
                    self.stitchQueue.async {
                        let out = stitcherRef.appendIfScrolled(nextFrame: frameCG)
                        let preview: NSImage?
                        if case .appended = out {
                            preview = stitcherRef.makeSafePreviewImage()
                        } else {
                            preview = nil
                        }
                        cont.resume(returning: (out, stitcherRef.frameCount, preview))
                    }
                }

                if Task.isCancelled { break }
                switch outcome {
                case .appended(let totalH, _):
                    self.consecutiveUnchangedInAuto = 0
                    vm.pixelHeight = totalH
                    vm.frameCount = frameCount
                    if let p = safePreview {
                        vm.previewImage = p
                    }
                    vm.statusText = vm.isAutoScrolling ? L10n.tr("Auto-scrolling & stitching…") : L10n.tr("Scroll detected — stitching automatically")

                case .unchanged:
                    if vm.isAutoScrolling {
                        self.consecutiveUnchangedInAuto += 1
                        if self.consecutiveUnchangedInAuto >= 3 {
                            vm.isAutoScrolling = false
                            vm.statusText = L10n.tr("Reached bottom of page — ready to save or export")
                        }
                    }

                case .maxHeightReached:
                    vm.isAutoScrolling = false
                    vm.statusText = L10n.tr("Reached maximum safe scrolling capture height")
                }
            }
        }
    }

    private func sendScrollDownTick() {
        // 先将鼠标移至目标滚动区中心附近（不夺取窗口焦点）再派发平滑滚轮事件
        let pt = quartzCenterPoint
        if let moveEvt = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: pt, mouseButton: .left) {
            moveEvt.post(tap: .cghidEventTap)
        }
        if let scrollEvt = CGEvent(
            scrollWheelEvent2Source: nil,
            units: .pixel,
            wheelCount: 1,
            wheel1: -260,
            wheel2: 0,
            wheel3: 0
        ) {
            scrollEvt.location = pt
            scrollEvt.post(tap: .cghidEventTap)
        }
    }

    private enum FinishMode { case copy, pin, googleDrive, ai }

    private func finish(mode: FinishMode) {
        let finalImage = stitcher.makeNSImage(backingScale: backingScale)
        let cb = onComplete
        stopInternal()

        guard let img = finalImage else {
            cb?(.cancel)
            return
        }
        switch mode {
        case .copy:        cb?(.copy(img))
        case .pin:         cb?(.pin(img))
        case .googleDrive: cb?(.googleDrive(img))
        case .ai:          cb?(.aiSummary(img))
        }
    }

    private func cancel() {
        let cb = onComplete
        stopInternal()
        cb?(.cancel)
    }

    private func stopInternal() {
        pollingTask?.cancel()
        pollingTask = nil
        let oldFrame = frameOverlayWindow
        frameOverlayWindow = nil
        if let f = oldFrame {
            f.orderOut(nil)
            DispatchQueue.main.async {
                f.contentView = nil
                f.close()
            }
        }
        let oldHud = hudWindow
        hudWindow = nil
        if let h = oldHud {
            h.ignoresMouseEvents = true
            h.orderOut(nil)
            DispatchQueue.main.async {
                h.contentViewController = nil
                h.close()
            }
        }
        stitcher.clear()
        captureSession = nil
        viewModel = nil
        onComplete = nil
        MemoryManager.scheduleIdleReclaim(delay: 1.5)
    }
}

private final class ScrollFrameBorderView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let inset = bounds.insetBy(dx: 2, dy: 2)
        ctx.setStrokeColor(StudioTheme.nsAccent.cgColor)
        ctx.setLineWidth(2.2)
        ctx.setLineDash(phase: 0, lengths: [7, 4])
        ctx.stroke(inset)
    }
}

@MainActor
private final class ScrollCaptureHUDViewModel: ObservableObject {
    @Published var previewImage: NSImage?
    @Published var pixelWidth: Int
    @Published var pixelHeight: Int
    @Published var frameCount: Int
    @Published var isAutoScrolling: Bool = false
    @Published var statusText: String
    let canAutoScroll: Bool

    init(preview: NSImage?, pixelWidth: Int, pixelHeight: Int, frameCount: Int, canAutoScroll: Bool) {
        self.previewImage = preview
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.frameCount = frameCount
        self.canAutoScroll = canAutoScroll
        self.statusText = L10n.tr("Scroll manually or click Auto Scroll below")
    }
}

private struct ScrollCaptureHUDView: View {
    @ObservedObject var model: ScrollCaptureHUDViewModel
    let onFinishCopy: () -> Void
    let onFinishPin: () -> Void
    let onFinishDrive: () -> Void
    let onFinishAI: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(model.isAutoScrolling ? StudioTheme.success : StudioTheme.accent)
                        .frame(width: 7, height: 7)
                    Text(L10n.tr("Scrolling Capture"))
                        .font(StudioTheme.fontBodyMedium)
                        .foregroundStyle(StudioTheme.inkPrimary)
                }
                Spacer()
                Text(L10n.tr("{frames} frames · {height}px", ["frames": "\(model.frameCount)", "height": "\(model.pixelHeight)"]))
                    .font(StudioTheme.fontMonoCaption)
                    .foregroundStyle(StudioTheme.inkSecondary)
            }

            // 实时拼接缩略预览
            ScrollView {
                if let img = model.previewImage {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
            .frame(height: 150)
            .padding(6)
            .background(StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))

            Text(model.statusText)
                .font(StudioTheme.fontCaption)
                .foregroundStyle(StudioTheme.inkSecondary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)

            // 自动滚屏开关
            Button {
                model.isAutoScrolling.toggle()
                model.statusText = model.isAutoScrolling ? L10n.tr("Auto-scrolling & stitching…") : L10n.tr("Paused (you can still scroll manually to stitch)")
            } label: {
                HStack {
                    Image(systemName: model.isAutoScrolling ? "pause.fill" : "arrow.down.circle.fill")
                    Text(model.isAutoScrolling ? L10n.tr("Pause Scroll") : L10n.tr("Auto Scroll"))
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(StudioSecondaryButtonStyle(compact: true))

            // 完成后操作
            HStack(spacing: 6) {
                Button(L10n.tr("Pin")) { onFinishPin() }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                Button("Drive") { onFinishDrive() }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                Button(L10n.tr("Ask AI")) { onFinishAI() }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
            }

            HStack(spacing: 8) {
                Button(L10n.tr("Cancel")) { onCancel() }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                Button(L10n.tr("Finish & Copy")) { onFinishCopy() }
                    .buttonStyle(StudioPrimaryButtonStyle(compact: true))
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(14)
        .frame(width: 250, height: 340)
        .background(AdaptiveFrostSurface(cornerRadius: 14))
    }
}
