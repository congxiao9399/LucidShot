import Foundation
import AppKit
import SwiftUI
import CoreGraphics
import LucidShotCore

/// 截图区域 GIF 录制交互控制器（虚线选区框 + 磨砂控制栏 + 实时计时与帧数）
@MainActor
final class GifRecorderController {
    private var borderPanel: NSPanel?
    private var hudPanel: NSPanel?
    private var captureTask: Task<Void, Never>?
    private var timerTask: Task<Void, Never>?

    private var engine: GifRecorderEngine?
    private var viewModel: GifRecorderHUDViewModel?
    private var currentDisplay: CapturedDisplay?
    private var currentFlippedRect: CGRect = .zero
    private var onFinished: ((RecordedGifResult?) -> Void)?

    func start(
        display: CapturedDisplay,
        flippedRect: CGRect,
        onFinished: @escaping (RecordedGifResult?) -> Void
    ) {
        stopInternal()

        self.currentDisplay = display
        self.currentFlippedRect = flippedRect
        self.onFinished = onFinished
        self.engine = GifRecorderEngine(
            displayID: display.displayID,
            flippedRect: flippedRect,
            backingScale: display.backingScale
        )

        let appKitRect = CGRect(
            x: display.screen.frame.minX + flippedRect.minX,
            y: display.screen.frame.maxY - flippedRect.maxY,
            width: flippedRect.width,
            height: flippedRect.height
        )

        showBorderPanel(appKitRect: appKitRect)

        let vm = GifRecorderHUDViewModel(
            width: Int(round(flippedRect.width)),
            height: Int(round(flippedRect.height))
        )
        self.viewModel = vm
        showHUDPanel(anchorRect: appKitRect, visibleFrame: display.screen.visibleFrame, viewModel: vm)

        // 预热 ScreenCaptureKit filter，点下「开始录制」0 延迟首帧开录
        if let eng = engine {
            Task { await eng.prepare() }
        }
    }

    private func showBorderPanel(appKitRect: CGRect) {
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
        panel.contentView = GifBorderIndicatorView(frame: CGRect(origin: .zero, size: padded.size))
        panel.orderFrontRegardless()
        self.borderPanel = panel
    }

    private func showHUDPanel(anchorRect: CGRect, visibleFrame: CGRect, viewModel: GifRecorderHUDViewModel) {
        let hudView = GifRecorderHUDView(
            model: viewModel,
            onStartOrResume: { [weak self] in self?.beginOrResumeRecording() },
            onPause: { [weak self] in self?.pauseRecording() },
            onStopAndExport: { [weak self] in self?.finishAndEncode() },
            onCancel: { [weak self] in self?.cancelRecording() }
        )

        let hudW: CGFloat = 450
        let hudH: CGFloat = 54
        var hx = anchorRect.midX - hudW / 2
        hx = min(max(visibleFrame.minX + 12, hx), visibleFrame.maxX - hudW - 12)

        var hy = anchorRect.minY - hudH - 12
        if hy < visibleFrame.minY + 12 {
            hy = anchorRect.maxY + 12
        }
        if hy + hudH > visibleFrame.maxY - 12 {
            hy = visibleFrame.minY + 16
        }

        let panel = NSPanel(
            contentRect: NSRect(x: floor(hx), y: floor(hy), width: hudW, height: hudH),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .statusBar
        panel.appearance = NSApp.appearance
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentViewController = NSHostingController(rootView: LocalizedRootContainer { hudView })
        panel.orderFrontRegardless()
        self.hudPanel = panel
    }

    private func beginOrResumeRecording() {
        guard let vm = viewModel, let eng = engine else { return }
        if vm.phase == .ready {
            eng.reset()
            vm.elapsedSeconds = 0
            vm.frameCount = 0
        } else if vm.phase == .paused {
            eng.pauseTimingGap()
        }
        vm.phase = .recording
        (borderPanel?.contentView as? GifBorderIndicatorView)?.isRecording = true

        // 计时器协程
        timerTask?.cancel()
        timerTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)
                guard !Task.isCancelled, let self = self, let vm = self.viewModel, vm.phase == .recording else { break }
                vm.elapsedSeconds += 0.1
            }
        }

        // 高速按 FPS 抓帧协程
        captureTask?.cancel()
        let fps = vm.fps
        let showsCursor = vm.showsCursor
        let intervalNs = UInt64(1_000_000_000 / max(5, fps))

        captureTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self = self, let vm = self.viewModel, let eng = self.engine, vm.phase == .recording else {
                    break
                }
                let tickStart = CFAbsoluteTimeGetCurrent()
                let count = await eng.captureFrame(showsCursor: showsCursor, targetFPS: fps)
                if Task.isCancelled { break }
                vm.frameCount = count

                if eng.reachedFrameLimit {
                    self.finishAndEncode()
                    break
                }

                let spentNs = UInt64(max(0, (CFAbsoluteTimeGetCurrent() - tickStart) * 1_000_000_000))
                if intervalNs > spentNs {
                    try? await Task.sleep(nanoseconds: intervalNs - spentNs)
                }
            }
        }
    }

    private func pauseRecording() {
        guard let vm = viewModel, vm.phase == .recording else { return }
        vm.phase = .paused
        (borderPanel?.contentView as? GifBorderIndicatorView)?.isRecording = false
        captureTask?.cancel()
        timerTask?.cancel()
        engine?.pauseTimingGap()
    }

    private func finishAndEncode() {
        guard let vm = viewModel, let eng = engine, vm.phase != .encoding else { return }
        captureTask?.cancel()
        timerTask?.cancel()
        vm.phase = .encoding
        (borderPanel?.contentView as? GifBorderIndicatorView)?.isRecording = false

        let fps = vm.fps
        let cb = onFinished

        Task { @MainActor [weak self] in
            do {
                let result = try await eng.encodeToFile(fps: fps)
                self?.stopInternal()
                cb?(result)
            } catch {
                self?.stopInternal()
                cb?(nil)
                HUDToast.show(
                    title: L10n.tr("GIF Export Failed"),
                    subtitle: error.localizedDescription,
                    icon: "exclamationmark.triangle.fill",
                    accentColor: .systemOrange
                )
            }
        }
    }

    private func cancelRecording() {
        let cb = onFinished
        stopInternal()
        cb?(nil)
    }

    private func stopInternal() {
        captureTask?.cancel()
        captureTask = nil
        timerTask?.cancel()
        timerTask = nil
        let oldBorder = borderPanel
        borderPanel = nil
        if let b = oldBorder {
            b.orderOut(nil)
            DispatchQueue.main.async {
                b.contentView = nil
                b.close()
            }
        }
        let oldHud = hudPanel
        hudPanel = nil
        if let h = oldHud {
            h.ignoresMouseEvents = true
            h.orderOut(nil)
            DispatchQueue.main.async {
                h.contentViewController = nil
                h.close()
            }
        }
        engine?.reset()
        engine = nil
        viewModel = nil
        onFinished = nil
        MemoryManager.scheduleIdleReclaim(delay: 1.5)
    }
}

