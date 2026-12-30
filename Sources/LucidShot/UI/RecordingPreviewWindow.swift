import Foundation
import AppKit
import SwiftUI
import AVFoundation
import AVKit
import UniformTypeIdentifiers
import LucidShotCore

@MainActor
final class RecordingPreviewWindowController {
    private static var activeWindows: [NSWindow] = []

    static func show(
        result: RecordedVideoResult,
        onSaveGoogleDrive: @escaping (URL, URL?) -> Void
    ) {
        let model = RecordingPreviewViewModel(result: result)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1040, height: 760),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.tr("LucidShot · Auto-Zoom Recording Studio")
        window.titleVisibility = .hidden
        window.minSize = NSSize(width: 900, height: 640)
        StudioWindowChrome.apply(to: window, floating: false)
        window.center()

        model.hostWindow = window

        let view = RecordingPreviewStudioView(
            model: model,
            onSaveGoogleDrive: {
                onSaveGoogleDrive(model.currentVideoURL, model.currentSRTURL)
            }
        )
        window.contentViewController = NSHostingController(rootView: LocalizedRootContainer { view })
        activeWindows.append(window)

        WindowLifecycleRegistry.shared.register(window) {
            model.cleanupPlayer()
            model.hostWindow = nil
            activeWindows.removeAll { $0 === window }
        }

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}

@MainActor
final class RecordingPreviewViewModel: ObservableObject {
    @Published var result: RecordedVideoResult
    @Published var player: AVPlayer

    @Published var autoZoomEnabled: Bool
    @Published var zoomScale: Double
    @Published var backdropPreset: BeautifyBackgroundPreset
    @Published var cornerRadius: Double
    @Published var showCursor: Bool
    @Published var fps: Int

    @Published var ttsServerURL: String
    @Published var ttsServerOnline: Bool = false
    @Published var ttsStatusNote: String = L10n.tr("Checking optional TTS server…")
    @Published var availablePresets: [TTSPresetInfo] = [
        TTSPresetInfo(
            name: "video_narrator",
            label: L10n.tr("Default Narrator"),
            model: "default",
            voiceID: "narrator",
            speed: 1.0,
            postprocess: "broadcast"
        )
    ]
    @Published var selectedPresetName: String
    @Published var narrationScriptText: String = L10n.tr("Welcome to this desktop walkthrough.\nAuto-zoom smoothly focuses on every click so key details stand out.")
    @Published var duckOriginalAudio: Bool

    @Published var subtitleCues: [SubtitleCue] = []
    @Published var isRenderingVideo: Bool = false
    @Published var isSynthesizingVoice: Bool = false
    @Published var voiceErrorText: String? = nil
    @Published var voiceSuccessText: String? = nil
    @Published var savedURL: URL? = nil

    weak var hostWindow: NSWindow?
    private let ttsClient = TTSNarrationClient()
    private let compositor = ScreenRecordingCompositor()
    /// 始终保留最近一次无 TTS 混音的纯视频成片，避免反复合成时重复压低原声
    private(set) var baseVideoURL: URL

    var currentVideoURL: URL { result.videoURL }
    var currentSRTURL: URL? { result.srtURL }

    init(result: RecordedVideoResult, skipProbe: Bool = false) {
        self.result = result
        self.baseVideoURL = result.videoURL
        self.player = AVPlayer(url: result.videoURL)

        let s = AppSettings.shared
        self.autoZoomEnabled = result.options.autoZoomEnabled
        self.zoomScale = Double(result.options.zoomScale)
        self.backdropPreset = result.options.backdropPreset
        self.cornerRadius = Double(result.options.cornerRadius)
        self.showCursor = result.options.showCursor
        self.fps = result.options.fps

        self.ttsServerURL = s.recTTSServerURL
        self.selectedPresetName = s.recTTSPreset
        self.duckOriginalAudio = s.recDuckOriginalAudio

        if !skipProbe {
            Task { await refreshTTSStatus() }
        }
    }

    func cleanupPlayer() {
        player.pause()
        player.replaceCurrentItem(with: nil)
    }

    func refreshTTSStatus() async {
        let preferred = ttsServerURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if let onlineEndpoint = await ttsClient.probeFirstHealthyEndpoint(preferred: preferred) {
            ttsServerURL = onlineEndpoint
            AppSettings.shared.recTTSServerURL = onlineEndpoint
            ttsServerOnline = true
            ttsStatusNote = L10n.tr("TTS Server Connected ({endpoint})", ["endpoint": onlineEndpoint])
            if let presetResp = try? await ttsClient.presets(baseURL: onlineEndpoint) {
                if !presetResp.presets.isEmpty {
                    availablePresets = presetResp.presets
                }
                if availablePresets.contains(where: { $0.name == selectedPresetName }) == false {
                    selectedPresetName = presetResp.defaultPreset
                }
            }
        } else {
            ttsServerOnline = false
            ttsStatusNote = L10n.tr("No local TTS server detected (offline MP4 export works normally)")
        }
    }

