import Foundation
import AppKit
import CoreGraphics
import CoreMedia
@preconcurrency import AVFoundation
import ScreenCaptureKit
import LucidShotCore

enum ScreenRecorderError: LocalizedError {
    case permissionDenied
    case displayNotFound
    case writerFailed(String)
    case streamStartFailed(String)
    case noFramesCaptured

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return L10n.tr("Screen Recording permission is not granted. Enable LucidShot in System Settings → Privacy & Security → Screen & System Audio Recording.")
        case .displayNotFound:
            return L10n.tr("Target display not found.")
        case .writerFailed(let msg):
            return L10n.tr("Recording write failed: {message}", ["message": msg])
        case .streamStartFailed(let msg):
            return L10n.tr("Failed to start ScreenCaptureKit stream: {message}", ["message": msg])
        case .noFramesCaptured:
            return L10n.tr("Recording was too short — no frames captured.")
        }
    }
}

/// SCStream 高清屏幕与系统音频录制服务（强制关闭系统指针以防双光标 + 静音轨兜底 + 鼠标点击轨迹采集）
final class ScreenRecorderEngine: NSObject, SCStreamOutput, SCStreamDelegate, @unchecked Sendable {
    private let displayID: CGDirectDisplayID
    private let flippedRect: CGRect
    private let appKitScreenRect: CGRect
    private let backingScale: CGFloat

    private let sampleQueue = DispatchQueue(label: "io.github.congxiao9399.LucidShot.screenRecorderSample", qos: .userInitiated)
    private let stateLock = NSLock()

    private var stream: SCStream?
    private var writer: AVAssetWriter?
    private var videoInput: AVAssetWriterInput?
    private var audioInput: AVAssetWriterInput?
    private var micInput: AVAssetWriterInput?

    private var rawVideoURL: URL?
    private var sessionStarted = false
    private var firstVideoPTS: CMTime = .zero
    private var lastVideoPTS: CMTime = .zero
    private var receivedVideoFrames = 0
    private var receivedAudioSamples = 0
    private var receivedMicSamples = 0
    private var isPaused = false
    private var isRecording = false

    private var captureStartTime: CFAbsoluteTime = 0
    private var pauseStartTime: CFAbsoluteTime?
    private var totalPausedSeconds: TimeInterval = 0

    private var sourcePixelWidth: Int = 1280
    private var sourcePixelHeight: Int = 720
    private var targetFPS: Int = 30
    private var captureSystemAudio: Bool = true
    private var captureMicrophone: Bool = false

    private var cursorSamples: [RecordedCursorSample] = []
    private var clicks: [RecordedMouseClick] = []

    init(
        displayID: CGDirectDisplayID,
        flippedRect: CGRect,
        appKitScreenRect: CGRect,
        backingScale: CGFloat
    ) {
        self.displayID = displayID
        self.flippedRect = flippedRect
        self.appKitScreenRect = appKitScreenRect
        self.backingScale = backingScale
        super.init()
    }

    var currentElapsedSeconds: TimeInterval {
        stateLock.withLock {
            guard captureStartTime > 0 else { return 0 }
            let now = pauseStartTime ?? CFAbsoluteTimeGetCurrent()
            return max(0, now - captureStartTime - totalPausedSeconds)
        }
    }

    var currentClickCount: Int {
        stateLock.withLock { clicks.count }
    }

    static func computeStreamSourceRect(
        flippedRect: CGRect,
        displayWidth: Int,
        displayHeight: Int
    ) -> CGRect {
        let dw = CGFloat(max(2, displayWidth))
        let dh = CGFloat(max(2, displayHeight))
        let minX = max(0, min(dw - 4, floor(flippedRect.minX)))
        let minY = max(0, min(dh - 4, floor(flippedRect.minY)))
        let w = max(4, min(dw - minX, ceil(flippedRect.width)))
        let h = max(4, min(dh - minY, ceil(flippedRect.height)))
        return CGRect(x: minX, y: minY, width: w, height: h)
    }

