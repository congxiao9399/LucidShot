import Foundation
import AppKit
import SwiftUI
import CoreGraphics
import LucidShotCore

/// R3 屏幕录制交互控制器（选区虚线指示框 + 悬浮控制条 + 鼠标轨迹/点击监听 + 自动缩放导出）
@MainActor
final class ScreenRecorderController {
    private var borderPanel: NSPanel?
    private var hudPanel: NSPanel?
    private var timerTask: Task<Void, Never>?
    private var cursorPollTask: Task<Void, Never>?
    private var globalClickMonitor: Any?
    private var localClickMonitor: Any?

    private var engine: ScreenRecorderEngine?
    private var viewModel: ScreenRecorderHUDViewModel?
    private var currentDisplayID: CGDirectDisplayID = 0
    private var currentFlippedRect: CGRect = .zero
    private var currentAppKitRect: CGRect = .zero
    private var currentBackingScale: CGFloat = 2.0
    private var onFinished: ((RecordedVideoResult?) -> Void)?

    func start(
        displayID: CGDirectDisplayID,
        screenFrame: CGRect,
        visibleFrame: CGRect,
        backingScale: CGFloat,
        flippedRect: CGRect,
        onFinished: @escaping (RecordedVideoResult?) -> Void
    ) {
        stopInternal()

        self.currentDisplayID = displayID
        self.currentFlippedRect = flippedRect
        self.currentBackingScale = backingScale
        let appKitRect = CGRect(
            x: screenFrame.minX + flippedRect.minX,
            y: screenFrame.maxY - flippedRect.maxY,
            width: flippedRect.width,
            height: flippedRect.height
        )
        self.currentAppKitRect = appKitRect
        self.onFinished = onFinished

        self.engine = ScreenRecorderEngine(
            displayID: displayID,
            flippedRect: flippedRect,
            appKitScreenRect: appKitRect,
            backingScale: backingScale
        )

        showBorderPanel(appKitRect: appKitRect)

        let s = AppSettings.shared
        let vm = ScreenRecorderHUDViewModel(
            width: Int(round(flippedRect.width)),
            height: Int(round(flippedRect.height)),
            fps: s.recFPS,
            autoZoom: s.recAutoZoomEnabled,
            captureSystemAudio: s.recCaptureSystemAudio,
            captureMicrophone: s.recCaptureMicrophone
        )
        self.viewModel = vm
        showHUDPanel(anchorRect: appKitRect, visibleFrame: visibleFrame, viewModel: vm)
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
        panel.contentView = RecordBorderIndicatorView(frame: CGRect(origin: .zero, size: padded.size))
        panel.orderFrontRegardless()
        self.borderPanel = panel
    }

