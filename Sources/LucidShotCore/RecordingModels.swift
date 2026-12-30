import Foundation
import CoreGraphics

public struct RecordedCursorSample: Codable, Sendable, Equatable {
    public let time: TimeInterval
    /// 归一化坐标 [0, 1]，原点左上角（x 向右，y 向下）
    public let normalizedPoint: CGPoint

    public init(time: TimeInterval, normalizedPoint: CGPoint) {
        self.time = time
        self.normalizedPoint = normalizedPoint
    }
}

public struct RecordedMouseClick: Codable, Sendable, Equatable {
    public let time: TimeInterval
    /// 归一化坐标 [0, 1]，原点左上角（x 向右，y 向下）
    public let normalizedPoint: CGPoint

    public init(time: TimeInterval, normalizedPoint: CGPoint) {
        self.time = time
        self.normalizedPoint = normalizedPoint
    }
}

public struct RecordingCompositionOptions: Codable, Sendable, Equatable {
    public var fps: Int
    public var autoZoomEnabled: Bool
    public var zoomScale: CGFloat
    public var backdropPreset: BeautifyBackgroundPreset
    public var padding: CGFloat
    public var cornerRadius: CGFloat
    public var shadowStrength: CGFloat
    public var showCursor: Bool
    public var showClickRipples: Bool
    public var outputWidth: Int
    public var outputHeight: Int
    public var trimStartSeconds: TimeInterval
    public var trimEndSeconds: TimeInterval?
    public var playbackSpeed: Double
    public var extraZoomClicks: [RecordedMouseClick]

    public init(
        fps: Int = 30,
        autoZoomEnabled: Bool = true,
        zoomScale: CGFloat = 1.75,
        backdropPreset: BeautifyBackgroundPreset = .glacierFrost,
        padding: CGFloat = 48,
        cornerRadius: CGFloat = 16,
        shadowStrength: CGFloat = 0.65,
        showCursor: Bool = true,
        showClickRipples: Bool = true,
        outputWidth: Int = 1920,
        outputHeight: Int = 1080,
        trimStartSeconds: TimeInterval = 0,
        trimEndSeconds: TimeInterval? = nil,
        playbackSpeed: Double = 1.0,
        extraZoomClicks: [RecordedMouseClick] = []
    ) {
        self.fps = fps
        self.autoZoomEnabled = autoZoomEnabled
        self.zoomScale = zoomScale
        self.backdropPreset = backdropPreset
        self.padding = padding
        self.cornerRadius = cornerRadius
        self.shadowStrength = shadowStrength
        self.showCursor = showCursor
        self.showClickRipples = showClickRipples
        self.outputWidth = Self.makeEven(max(64, outputWidth))
        self.outputHeight = Self.makeEven(max(64, outputHeight))
        self.trimStartSeconds = max(0, trimStartSeconds)
        self.trimEndSeconds = trimEndSeconds
        self.playbackSpeed = max(0.5, min(3.0, playbackSpeed))
        self.extraZoomClicks = extraZoomClicks
    }

    public static func makeEven(_ value: Int) -> Int {
        value % 2 == 0 ? value : value + 1
    }
}

public struct RecordingSessionMetadata: Codable, Sendable, Equatable {
    public let rawVideoFilename: String
    public let durationSeconds: TimeInterval
    public let sourceWidth: Int
    public let sourceHeight: Int
    public let cursorSamples: [RecordedCursorSample]
    public let clicks: [RecordedMouseClick]

    public init(
        rawVideoFilename: String,
        durationSeconds: TimeInterval,
        sourceWidth: Int,
        sourceHeight: Int,
        cursorSamples: [RecordedCursorSample],
        clicks: [RecordedMouseClick]
    ) {
        self.rawVideoFilename = rawVideoFilename
        self.durationSeconds = durationSeconds
        self.sourceWidth = sourceWidth
        self.sourceHeight = sourceHeight
        self.cursorSamples = cursorSamples
        self.clicks = clicks
    }
}

public struct RecordedVideoResult: Sendable, Equatable {
    public let videoURL: URL
    public let rawVideoURL: URL?
    public let metadata: RecordingSessionMetadata
    public let options: RecordingCompositionOptions
    public let pixelWidth: Int
    public let pixelHeight: Int
    public let durationSeconds: TimeInterval
    public let fileSizeBytes: Int64
    public var srtURL: URL?
    public var narrationAudioURL: URL?

    public init(
        videoURL: URL,
        rawVideoURL: URL? = nil,
        metadata: RecordingSessionMetadata,
        options: RecordingCompositionOptions,
        pixelWidth: Int,
        pixelHeight: Int,
        durationSeconds: TimeInterval,
        fileSizeBytes: Int64,
        srtURL: URL? = nil,
        narrationAudioURL: URL? = nil
    ) {
        self.videoURL = videoURL
        self.rawVideoURL = rawVideoURL
        self.metadata = metadata
        self.options = options
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.durationSeconds = durationSeconds
        self.fileSizeBytes = fileSizeBytes
        self.srtURL = srtURL
        self.narrationAudioURL = narrationAudioURL
    }

    public var formattedSize: String {
        let mb = Double(fileSizeBytes) / (1024.0 * 1024.0)
        if mb >= 1.0 {
            return String(format: "%.2f MB", mb)
        }
        let kb = Double(fileSizeBytes) / 1024.0
        return String(format: "%.0f KB", kb)
    }

    public var formattedDuration: String {
        L10n.tr("{sec}s", ["sec": String(format: "%.1f", durationSeconds)])
    }
}

public struct NarrationLineInput: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public var text: String
    public var pauseAfterMs: Int

    public init(id: String = UUID().uuidString, text: String, pauseAfterMs: Int = 320) {
        self.id = id
        self.text = text
        self.pauseAfterMs = pauseAfterMs
    }
}

public struct SubtitleCue: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let index: Int
    public let startMs: Int
    public let endMs: Int
    public let text: String

    public init(id: String, index: Int, startMs: Int, endMs: Int, text: String) {
        self.id = id
        self.index = index
        self.startMs = startMs
        self.endMs = endMs
        self.text = text
    }

    public var formattedTimeRange: String {
        "\(Self.formatSRTClock(startMs)) → \(Self.formatSRTClock(endMs))"
    }

    public static func formatSRTClock(_ ms: Int) -> String {
        let clamped = max(0, ms)
        let hours = clamped / 3_600_000
        let minutes = (clamped % 3_600_000) / 60_000
        let seconds = (clamped % 60_000) / 1_000
        let millis = clamped % 1_000
        return String(format: "%02d:%02d:%02d,%03d", hours, minutes, seconds, millis)
    }
}