    static func computeEvenPixelSize(
        sourceRect: CGRect,
        backingScale: CGFloat,
        maxDimension: Int = 2560
    ) -> (width: Int, height: Int) {
        var pw = Int(round(sourceRect.width * backingScale))
        var ph = Int(round(sourceRect.height * backingScale))
        if max(pw, ph) > maxDimension {
            let ratio = Double(maxDimension) / Double(max(pw, ph))
            pw = Int(round(Double(pw) * ratio))
            ph = Int(round(Double(ph) * ratio))
        }
        pw = RecordingCompositionOptions.makeEven(max(64, pw))
        ph = RecordingCompositionOptions.makeEven(max(64, ph))
        return (pw, ph)
    }

    static var recordingsRootDirectory: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("LucidShot/Recordings", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func start(fps: Int, captureSystemAudio: Bool, captureMicrophone: Bool) async throws {
        guard CGPreflightScreenCaptureAccess() else {
            _ = CGRequestScreenCaptureAccess()
            throw ScreenRecorderError.permissionDenied
        }

        self.targetFPS = (fps == 60) ? 60 : 30
        self.captureSystemAudio = captureSystemAudio
        self.captureMicrophone = captureMicrophone

        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        guard let scDisplay = content.displays.first(where: { $0.displayID == displayID }) else {
            throw ScreenRecorderError.displayNotFound
        }

        let myPID = ProcessInfo.processInfo.processIdentifier
        let excludedApps = content.applications.filter { $0.processID == myPID }
        let filter = SCContentFilter(display: scDisplay, excludingApplications: excludedApps, exceptingWindows: [])

        let srcRect = Self.computeStreamSourceRect(
            flippedRect: flippedRect,
            displayWidth: scDisplay.width,
            displayHeight: scDisplay.height
        )
        let pxSize = Self.computeEvenPixelSize(sourceRect: srcRect, backingScale: backingScale)
        self.sourcePixelWidth = pxSize.width
        self.sourcePixelHeight = pxSize.height

        let sessionDir = Self.recordingsRootDirectory
        Self.pruneOldRecordings(in: sessionDir, keepLatest: 12)
        let tsFmt = DateFormatter()
        tsFmt.dateFormat = "yyyyMMdd_HHmmss"
        let rawURL = sessionDir.appendingPathComponent("LucidShot_Raw_\(tsFmt.string(from: Date())).mp4")
        try? FileManager.default.removeItem(at: rawURL)

        let assetWriter: AVAssetWriter
        do {
            assetWriter = try AVAssetWriter(outputURL: rawURL, fileType: .mp4)
        } catch {
            throw ScreenRecorderError.writerFailed(error.localizedDescription)
        }

        let vSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: pxSize.width,
            AVVideoHeightKey: pxSize.height,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: max(4_000_000, pxSize.width * pxSize.height * 6),
                AVVideoExpectedSourceFrameRateKey: self.targetFPS,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
            ]
        ]
        let vInput = AVAssetWriterInput(mediaType: .video, outputSettings: vSettings)
        vInput.expectsMediaDataInRealTime = true