    private func showHUDPanel(anchorRect: CGRect, visibleFrame: CGRect, viewModel: ScreenRecorderHUDViewModel) {
        let hudView = ScreenRecorderHUDView(
            model: viewModel,
            onStartOrResume: { [weak self] in self?.beginOrResumeRecording() },
            onPause: { [weak self] in self?.pauseRecording() },
            onStopAndExport: { [weak self] in self?.finishAndEncode() },
            onCancel: { [weak self] in self?.cancelRecording() }
        )

        let hudW: CGFloat = 584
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
            AppSettings.shared.recFPS = vm.fps
            AppSettings.shared.recAutoZoomEnabled = vm.autoZoom
            AppSettings.shared.recCaptureSystemAudio = vm.captureSystemAudio
            AppSettings.shared.recCaptureMicrophone = vm.captureMicrophone

            vm.phase = .recording
            vm.elapsedSeconds = 0
            vm.clickCount = 0
            (borderPanel?.contentView as? RecordBorderIndicatorView)?.isRecording = true

            Task { @MainActor [weak self] in
                do {
                    try await eng.start(
                        fps: vm.fps,
                        captureSystemAudio: vm.captureSystemAudio,
                        captureMicrophone: vm.captureMicrophone
                    )
                    self?.installInputMonitors()
                    self?.startTimers()
                } catch {
                    self?.stopInternal()
                    self?.onFinished?(nil)
                    HUDToast.show(
                        title: L10n.tr("Unable to Start Recording"),
                        subtitle: error.localizedDescription,
                        icon: "exclamationmark.triangle.fill",
                        accentColor: .systemOrange,
                        actionTitle: L10n.tr("Open System Settings"),
                        onAction: { PermissionManager.shared.openScreenRecordingSettings() }
                    )
                }
            }
        } else if vm.phase == .paused {
            vm.phase = .recording
            (borderPanel?.contentView as? RecordBorderIndicatorView)?.isRecording = true
            eng.setPaused(false)
            startTimers()
        }
    }

    private func pauseRecording() {
        guard let vm = viewModel, let eng = engine, vm.phase == .recording else { return }
        vm.phase = .paused
        (borderPanel?.contentView as? RecordBorderIndicatorView)?.isRecording = false
        eng.setPaused(true)
        timerTask?.cancel()
        cursorPollTask?.cancel()
    }

    private func startTimers() {
        timerTask?.cancel()
        timerTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)
                guard !Task.isCancelled, let self, let vm = self.viewModel, let eng = self.engine, vm.phase == .recording else { break }
                vm.elapsedSeconds = eng.currentElapsedSeconds
                vm.clickCount = eng.currentClickCount
            }
        }

        cursorPollTask?.cancel()
        cursorPollTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self, let vm = self.viewModel, let eng = self.engine, vm.phase == .recording else { break }
                eng.recordCursorSample(appKitLocation: NSEvent.mouseLocation)
                try? await Task.sleep(nanoseconds: 16_666_667) // 60Hz 光标轨迹采样
            }
        }
    }

    private func installInputMonitors() {
        removeInputMonitors()
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            let loc = NSEvent.mouseLocation
            Task { @MainActor [weak self] in
                self?.engine?.recordMouseClick(appKitLocation: loc)
            }
        }
        localClickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            let loc = NSEvent.mouseLocation
            Task { @MainActor [weak self] in
                self?.engine?.recordMouseClick(appKitLocation: loc)
            }
            return event
        }
    }

    private func removeInputMonitors() {
        if let g = globalClickMonitor {
            NSEvent.removeMonitor(g)
            globalClickMonitor = nil
        }
        if let l = localClickMonitor {
            NSEvent.removeMonitor(l)
            localClickMonitor = nil
        }
    }

    private func finishAndEncode() {
        guard let vm = viewModel, let eng = engine, vm.phase != .encoding else { return }
        timerTask?.cancel()
        cursorPollTask?.cancel()
        removeInputMonitors()
        vm.phase = .encoding
        (borderPanel?.contentView as? RecordBorderIndicatorView)?.isRecording = false

        let s = AppSettings.shared
        let srcAspect = max(0.3, currentFlippedRect.width / max(1, currentFlippedRect.height))
        let outH = 1080
        let outW = RecordingCompositionOptions.makeEven(min(2560, max(720, Int(round(Double(outH) * srcAspect)))))
        let options = RecordingCompositionOptions(
            fps: vm.fps,
            autoZoomEnabled: vm.autoZoom,
            zoomScale: CGFloat(s.recZoomScale),
            backdropPreset: s.recBackdropPreset,
            padding: CGFloat(s.recPadding),
            cornerRadius: CGFloat(s.recCornerRadius),
            shadowStrength: 0.65,
            showCursor: s.recShowCursor,
            showClickRipples: true,
            outputWidth: outW,
            outputHeight: outH
        )
        let cb = onFinished

        Task { @MainActor [weak self] in
            do {
                let result = try await eng.stopAndCompose(options: options)
                self?.stopInternal()
                cb?(result)
            } catch {
                self?.stopInternal()
                cb?(nil)
                HUDToast.show(
                    title: L10n.tr("Recording Composition Failed"),
                    subtitle: error.localizedDescription,
                    icon: "exclamationmark.triangle.fill",
                    accentColor: .systemOrange
                )
            }
        }
    }

    private func cancelRecording() {
        let cb = onFinished
        let eng = engine
        stopInternal()
        Task {
            await eng?.cancelAndCleanup()
        }
        cb?(nil)
    }

    private func stopInternal() {
        timerTask?.cancel()
        timerTask = nil
        cursorPollTask?.cancel()
        cursorPollTask = nil
        removeInputMonitors()

        if let b = borderPanel {
            borderPanel = nil
            b.orderOut(nil)
            DispatchQueue.main.async {
                b.contentView = nil
                b.close()
            }
        }
        if let h = hudPanel {
            hudPanel = nil
            h.ignoresMouseEvents = true
            h.orderOut(nil)
            DispatchQueue.main.async {
                h.contentViewController = nil
                h.close()
            }
        }
        engine = nil
        viewModel = nil
        onFinished = nil
        MemoryManager.scheduleIdleReclaim(delay: 1.5)
    }
}