    func reRenderVideo() {
        guard !isRenderingVideo, let rawURL = result.rawVideoURL else {
            HUDToast.show(
                title: L10n.tr("Standalone Rendered Video"),
                subtitle: L10n.tr("No raw source track available to re-render"),
                icon: "info.circle",
                accentColor: .systemBlue
            )
            return
        }
        isRenderingVideo = true

        var opts = result.options
        opts.autoZoomEnabled = autoZoomEnabled
        opts.zoomScale = CGFloat(zoomScale)
        opts.backdropPreset = backdropPreset
        opts.cornerRadius = CGFloat(cornerRadius)
        opts.showCursor = showCursor
        opts.fps = fps

        AppSettings.shared.recAutoZoomEnabled = autoZoomEnabled
        AppSettings.shared.recZoomScale = zoomScale
        AppSettings.shared.recBackdropPreset = backdropPreset
        AppSettings.shared.recCornerRadius = cornerRadius
        AppSettings.shared.recShowCursor = showCursor
        AppSettings.shared.recFPS = fps

        let outURL = result.videoURL.deletingLastPathComponent()
            .appendingPathComponent("LucidShot_Rec_\(Int(Date().timeIntervalSince1970)).mp4")
        let meta = result.metadata
        let previousNarration = result.narrationAudioURL
        let previousSRT = result.srtURL
        let duck = duckOriginalAudio

        Task {
            do {
                try await compositor.recomposeVideo(
                    rawVideoURL: rawURL,
                    metadata: meta,
                    options: opts,
                    outputURL: outURL
                )
                self.baseVideoURL = outURL
                var finalURL = outURL
                if let narAudio = previousNarration, FileManager.default.isReadableFile(atPath: narAudio.path) {
                    let muxed = outURL.deletingLastPathComponent()
                        .appendingPathComponent(outURL.deletingPathExtension().lastPathComponent + "_dubbed.mp4")
                    try await ttsClient.muxNarrationIntoVideo(
                        videoURL: outURL,
                        narrationAudioURL: narAudio,
                        srtURL: previousSRT,
                        outputURL: muxed,
                        duckOriginalAudio: duck
                    )
                    finalURL = muxed
                }

                let attrs = try? FileManager.default.attributesOfItem(atPath: finalURL.path)
                let size = (attrs?[.size] as? Int64) ?? 0
                let asset = AVURLAsset(url: finalURL)
                let dur = (try? await asset.load(.duration)).map { CMTimeGetSeconds($0) } ?? result.durationSeconds

                self.player.pause()
                self.result = RecordedVideoResult(
                    videoURL: finalURL,
                    rawVideoURL: rawURL,
                    metadata: meta,
                    options: opts,
                    pixelWidth: opts.outputWidth,
                    pixelHeight: opts.outputHeight,
                    durationSeconds: max(0.2, dur),
                    fileSizeBytes: size,
                    srtURL: previousSRT,
                    narrationAudioURL: previousNarration
                )
                self.player.replaceCurrentItem(with: AVPlayerItem(url: finalURL))
                await self.player.seek(to: .zero)
                self.isRenderingVideo = false
                HUDToast.show(title: L10n.tr("Video Re-Rendered"), icon: "sparkles", accentColor: StudioTheme.nsAccent, duration: 2.2)
            } catch {
                self.isRenderingVideo = false
                HUDToast.show(title: L10n.tr("Re-Render Failed"), subtitle: error.localizedDescription, icon: "exclamationmark.triangle.fill", accentColor: .systemOrange)
            }
        }
    }