private final class GifBorderIndicatorView: NSView {
    var isRecording: Bool = false {
        didSet { needsDisplay = true }
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let inset = bounds.insetBy(dx: 2, dy: 2)
        let color = isRecording
            ? NSColor(hex: 0xE11D48).cgColor
            : StudioTheme.resolvedCGColor(StudioTheme.nsAccent)
        ctx.setStrokeColor(color)
        ctx.setLineWidth(2.4)
        ctx.setLineDash(phase: 0, lengths: [7, 4])
        ctx.stroke(inset)
    }
}

private enum GifRecordPhase {
    case ready, recording, paused, encoding
}

@MainActor
private final class GifRecorderHUDViewModel: ObservableObject {
    let width: Int
    let height: Int
    @Published var phase: GifRecordPhase = .ready
    @Published var fps: Int = 15
    @Published var showsCursor: Bool = true
    @Published var elapsedSeconds: Double = 0
    @Published var frameCount: Int = 0

    init(width: Int, height: Int) {
        self.width = width
        self.height = height
    }

    var formattedClock: String {
        let mins = Int(elapsedSeconds) / 60
        let secs = elapsedSeconds.truncatingRemainder(dividingBy: 60)
        return String(format: "%02d:%04.1f", mins, secs)
    }
}

private struct GifRecorderHUDView: View {
    @ObservedObject var model: GifRecorderHUDViewModel
    let onStartOrResume: () -> Void
    let onPause: () -> Void
    let onStopAndExport: () -> Void
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            switch model.phase {
            case .ready:
                HStack(spacing: 5) {
                    Circle().fill(Color(hex: 0xE11D48)).frame(width: 8, height: 8)
                    Text("GIF \(model.width)×\(model.height)")
                        .font(StudioTheme.fontMonoCaption)
                        .foregroundStyle(StudioTheme.inkPrimary)
                }

                Rectangle().fill(StudioTheme.divider).frame(width: 1, height: 18)

                Picker(L10n.tr("Frame Rate"), selection: $model.fps) {
                    Text("10fps").tag(10)
                    Text("15fps").tag(15)
                    Text("20fps").tag(20)
                }
                .labelsHidden()
                .frame(width: 72)

                Toggle(L10n.tr("Cursor"), isOn: $model.showsCursor)
                    .toggleStyle(.checkbox)
                    .font(StudioTheme.fontCaptionMedium)
                    .foregroundStyle(StudioTheme.inkSecondary)

                Spacer(minLength: 4)

                Button(L10n.tr("Cancel")) { onCancel() }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                Button {
                    onStartOrResume()
                } label: {
                    Label(L10n.tr("Start Recording"), systemImage: "record.circle")
                }
                .buttonStyle(StudioPrimaryButtonStyle(compact: true))

            case .recording, .paused:
                HStack(spacing: 6) {
                    Circle()
                        .fill(model.phase == .recording ? Color(hex: 0xE11D48) : StudioTheme.warning)
                        .frame(width: 9, height: 9)
                    Text(model.formattedClock)
                        .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(StudioTheme.inkPrimary)
                    Text(L10n.tr("· {count} frames", ["count": "\(model.frameCount)"]))
                        .font(StudioTheme.fontMonoCaption)
                        .foregroundStyle(StudioTheme.inkSecondary)
                }

                Spacer(minLength: 6)

                if model.phase == .recording {
                    Button {
                        onPause()
                    } label: {
                        Label(L10n.tr("Pause"), systemImage: "pause.fill")
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                } else {
                    Button {
                        onStartOrResume()
                    } label: {
                        Label(L10n.tr("Resume"), systemImage: "play.fill")
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                }

                Button(L10n.tr("Cancel")) { onCancel() }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                Button {
                    onStopAndExport()
                } label: {
                    Label(L10n.tr("Finish GIF"), systemImage: "stop.fill")
                }
                .buttonStyle(StudioPrimaryButtonStyle(compact: true))

            case .encoding:
                ProgressView().controlSize(.small)
                Text(L10n.tr("Encoding animated GIF ({count} frames)…", ["count": "\(model.frameCount)"]))
                    .font(StudioTheme.fontBodyMedium)
                    .foregroundStyle(StudioTheme.inkPrimary)
                Spacer()
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(width: 450, height: 54)
        .background(AdaptiveFrostSurface(cornerRadius: 13))
        .shadow(color: Color.black.opacity(0.20), radius: 14, y: 6)
    }
}