private final class RecordBorderIndicatorView: NSView {
    var isRecording: Bool = false {
        didSet { needsDisplay = true }
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let inset = bounds.insetBy(dx: 2, dy: 2)
        let color = isRecording
            ? NSColor(hex: 0xEA580C).cgColor
            : StudioTheme.resolvedCGColor(StudioTheme.nsAccent)
        ctx.setStrokeColor(color)
        ctx.setLineWidth(2.4)
        ctx.setLineDash(phase: 0, lengths: [8, 5])
        ctx.stroke(inset)
    }
}

private enum ScreenRecordPhase {
    case ready, recording, paused, encoding
}

@MainActor
private final class ScreenRecorderHUDViewModel: ObservableObject {
    let width: Int
    let height: Int
    @Published var phase: ScreenRecordPhase = .ready
    @Published var fps: Int
    @Published var autoZoom: Bool
    @Published var captureSystemAudio: Bool
    @Published var captureMicrophone: Bool
    @Published var elapsedSeconds: Double = 0
    @Published var clickCount: Int = 0

    init(
        width: Int,
        height: Int,
        fps: Int,
        autoZoom: Bool,
        captureSystemAudio: Bool,
        captureMicrophone: Bool
    ) {
        self.width = width
        self.height = height
        self.fps = fps
        self.autoZoom = autoZoom
        self.captureSystemAudio = captureSystemAudio
        self.captureMicrophone = captureMicrophone
    }

    var formattedClock: String {
        let mins = Int(elapsedSeconds) / 60
        let secs = elapsedSeconds.truncatingRemainder(dividingBy: 60)
        return String(format: "%02d:%04.1f", mins, secs)
    }
}

private struct ScreenRecorderHUDView: View {
    @ObservedObject var model: ScreenRecorderHUDViewModel
    let onStartOrResume: () -> Void
    let onPause: () -> Void
    let onStopAndExport: () -> Void
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: 9) {
            switch model.phase {
            case .ready:
                HStack(spacing: 5) {
                    Circle().fill(Color(hex: 0xEA580C)).frame(width: 8, height: 8)
                    Text(L10n.tr("Recording {width}×{height}", ["width": "\(model.width)", "height": "\(model.height)"]))
                        .font(StudioTheme.fontMonoCaption)
                        .foregroundStyle(StudioTheme.inkPrimary)
                }

                Rectangle().fill(StudioTheme.divider).frame(width: 1, height: 18)

                Picker(L10n.tr("Frame Rate"), selection: $model.fps) {
                    Text("30fps").tag(30)
                    Text("60fps").tag(60)
                }
                .labelsHidden()
                .frame(width: 70)

                Toggle(L10n.tr("Auto-Zoom"), isOn: $model.autoZoom)
                    .toggleStyle(.checkbox)
                    .font(StudioTheme.fontCaptionMedium)
                    .foregroundStyle(StudioTheme.inkSecondary)

                Toggle(L10n.tr("System Audio"), isOn: $model.captureSystemAudio)
                    .toggleStyle(.checkbox)
                    .font(StudioTheme.fontCaptionMedium)
                    .foregroundStyle(StudioTheme.inkSecondary)

                Toggle(L10n.tr("Microphone"), isOn: $model.captureMicrophone)
                    .toggleStyle(.checkbox)
                    .font(StudioTheme.fontCaptionMedium)
                    .foregroundStyle(StudioTheme.inkSecondary)

                Spacer(minLength: 4)

                Button(L10n.tr("Cancel")) { onCancel() }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                Button {
                    onStartOrResume()
                } label: {
                    Label(L10n.tr("Record Screen"), systemImage: "video.fill")
                }
                .buttonStyle(StudioPrimaryButtonStyle(compact: true))

            case .recording, .paused:
                HStack(spacing: 6) {
                    Circle()
                        .fill(model.phase == .recording ? Color(hex: 0xEA580C) : StudioTheme.warning)
                        .frame(width: 9, height: 9)
                    Text(model.formattedClock)
                        .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(StudioTheme.inkPrimary)
                    Text(L10n.tr("· {count} focus clicks", ["count": "\(model.clickCount)"]))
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
                    Label(L10n.tr("Finish & Compose"), systemImage: "stop.fill")
                }
                .buttonStyle(StudioPrimaryButtonStyle(compact: true))

            case .encoding:
                ProgressView().controlSize(.small)
                Text(L10n.tr("Rendering auto-zoom MP4 & audio tracks…"))
                    .font(StudioTheme.fontBodyMedium)
                    .foregroundStyle(StudioTheme.inkPrimary)
                Spacer()
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(width: 584, height: 54)
        .background(AdaptiveFrostSurface(cornerRadius: 13))
        .shadow(color: Color.black.opacity(0.20), radius: 14, y: 6)
    }
}