    func synthesizeAndMuxTTS() {
        guard !isSynthesizingVoice else { return }
        voiceErrorText = nil
        voiceSuccessText = nil

        let rawLines = narrationScriptText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !rawLines.isEmpty else {
            voiceErrorText = TTSNarrationError.emptyScript.localizedDescription
            return
        }

        let lines = rawLines.map { NarrationLineInput(text: $0, pauseAfterMs: 320) }
        isSynthesizingVoice = true
        AppSettings.shared.recTTSPreset = selectedPresetName
        AppSettings.shared.recDuckOriginalAudio = duckOriginalAudio

        let endpoint = ttsServerURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let sourceBaseVideo = baseVideoURL
        let workDir = sourceBaseVideo.deletingLastPathComponent()
            .appendingPathComponent("tts_narration_\(Int(Date().timeIntervalSince1970))", isDirectory: true)
        let presetName = selectedPresetName
        let duck = duckOriginalAudio

        Task {
            do {
                let assembled = try await ttsClient.synthesizeBatchAndAssemble(
                    lines: lines,
                    preset: presetName,
                    baseURL: endpoint,
                    workDir: workDir
                )

                let dubbedURL = sourceBaseVideo.deletingLastPathComponent()
                    .appendingPathComponent(sourceBaseVideo.deletingPathExtension().lastPathComponent + "_narrated.mp4")

                try await ttsClient.muxNarrationIntoVideo(
                    videoURL: sourceBaseVideo,
                    narrationAudioURL: assembled.audioURL,
                    srtURL: assembled.srtURL,
                    outputURL: dubbedURL,
                    duckOriginalAudio: duck
                )

                let attrs = try? FileManager.default.attributesOfItem(atPath: dubbedURL.path)
                let size = (attrs?[.size] as? Int64) ?? 0
                let asset = AVURLAsset(url: dubbedURL)
                let dur = (try? await asset.load(.duration)).map { CMTimeGetSeconds($0) } ?? result.durationSeconds

                self.subtitleCues = assembled.cues
                self.player.pause()
                self.result = RecordedVideoResult(
                    videoURL: dubbedURL,
                    rawVideoURL: result.rawVideoURL,
                    metadata: result.metadata,
                    options: result.options,
                    pixelWidth: result.pixelWidth,
                    pixelHeight: result.pixelHeight,
                    durationSeconds: max(0.2, dur),
                    fileSizeBytes: size,
                    srtURL: assembled.srtURL,
                    narrationAudioURL: assembled.audioURL
                )
                self.player.replaceCurrentItem(with: AVPlayerItem(url: dubbedURL))
                self.player.play()
                self.isSynthesizingVoice = false
                self.ttsServerOnline = true
                self.voiceSuccessText = L10n.tr(
                    "Synthesized {count} lines ({hits} cached) with SRT subtitles",
                    ["count": "\(assembled.totalItems)", "hits": "\(assembled.cacheHits)"]
                )
            } catch {
                self.isSynthesizingVoice = false
                self.voiceErrorText = error.localizedDescription
            }
        }
    }

    func quickSaveLocal() {
        let dirURL = URL(fileURLWithPath: AppSettings.shared.localSaveFolder, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)
            let tsFmt = DateFormatter()
            tsFmt.dateFormat = "yyyyMMdd_HHmmss"
            let stem = "LucidShot_Rec_\(tsFmt.string(from: Date()))"
            let dest = dirURL.appendingPathComponent("\(stem).mp4")
            try FileManager.default.copyItem(at: result.videoURL, to: dest)
            if let srt = result.srtURL, FileManager.default.isReadableFile(atPath: srt.path) {
                let srtDest = dest.deletingPathExtension().appendingPathExtension("srt")
                try? FileManager.default.removeItem(at: srtDest)
                try? FileManager.default.copyItem(at: srt, to: srtDest)
            }
            savedURL = dest
            HUDToast.show(
                title: L10n.tr("Recording Saved Locally"),
                subtitle: dest.lastPathComponent,
                icon: "checkmark.circle.fill",
                accentColor: .systemGreen,
                duration: 4.0,
                actionTitle: L10n.tr("Show in Finder"),
                onAction: { NSWorkspace.shared.activateFileViewerSelecting([dest]) }
            )
        } catch {
            HUDToast.show(title: L10n.tr("Save Failed"), subtitle: error.localizedDescription, icon: "exclamationmark.triangle.fill", accentColor: .systemOrange)
        }
    }

    func saveAsLocal() {
        let panel = NSSavePanel()
        panel.title = L10n.tr("Export MP4 & SRT Subtitles")
        let dirURL = URL(fileURLWithPath: AppSettings.shared.localSaveFolder, isDirectory: true)
        try? FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)
        panel.directoryURL = dirURL
        panel.nameFieldStringValue = result.videoURL.lastPathComponent
        panel.allowedContentTypes = [.mpeg4Movie]

        let finishSave: (URL?) -> Void = { [weak self] dest in
            guard let self, let dest else { return }
            do {
                if FileManager.default.fileExists(atPath: dest.path) {
                    try FileManager.default.removeItem(at: dest)
                }
                try FileManager.default.copyItem(at: self.result.videoURL, to: dest)
                if let srt = self.result.srtURL, FileManager.default.isReadableFile(atPath: srt.path) {
                    let srtDest = dest.deletingPathExtension().appendingPathExtension("srt")
                    try? FileManager.default.removeItem(at: srtDest)
                    try? FileManager.default.copyItem(at: srt, to: srtDest)
                }
                self.savedURL = dest
                HUDToast.show(
                    title: L10n.tr("Recording Exported"),
                    subtitle: dest.lastPathComponent,
                    icon: "checkmark.circle.fill",
                    accentColor: .systemGreen,
                    duration: 4.0,
                    actionTitle: L10n.tr("Show in Finder"),
                    onAction: { NSWorkspace.shared.activateFileViewerSelecting([dest]) }
                )
            } catch {
                HUDToast.show(title: L10n.tr("Export Failed"), subtitle: error.localizedDescription, icon: "exclamationmark.triangle.fill", accentColor: .systemOrange)
            }
        }

        if let win = hostWindow {
            panel.beginSheetModal(for: win) { response in
                if response == .OK {
                    Task { @MainActor in finishSave(panel.url) }
                }
            }
        } else if panel.runModal() == .OK {
            finishSave(panel.url)
        }
    }
}