        let aSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 48_000,
            AVNumberOfChannelsKey: 2,
            AVEncoderBitRateKey: 128_000
        ]
        let aInput = AVAssetWriterInput(mediaType: .audio, outputSettings: aSettings)
        aInput.expectsMediaDataInRealTime = true

        guard assetWriter.canAdd(vInput), assetWriter.canAdd(aInput) else {
            throw ScreenRecorderError.writerFailed(L10n.tr("Unable to configure audio/video writer channels"))
        }
        assetWriter.add(vInput)
        assetWriter.add(aInput)

        var mInput: AVAssetWriterInput?
        if #available(macOS 15.0, *), captureMicrophone {
            let micSettings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: 48_000,
                AVNumberOfChannelsKey: 2,
                AVEncoderBitRateKey: 128_000
            ]
            let mi = AVAssetWriterInput(mediaType: .audio, outputSettings: micSettings)
            mi.expectsMediaDataInRealTime = true
            if assetWriter.canAdd(mi) {
                assetWriter.add(mi)
                mInput = mi
            }
        }

        guard assetWriter.startWriting() else {
            throw ScreenRecorderError.writerFailed(assetWriter.error?.localizedDescription ?? "startWriting failed")
        }

        let config = SCStreamConfiguration()
        config.sourceRect = srcRect
        config.width = pxSize.width
        config.height = pxSize.height
        config.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(self.targetFPS))
        config.showsCursor = false // 强制关闭系统指针绘制，由合成器绘制单份高清指针，彻底杜绝双光标重影
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.queueDepth = 6
        config.capturesAudio = captureSystemAudio
        config.sampleRate = 48_000
        config.channelCount = 2
        if #available(macOS 15.0, *) {
            config.captureMicrophone = captureMicrophone
        }

        let scStream = SCStream(filter: filter, configuration: config, delegate: self)
        try scStream.addStreamOutput(self, type: .screen, sampleHandlerQueue: sampleQueue)
        if captureSystemAudio {
            try scStream.addStreamOutput(self, type: .audio, sampleHandlerQueue: sampleQueue)
        }
        if #available(macOS 15.0, *), captureMicrophone {
            try? scStream.addStreamOutput(self, type: .microphone, sampleHandlerQueue: sampleQueue)
        }

        stateLock.withLock {
            self.rawVideoURL = rawURL
            self.writer = assetWriter
            self.videoInput = vInput
            self.audioInput = aInput
            self.micInput = mInput
            self.stream = scStream
            self.sessionStarted = false
            self.receivedVideoFrames = 0
            self.receivedAudioSamples = 0
            self.receivedMicSamples = 0
            self.cursorSamples = []
            self.clicks = []
            self.isPaused = false
            self.isRecording = true
            self.captureStartTime = CFAbsoluteTimeGetCurrent()
            self.pauseStartTime = nil
            self.totalPausedSeconds = 0
        }

        do {
            try await scStream.startCapture()
        } catch {
            stateLock.withLock { self.isRecording = false }
            throw ScreenRecorderError.streamStartFailed(error.localizedDescription)
        }
    }

    func setPaused(_ paused: Bool) {
        stateLock.withLock {
            guard isRecording, isPaused != paused else { return }
            let now = CFAbsoluteTimeGetCurrent()
            if paused {
                isPaused = true
                pauseStartTime = now
            } else {
                if let pStart = pauseStartTime {
                    totalPausedSeconds += max(0, now - pStart)
                }
                pauseStartTime = nil
                isPaused = false
            }
        }
    }

    func recordCursorSample(appKitLocation: CGPoint) {
        let now = CFAbsoluteTimeGetCurrent()
        let norm = normalize(appKitLocation: appKitLocation)
        stateLock.withLock {
            guard isRecording, !isPaused, captureStartTime > 0 else { return }
            let t = max(0, now - captureStartTime - totalPausedSeconds)
            cursorSamples.append(RecordedCursorSample(time: t, normalizedPoint: norm))
        }
    }

    func recordMouseClick(appKitLocation: CGPoint) {
        guard appKitScreenRect.contains(appKitLocation) else { return }
        let now = CFAbsoluteTimeGetCurrent()
        let norm = normalize(appKitLocation: appKitLocation)
        stateLock.withLock {
            guard isRecording, !isPaused, captureStartTime > 0 else { return }
            let t = max(0, now - captureStartTime - totalPausedSeconds)
            clicks.append(RecordedMouseClick(time: t, normalizedPoint: norm))
        }
    }

    private func normalize(appKitLocation: CGPoint) -> CGPoint {
        let nx = (appKitLocation.x - appKitScreenRect.minX) / max(1, appKitScreenRect.width)
        let ny = (appKitScreenRect.maxY - appKitLocation.y) / max(1, appKitScreenRect.height)
        return CGPoint(x: max(0, min(1, nx)), y: max(0, min(1, ny)))
    }

    func stopAndCompose(options: RecordingCompositionOptions) async throws -> RecordedVideoResult {
        let (activeStream, assetWriter, vInput, aInput, mInput, rawURL, frames, audioCount, micCount, startPTS, endPTS, cSamples, cClicks, pw, ph, elapsed) = stateLock.withLock {
            self.isRecording = false
            return (
                self.stream,
                self.writer,
                self.videoInput,
                self.audioInput,
                self.micInput,
                self.rawVideoURL,
                self.receivedVideoFrames,
                self.receivedAudioSamples,
                self.receivedMicSamples,
                self.firstVideoPTS,
                self.lastVideoPTS,
                self.cursorSamples,
                self.clicks,
                self.sourcePixelWidth,
                self.sourcePixelHeight,
                max(0.2, (self.pauseStartTime ?? CFAbsoluteTimeGetCurrent()) - self.captureStartTime - self.totalPausedSeconds)
            )
        }

        if let s = activeStream {
            try? await s.stopCapture()
        }

        guard let rawURL, let assetWriter, let vInput, let aInput else {
            throw ScreenRecorderError.noFramesCaptured
        }
        guard frames > 0 else {
            assetWriter.cancelWriting()
            try? FileManager.default.removeItem(at: rawURL)
            throw ScreenRecorderError.noFramesCaptured
        }

        vInput.markAsFinished()
        let rawDuration = max(0.3, CMTimeGetSeconds(CMTimeSubtract(endPTS, startPTS)), elapsed)
        let compositor = ScreenRecordingCompositor()
        if audioCount == 0 {
            try await compositor.appendSilentAudio(to: aInput, totalDuration: rawDuration, startTime: startPTS)
        }
        aInput.markAsFinished()
        if let mInput {
            if micCount == 0 {
                try await compositor.appendSilentAudio(to: mInput, totalDuration: rawDuration, startTime: startPTS)
            }
            mInput.markAsFinished()
        }

        await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
            assetWriter.finishWriting {
                cont.resume()
            }
        }
        if assetWriter.status == .failed {
            throw ScreenRecorderError.writerFailed(assetWriter.error?.localizedDescription ?? L10n.tr("Write failed"))
        }

        let meta = RecordingSessionMetadata(
            rawVideoFilename: rawURL.lastPathComponent,
            durationSeconds: rawDuration,
            sourceWidth: pw,
            sourceHeight: ph,
            cursorSamples: cSamples,
            clicks: cClicks
        )

        var resolvedOptions = options
        resolvedOptions.outputWidth = RecordingCompositionOptions.makeEven(max(64, options.outputWidth))
        resolvedOptions.outputHeight = RecordingCompositionOptions.makeEven(max(64, options.outputHeight))

        let outURL = rawURL.deletingLastPathComponent()
            .appendingPathComponent(rawURL.lastPathComponent.replacingOccurrences(of: "LucidShot_Raw_", with: "LucidShot_Rec_"))

        try await compositor.recomposeVideo(
            rawVideoURL: rawURL,
            metadata: meta,
            options: resolvedOptions,
            outputURL: outURL
        )

        // 保存元数据 JSON 以便日后重新加载
        let metaURL = outURL.deletingPathExtension().appendingPathExtension("json")
        if let metaData = try? JSONEncoder().encode(meta) {
            try? metaData.write(to: metaURL, options: .atomic)
        }

        let attrs = try? FileManager.default.attributesOfItem(atPath: outURL.path)
        let fileSize = (attrs?[.size] as? Int64) ?? 0

        let avAsset = AVURLAsset(url: outURL)
        let loadedDur = (try? await avAsset.load(.duration)).map { CMTimeGetSeconds($0) } ?? rawDuration

        return RecordedVideoResult(
            videoURL: outURL,
            rawVideoURL: rawURL,
            metadata: meta,
            options: resolvedOptions,
            pixelWidth: resolvedOptions.outputWidth,
            pixelHeight: resolvedOptions.outputHeight,
            durationSeconds: max(0.2, loadedDur),
            fileSizeBytes: fileSize
        )
    }

    func cancelAndCleanup() async {
        let (activeStream, assetWriter, rawURL) = stateLock.withLock {
            self.isRecording = false
            return (self.stream, self.writer, self.rawVideoURL)
        }
        if let s = activeStream {
            try? await s.stopCapture()
        }
        assetWriter?.cancelWriting()
        if let rawURL {
            try? FileManager.default.removeItem(at: rawURL)
        }
    }

    // MARK: - SCStreamOutput

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard sampleBuffer.isValid, sampleBuffer.dataReadiness == .ready else { return }

        stateLock.lock()
        let active = isRecording && !isPaused
        let vInput = videoInput
        let aInput = audioInput
        let mInput = micInput
        stateLock.unlock()

        guard active else { return }

        switch type {
        case .screen:
            guard let vInput else { return }
            let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
            guard pts.isValid else { return }
            stateLock.lock()
            let shouldStart = !sessionStarted
            if shouldStart {
                sessionStarted = true
                firstVideoPTS = pts
                lastVideoPTS = pts
                writer?.startSession(atSourceTime: pts)
            } else if CMTimeCompare(pts, lastVideoPTS) > 0 {
                lastVideoPTS = pts
            }
            let canAppend = vInput.isReadyForMoreMediaData
            if canAppend {
                receivedVideoFrames += 1
            }
            stateLock.unlock()
            if canAppend {
                vInput.append(sampleBuffer)
            }

        case .audio:
            appendAudioSample(sampleBuffer, to: aInput, isMic: false)

        case .microphone:
            appendAudioSample(sampleBuffer, to: mInput ?? aInput, isMic: mInput != nil)

        @unknown default:
            break
        }
    }

    private func appendAudioSample(_ sampleBuffer: CMSampleBuffer, to targetInput: AVAssetWriterInput?, isMic: Bool) {
        guard let targetInput else { return }
        let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        guard pts.isValid else { return }

        stateLock.lock()
        let started = sessionStarted
        let startPTS = firstVideoPTS
        stateLock.unlock()

        guard started, CMTimeCompare(pts, startPTS) >= 0 else { return }
        if targetInput.isReadyForMoreMediaData {
            if targetInput.append(sampleBuffer) {
                stateLock.withLock {
                    if isMic {
                        receivedMicSamples += 1
                    } else {
                        receivedAudioSamples += 1
                    }
                }
            }
        }
    }

    func stream(_ stream: SCStream, didStopWithError error: any Error) {
        stateLock.withLock {
            isRecording = false
        }
    }

    private static func pruneOldRecordings(in dir: URL, keepLatest: Int) {
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return }
        let mp4s = urls.filter { $0.pathExtension.lowercased() == "mp4" && $0.lastPathComponent.hasPrefix("LucidShot_Rec_") }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
        if mp4s.count > keepLatest {
            for old in mp4s.dropFirst(keepLatest) {
                let stem = old.deletingPathExtension().lastPathComponent
                try? FileManager.default.removeItem(at: old)
                try? FileManager.default.removeItem(at: old.deletingPathExtension().appendingPathExtension("json"))
                try? FileManager.default.removeItem(at: old.deletingPathExtension().appendingPathExtension("srt"))
                let rawName = stem.replacingOccurrences(of: "LucidShot_Rec_", with: "LucidShot_Raw_") + ".mp4"
                try? FileManager.default.removeItem(at: dir.appendingPathComponent(rawName))
            }
        }
    }
}