private struct AVPlayerStageView: NSViewRepresentable {
    let player: AVPlayer

    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView()
        view.controlsStyle = .floating
        view.showsFullScreenToggleButton = false
        view.player = player
        return view
    }

    func updateNSView(_ nsView: AVPlayerView, context: Context) {
        if nsView.player !== player {
            nsView.player = player
        }
    }
}

struct RecordingPreviewStudioView: View {
    @ObservedObject var model: RecordingPreviewViewModel
    var snapshotPosterImage: NSImage? = nil
    let onSaveGoogleDrive: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            // 左侧：视频播放舞台 + SRT 字幕预览条
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    HStack(spacing: 7) {
                        Circle().fill(Color(hex: 0xEA580C)).frame(width: 8, height: 8)
                        Text(L10n.tr("Auto-Zoom Recording Studio"))
                            .font(StudioTheme.fontHeading)
                            .foregroundStyle(StudioTheme.inkPrimary)
                    }
                    Spacer()
                    Text("\(model.result.pixelWidth)×\(model.result.pixelHeight) · \(model.result.options.fps)fps · \(model.result.formattedDuration) · \(model.result.formattedSize)")
                        .font(StudioTheme.fontMonoCaption)
                        .foregroundStyle(StudioTheme.inkSecondary)
                }
                .padding(.top, 34)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                .background(StudioTheme.sidebarBG)

                Rectangle().fill(StudioTheme.divider).frame(height: 1)

                ZStack {
                    StudioTheme.surfaceWell
                    if let poster = snapshotPosterImage {
                        Image(nsImage: poster)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(StudioTheme.borderSubtle, lineWidth: 1)
                            )
                            .padding(20)
                    } else {
                        AVPlayerStageView(player: model.player)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(StudioTheme.borderSubtle, lineWidth: 1)
                            )
                            .padding(20)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                if !model.subtitleCues.isEmpty {
                    Rectangle().fill(StudioTheme.divider).frame(height: 1)
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Label(L10n.tr("SRT Subtitle Timeline ({count} cues)", ["count": "\(model.subtitleCues.count)"]), systemImage: "captions.bubble")
                                .font(StudioTheme.fontCaptionMedium)
                                .foregroundStyle(StudioTheme.inkPrimary)
                            Spacer()
                            if let srt = model.result.srtURL {
                                Text(srt.lastPathComponent)
                                    .font(StudioTheme.fontMonoCaption)
                                    .foregroundStyle(StudioTheme.inkMuted)
                            }
                        }
                        ScrollView(.vertical, showsIndicators: true) {
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(model.subtitleCues) { cue in
                                    HStack(alignment: .top, spacing: 8) {
                                        Text(cue.formattedTimeRange)
                                            .font(.system(size: 10.5, design: .monospaced))
                                            .foregroundStyle(StudioTheme.accent)
                                            .frame(width: 176, alignment: .leading)
                                        Text(cue.text)
                                            .font(StudioTheme.fontCaption)
                                            .foregroundStyle(StudioTheme.inkPrimary)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                }
                            }
                        }
                        .frame(maxHeight: 96)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(StudioTheme.sidebarBG)
                }

                Rectangle().fill(StudioTheme.divider).frame(height: 1)

                // 底部固定操作区
                HStack(spacing: 8) {
                    Button(L10n.tr("Show in Finder")) {
                        NSWorkspace.shared.activateFileViewerSelecting([model.savedURL ?? model.result.videoURL])
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                    Spacer()

                    Button(L10n.tr("Save to Drive")) {
                        onSaveGoogleDrive()
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                    Button(L10n.tr("Quick Save")) {
                        model.quickSaveLocal()
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                    Button(L10n.tr("Export MP4 + SRT…")) {
                        model.saveAsLocal()
                    }
                    .buttonStyle(StudioPrimaryButtonStyle(compact: false))
                    .keyboardShortcut("s", modifiers: [.command])
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(StudioTheme.sidebarBG)
            }

            Rectangle().fill(StudioTheme.divider).frame(width: 1)

            // 右侧：画面调节 + 可选 TTS 配音字幕侧边栏（上方可滚动，主行动按钮固定底部不遮挡）
            VStack(spacing: 0) {
                ScrollView(showsIndicators: true) {
                    VStack(alignment: .leading, spacing: 13) {
                        // 1. 画面与自动缩放
                        VStack(alignment: .leading, spacing: 10) {
                            StudioSectionHeader(title: L10n.tr("Canvas & Auto-Zoom"), subtitle: L10n.tr("Backdrop, corner radius & smooth click-zoom"))
                                .padding(.top, 24)

                            HStack {
                                Text(L10n.tr("Auto-Zoom on Clicks"))
                                    .font(StudioTheme.fontBodyMedium)
                                    .foregroundStyle(StudioTheme.inkPrimary)
                                Spacer()
                                Toggle("", isOn: $model.autoZoomEnabled)
                                    .labelsHidden()
                                    .toggleStyle(.switch)
                                    .tint(StudioTheme.accent)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(L10n.tr("Zoom Scale"))
                                        .font(StudioTheme.fontCaptionMedium)
                                        .foregroundStyle(StudioTheme.inkSecondary)
                                    Spacer()
                                    Text(String(format: "%.2f×", model.zoomScale))
                                        .font(StudioTheme.fontMonoCaption)
                                        .foregroundStyle(StudioTheme.inkPrimary)
                                }
                                Slider(
                                    value: Binding(
                                        get: { model.zoomScale },
                                        set: { model.zoomScale = ($0 * 20).rounded() / 20.0 }
                                    ),
                                    in: 1.2...2.5
                                )
                                    .tint(StudioTheme.accent)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(L10n.tr("Corner Radius"))
                                        .font(StudioTheme.fontCaptionMedium)
                                        .foregroundStyle(StudioTheme.inkSecondary)
                                    Spacer()
                                    Text("\(Int(model.cornerRadius)) px")
                                        .font(StudioTheme.fontMonoCaption)
                                        .foregroundStyle(StudioTheme.inkPrimary)
                                }
                                Slider(
                                    value: Binding(
                                        get: { model.cornerRadius },
                                        set: { model.cornerRadius = $0.rounded() }
                                    ),
                                    in: 0...28
                                )
                                    .tint(StudioTheme.accent)
                            }

                            HStack {
                                Text(L10n.tr("Crisp Vector Cursor"))
                                    .font(StudioTheme.fontBodyMedium)
                                    .foregroundStyle(StudioTheme.inkPrimary)
                                Spacer()
                                Toggle("", isOn: $model.showCursor)
                                    .labelsHidden()
                                    .toggleStyle(.switch)
                                    .tint(StudioTheme.accent)
                            }

                            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                                ForEach(BeautifyBackgroundPreset.allCases) { preset in
                                    let selected = (model.backdropPreset == preset)
                                    Button {
                                        model.backdropPreset = preset
                                    } label: {
                                        HStack(spacing: 6) {
                                            RoundedRectangle(cornerRadius: 4)
                                                .fill(
                                                    LinearGradient(
                                                        colors: preset.gradientNSColors.map { Color(nsColor: $0) },
                                                        startPoint: .topLeading,
                                                        endPoint: .bottomTrailing
                                                    )
                                                )
                                                .frame(width: 18, height: 18)
                                            Text(preset.displayName)
                                                .font(StudioTheme.fontCaptionMedium)
                                                .foregroundStyle(StudioTheme.inkPrimary)
                                            Spacer(minLength: 0)
                                        }
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 5)
                                        .background(
                                            RoundedRectangle(cornerRadius: 7)
                                                .fill(selected ? StudioTheme.accentSoft : StudioTheme.surfaceElevated)
                                                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(selected ? StudioTheme.accentBorder : StudioTheme.borderSubtle, lineWidth: 1))
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            HStack {
                                Picker(L10n.tr("Frame Rate"), selection: $model.fps) {
                                    Text("30 fps").tag(30)
                                    Text("60 fps").tag(60)
                                }
                                .labelsHidden()
                                .pickerStyle(.segmented)
                                .frame(width: 130)

                                Spacer()

                                Button {
                                    model.reRenderVideo()
                                } label: {
                                    HStack(spacing: 5) {
                                        if model.isRenderingVideo {
                                            ProgressView().controlSize(.small)
                                        }
                                        Text(model.isRenderingVideo ? L10n.tr("Rendering…") : L10n.tr("Apply & Re-Render"))
                                    }
                                }
                                .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                                .disabled(model.isRenderingVideo)
                            }
                        }

                        Rectangle().fill(StudioTheme.divider).frame(height: 1)

                        // 2. 可选自定义 TTS 解说配音与字幕
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                StudioSectionHeader(title: L10n.tr("AI Voiceover (Optional TTS)"), subtitle: L10n.tr("Connect a compatible HTTP TTS server to mux narration & SRT subtitles"))
                                Spacer()
                                Circle()
                                    .fill(model.ttsServerOnline ? StudioTheme.success : StudioTheme.warning)
                                    .frame(width: 8, height: 8)
                            }

                            Text(model.ttsStatusNote)
                                .font(StudioTheme.fontCaption)
                                .foregroundStyle(model.ttsServerOnline ? StudioTheme.success : StudioTheme.inkSecondary)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(L10n.tr("TTS Server URL"))
                                    .font(StudioTheme.fontCaptionMedium)
                                    .foregroundStyle(StudioTheme.inkSecondary)
                                HStack(spacing: 6) {
                                    TextField("http://127.0.0.1:18785", text: $model.ttsServerURL)
                                        .textFieldStyle(.plain)
                                        .font(StudioTheme.fontMonoCaption)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 6)
                                        .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 7))
                                        .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
                                    Button(L10n.tr("Check")) {
                                        Task { await model.refreshTTSStatus() }
                                    }
                                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                                }
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text(L10n.tr("Voice Preset"))
                                    .font(StudioTheme.fontCaptionMedium)
                                    .foregroundStyle(StudioTheme.inkSecondary)
                                Picker("", selection: $model.selectedPresetName) {
                                    ForEach(model.availablePresets) { p in
                                        Text(Self.concisePresetDisplay(p)).tag(p.name)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.menu)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text(L10n.tr("Narration Script (each line generates one synced subtitle cue)"))
                                    .font(StudioTheme.fontCaptionMedium)
                                    .foregroundStyle(StudioTheme.inkSecondary)
                                TextEditor(text: $model.narrationScriptText)
                                    .font(StudioTheme.fontBody)
                                    .scrollContentBackground(.hidden)
                                    .padding(7)
                                    .frame(height: 74)
                                    .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
                                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(StudioTheme.borderStrong, lineWidth: 1))
                            }

                            HStack {
                                Text(L10n.tr("Auto-Duck System Audio (-18 dB)"))
                                    .font(StudioTheme.fontCaptionMedium)
                                    .foregroundStyle(StudioTheme.inkPrimary)
                                Spacer()
                                Toggle("", isOn: $model.duckOriginalAudio)
                                    .labelsHidden()
                                    .toggleStyle(.switch)
                                    .tint(StudioTheme.accent)
                            }
                        }
                        .padding(.bottom, 8)
                    }
                    .padding(.horizontal, 18)
                }

                Rectangle().fill(StudioTheme.divider).frame(height: 1)

                VStack(spacing: 8) {
                    if let err = model.voiceErrorText {
                        Text(err)
                            .font(StudioTheme.fontCaption)
                            .foregroundStyle(StudioTheme.danger)
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(StudioTheme.danger.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
                    }

                    if let ok = model.voiceSuccessText {
                        Text(ok)
                            .font(StudioTheme.fontCaption)
                            .foregroundStyle(StudioTheme.success)
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(StudioTheme.success.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
                    }

                    Button {
                        model.synthesizeAndMuxTTS()
                    } label: {
                        HStack(spacing: 6) {
                            if model.isSynthesizingVoice {
                                ProgressView().controlSize(.small)
                            }
                            Text(model.isSynthesizingVoice ? L10n.tr("Synthesizing & muxing voiceover…") : L10n.tr("Synthesize Voiceover & Subtitles"))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(StudioPrimaryButtonStyle(compact: false))
                    .disabled(model.isSynthesizingVoice)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
            }
            .frame(width: 326)
            .background(
                ZStack {
                    LightFrostBackdrop(cornerRadius: 0, material: .sidebar)
                    StudioTheme.sidebarBG.opacity(0.68)
                }
            )
        }
        .frame(minWidth: 900, minHeight: 640)
        .background(StudioTheme.canvasBG)
        .ignoresSafeArea(.container, edges: .top)
    }

    private static func concisePresetDisplay(_ preset: TTSPresetInfo) -> String {
        let baseLabel = preset.label
            .components(separatedBy: "（").first?
            .components(separatedBy: "·").first?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? preset.label
        let short = baseLabel.isEmpty ? preset.name : String(baseLabel.prefix(12))
        return "\(preset.name) · \(short)"
    }
}

/// 命令行预览与导出快照入口（用于 --snapshot-recording-preview <dir> 自动化视觉验收）
@MainActor
enum RecordingPreviewSnapshotRunner {
    static func runAndExitIfRequested() {
        let args = CommandLine.arguments
        guard let flagIdx = args.firstIndex(of: "--snapshot-recording-preview"),
              flagIdx + 1 < args.count else {
            return
        }
        let outDir = URL(fileURLWithPath: args[flagIdx + 1], isDirectory: true)
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)

        DispatchQueue.main.asyncAfter(deadline: .now() + 60.0) {
            fputs("Snapshot timeout after 60s\n", stderr)
            Darwin.exit(2)
        }

        Task.detached(priority: .userInitiated) {
            do {
                try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
                let compositor = ScreenRecordingCompositor()
                let (frames, baseMeta) = ScreenRecordingCompositor.makeDemoFrames(width: 1280, height: 720, duration: 2.6, fps: 15)
                let meta = RecordingSessionMetadata(
                    rawVideoFilename: baseMeta.rawVideoFilename,
                    durationSeconds: 2.6,
                    sourceWidth: 1280,
                    sourceHeight: 720,
                    cursorSamples: [
                        RecordedCursorSample(time: 0.0, normalizedPoint: CGPoint(x: 0.25, y: 0.35)),
                        RecordedCursorSample(time: 0.5, normalizedPoint: CGPoint(x: 0.62, y: 0.48)),
                        RecordedCursorSample(time: 1.4, normalizedPoint: CGPoint(x: 0.68, y: 0.52)),
                        RecordedCursorSample(time: 2.6, normalizedPoint: CGPoint(x: 0.72, y: 0.56))
                    ],
                    clicks: [
                        RecordedMouseClick(time: 0.5, normalizedPoint: CGPoint(x: 0.62, y: 0.48))
                    ]
                )
                let options = RecordingCompositionOptions(
                    fps: 15,
                    autoZoomEnabled: true,
                    zoomScale: 1.75,
                    backdropPreset: .glacierFrost,
                    padding: 48,
                    cornerRadius: 16,
                    shadowStrength: 0.65,
                    showCursor: true,
                    showClickRipples: true,
                    outputWidth: 1280,
                    outputHeight: 720
                )
                let demoMP4 = outDir.appendingPathComponent("demo_recording.mp4")
                try await compositor.exportMP4(frames: frames, metadata: meta, options: options, outputURL: demoMP4)

                // Extract 3 keyframes (intro 1.0x / zoom focus 1.75x / outro 1.0x)
                let asset = AVURLAsset(url: demoMP4)
                let generator = AVAssetImageGenerator(asset: asset)
                generator.appliesPreferredTrackTransform = true
                generator.requestedTimeToleranceBefore = .zero
                generator.requestedTimeToleranceAfter = .zero

                let keyTimes: [(String, Double)] = [
                    ("frame_01_intro.png", 0.05),
                    ("frame_02_zoom.png", 0.68),
                    ("frame_03_outro.png", 2.45)
                ]
                var zoomPosterCG: CGImage?
                for (name, sec) in keyTimes {
                    let cm = CMTime(seconds: sec, preferredTimescale: 600)
                    if let cg = try? generator.copyCGImage(at: cm, actualTime: nil) {
                        writePNG(cg, to: outDir.appendingPathComponent(name))
                        if name == "frame_02_zoom.png" {
                            zoomPosterCG = cg
                        }
                    }
                }

                let fileSize = (try? FileManager.default.attributesOfItem(atPath: demoMP4.path)[.size] as? Int64) ?? 0
                let poster = zoomPosterCG
                let rawIntroCG = frames.first?.0
                await MainActor.run {
                    L10n.setLanguage(.en)
                    AppSettings.shared.appLanguage = .en
                    SettingsWindowState.shared.selectedTab = .general

                    let result = RecordedVideoResult(
                        videoURL: demoMP4,
                        rawVideoURL: nil,
                        metadata: meta,
                        options: options,
                        pixelWidth: 1280,
                        pixelHeight: 720,
                        durationSeconds: 2.6,
                        fileSizeBytes: fileSize
                    )

                    let vm = RecordingPreviewViewModel(result: result, skipProbe: true)
                    vm.ttsServerOnline = true
                    vm.ttsStatusNote = L10n.tr("TTS Server Connected (http://127.0.0.1:18785)")
                    vm.subtitleCues = [
                        SubtitleCue(id: "s01", index: 1, startMs: 0, endMs: 920, text: L10n.tr("Welcome to this desktop walkthrough.")),
                        SubtitleCue(id: "s02", index: 2, startMs: 1240, endMs: 2000, text: L10n.tr("Auto-zoom smoothly focuses on every click so key details stand out."))
                    ]

                    let posterNS: NSImage? = poster.map { NSImage(cgImage: $0, size: NSSize(width: $0.width, height: $0.height)) }
                    let previewView = RecordingPreviewStudioView(model: vm, snapshotPosterImage: posterNS, onSaveGoogleDrive: {})
                    renderSnapshot(view: previewView, appearance: NSAppearance(named: .aqua), size: NSSize(width: 1040, height: 760), to: outDir.appendingPathComponent("preview_light.png"))
                    renderSnapshot(view: previewView, appearance: NSAppearance(named: .darkAqua), size: NSSize(width: 1040, height: 760), to: outDir.appendingPathComponent("preview_dark.png"))
                    vm.cleanupPlayer()

                    // Settings (General tab showcasing 10-language switcher & shortcuts)
                    let settingsView = SettingsRootView()
                    renderSnapshot(view: settingsView, appearance: NSAppearance(named: .aqua), size: NSSize(width: 880, height: 640), to: outDir.appendingPathComponent("settings_light.png"))
                    renderSnapshot(view: settingsView, appearance: NSAppearance(named: .darkAqua), size: NSSize(width: 880, height: 640), to: outDir.appendingPathComponent("settings_dark.png"))

                    // Beautify Studio (Cobalt Aurora backdrop + macOS window bar wrapping the crisp demo screenshot)
                    if let sourceCG = rawIntroCG {
                        let sourceNS = NSImage(cgImage: sourceCG, size: NSSize(width: sourceCG.width, height: sourceCG.height))
                        let beautifyVM = BeautifyViewModel(sourceImage: sourceNS)
                        beautifyVM.background = .cobaltAurora
                        beautifyVM.padding = 56
                        beautifyVM.cornerRadius = 16
                        beautifyVM.shadowStrength = 0.70
                        beautifyVM.showMacWindowBar = true
                        beautifyVM.renderedImage = BeautifyService.render(image: sourceNS, options: beautifyVM.currentOptions)
                        let beautifyView = BeautifyStudioView(
                            model: beautifyVM,
                            onPin: { _ in },
                            onGoogleDrive: { _ in },
                            onSaveLocal: { _ in }
                        )
                        renderSnapshot(view: beautifyView, appearance: NSAppearance(named: .aqua), size: NSSize(width: 940, height: 660), to: outDir.appendingPathComponent("beautify_studio.png"))
                    }

                    Darwin.exit(0)
                }
            } catch {
                fputs("Snapshot error: \(error.localizedDescription)\n", stderr)
                Darwin.exit(1)
            }
        }
        app.run()
    }

    private static func renderSnapshot<V: View>(
        view: V,
        appearance: NSAppearance?,
        size: NSSize = NSSize(width: 1040, height: 760),
        to url: URL
    ) {
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.appearance = appearance
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.contentViewController = NSHostingController(rootView: LocalizedRootContainer { view })
        guard let contentView = window.contentView else { return }
        contentView.appearance = appearance
        contentView.frame = NSRect(origin: .zero, size: size)
        contentView.layoutSubtreeIfNeeded()
        if let rep = contentView.bitmapImageRepForCachingDisplay(in: contentView.bounds) {
            contentView.cacheDisplay(in: contentView.bounds, to: rep)
            if let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: url, options: .atomic)
            }
        }
    }

    nonisolated private static func writePNG(_ cgImage: CGImage, to url: URL) {
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
        CGImageDestinationAddImage(dest, cgImage, nil)
        _ = CGImageDestinationFinalize(dest)
    }
}
