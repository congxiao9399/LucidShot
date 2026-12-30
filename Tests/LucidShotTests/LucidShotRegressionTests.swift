import Foundation
import CoreGraphics
import Network
import Testing
@testable import LucidShotCore

@Suite("LucidShotCore 截图回归测试")
struct ScreenshotRegressionTests {
    private func makeTestCGImage(width: Int = 320, height: Int = 200) throws -> CGImage {
        let cs = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let ctx = try #require(CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        ctx.setFillColor(CGColor(srgbRed: 0.15, green: 0.45, blue: 0.92, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return try #require(ctx.makeImage())
    }

    @Test("BeautifyCore 六档背景预设与五种比例纯 CGImage 渲染")
    func beautifyPresetsAndRatios() throws {
        let src = try makeTestCGImage(width: 400, height: 260)

        for preset in BeautifyBackgroundPreset.allCases {
            let opts = BeautifyOptions(
                background: preset,
                padding: 40,
                cornerRadius: 12,
                shadowStrength: 0.65,
                aspect: .auto,
                showMacWindowBar: true
            )
            let out = try #require(BeautifyCore.render(cgImage: src, logicalWidth: 200, options: opts))
            #expect(out.width > src.width)
            #expect(out.height > src.height)
            #expect(!preset.gradientCGColors.isEmpty)
        }

        for aspect in BeautifyAspectPreset.allCases {
            let opts = BeautifyOptions(
                background: .glacierFrost,
                padding: 32,
                cornerRadius: 14,
                shadowStrength: 0.5,
                aspect: aspect,
                showMacWindowBar: false
            )
            let out = try #require(BeautifyCore.render(cgImage: src, logicalWidth: 400, options: opts))
            if let expectedRatio = aspect.targetRatio {
                let actualRatio = Double(out.width) / Double(out.height)
                #expect(abs(actualRatio - Double(expectedRatio)) < 0.03)
            }
        }
    }

    @Test("HistoryQueryCore 多词检索与 JSON 编解码兼容")
    func historyQueryAndJSONCompat() throws {
        let now = Date(timeIntervalSince1970: 1_765_000_000)
        let e1 = PersistedHistoryEntry(
            id: UUID(),
            timestamp: now,
            sourceLabel: "OCR 提字",
            imageFilename: "a.png",
            thumbFilename: "a_thumb.jpg",
            pixelWidth: 800,
            pixelHeight: 600,
            ocrText: "DeepSeek V4 API 接口调试错误 401",
            ocrIndexed: true,
            savedURLPath: nil
        )
        let e2 = PersistedHistoryEntry(
            id: UUID(),
            timestamp: now,
            sourceLabel: "Google Drive",
            imageFilename: "b.png",
            thumbFilename: "b_thumb.jpg",
            pixelWidth: 1200,
            pixelHeight: 900,
            ocrText: "季度营收统计折线图 Q4",
            ocrIndexed: true,
            savedURLPath: "/tmp/b.png"
        )

        let data = try HistoryQueryCore.encodeIndex([e1, e2])
        let decoded = try HistoryQueryCore.decodeIndex(from: data)
        #expect(decoded == [e1, e2])

        #expect(HistoryQueryCore.filter(decoded, query: "").count == 2)
        let match1 = HistoryQueryCore.filter(decoded, query: "deepseek 401")
        #expect(match1.map(\.id) == [e1.id])
        let match2 = HistoryQueryCore.filter(decoded, query: "google q4")
        #expect(match2.map(\.id) == [e2.id])
    }

    @Test("AppSettingsStore 设置持久化与 HotKeyFormatter 格式化")
    func settingsPersistenceAndHotKeyFormatter() throws {
        let suite = "io.github.congxiao9399.LucidShot.tests.\(UUID().uuidString)"
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer {
            UserDefaults().removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: tmpDir)
        }

        let credURL = tmpDir.appendingPathComponent("credentials.json")
        let store = AppSettingsStore(suiteName: suite, credentialsURL: credURL)

        #expect(store.aiBaseURL == "https://api.deepseek.com")
        #expect(store.aiModel == "deepseek-flash")
        #expect(store.captureHotKeyCode == 0)
        #expect(store.captureHotKeyModifiers == 2048)
        #expect(store.recFPS == 30)
        #expect(store.recTTSPreset == "video_narrator")

        store.aiAPIKey = "sk-test-secret"
        store.translationTarget = .en
        store.recZoomScale = 2.0

        let reloaded = AppSettingsStore(suiteName: suite, credentialsURL: credURL)
        #expect(reloaded.aiAPIKey == "sk-test-secret")
        #expect(reloaded.translationTarget == .en)
        #expect(reloaded.recZoomScale == 2.0)

        #expect(HotKeyFormatter.displayString(keyCode: 0, carbonModifiers: 2048) == "⌥ A")
        #expect(HotKeyFormatter.displayString(
            keyCode: CaptureShortcutCatalog.defaultScreenRecordKeyCode,
            carbonModifiers: CaptureShortcutCatalog.defaultScreenRecordModifiers
        ) == "⌥⇧ R")
    }

    @Test("CaptureShortcutCatalog 全量 25 键无冲突与 X/Q/Y 键位校验")
    func shortcutCatalogNoConflicts() {
        let conflicts = CaptureShortcutCatalog.detectConflicts()
        #expect(conflicts.isEmpty)

        #expect(CaptureShortcutCatalog.action(forKey: "x", hasSelection: false) == .toggleSelectionShape)
        #expect(CaptureShortcutCatalog.action(forKey: "x", hasSelection: true) == .toggleSelectionShape)
        #expect(CaptureShortcutCatalog.action(forKey: "q", hasSelection: false) == .reuseLastSelection)
        #expect(CaptureShortcutCatalog.action(forKey: "c", hasSelection: false) == .pickColor)
        #expect(CaptureShortcutCatalog.action(forKey: "c", hasSelection: true) == .toolEllipse)
        #expect(CaptureShortcutCatalog.key(for: .recordVideo) == "y")
        #expect(CaptureShortcutCatalog.action(forKey: "y", hasSelection: true) == .recordVideo)

        let expectedAfterSelectionKeys: [CaptureShortcutAction: String] = [
            .pin: "p", .beautify: "u", .scrollCapture: "w", .recordGif: "i", .recordVideo: "y",
            .ocr: "o", .extractTable: "e", .translate: "l", .aiVision: "a", .googleDrive: "g", .saveLocal: "s",
            .toolSelect: "d", .toolRectangle: "r", .toolEllipse: "c", .toolArrow: "v", .toolBrush: "b",
            .toolHighlighter: "h", .toolStepNumber: "n", .toolText: "t", .toolSticker: "k", .toolMosaic: "m", .toolBlur: "f"
        ]
        for (action, expectedKey) in expectedAfterSelectionKeys {
            #expect(CaptureShortcutCatalog.key(for: action) == expectedKey)
        }
    }
}

@Suite("自动缩放录屏与可选 TTS 配音联动测试")
struct RecordingAndTTSNarrationTests {
    @Test("ZoomTrajectoryEngine 点击聚簇、边界零黑边夹紧与 Catmull-Rom 光标平滑")
    func zoomTrajectoryAndClamping() {
        let engine = ZoomTrajectoryEngine()
        let clicks = [
            RecordedMouseClick(time: 0.5, normalizedPoint: CGPoint(x: 0.02, y: 0.97)),
            RecordedMouseClick(time: 0.9, normalizedPoint: CGPoint(x: 0.05, y: 0.95)),
            RecordedMouseClick(time: 5.0, normalizedPoint: CGPoint(x: 0.92, y: 0.12))
        ]

        let segments = engine.buildSegments(clicks: clicks, targetScale: 2.0, totalDuration: 7.0)
        // 前两次近距离短间隔点击应聚簇为 1 段，第 5 秒点击为第 2 段
        #expect(segments.count == 2)

        let samples = [
            RecordedCursorSample(time: 0.0, normalizedPoint: CGPoint(x: 0.1, y: 0.1)),
            RecordedCursorSample(time: 0.5, normalizedPoint: CGPoint(x: 0.25, y: 0.5)),
            RecordedCursorSample(time: 1.0, normalizedPoint: CGPoint(x: 0.45, y: 0.85)),
            RecordedCursorSample(time: 2.0, normalizedPoint: CGPoint(x: 0.8, y: 0.2))
        ]

        for t in stride(from: 0.0, through: 7.0, by: 0.15) {
            let state = engine.evaluate(
                at: t,
                segments: segments,
                cursorSamples: samples,
                clicks: clicks,
                autoZoomEnabled: true
            )
            let vp = state.normalizedViewport
            #expect(vp.minX >= 0.0 && vp.minY >= 0.0)
            #expect(vp.maxX <= 1.0001 && vp.maxY <= 1.0001)
            if let cursor = state.cursorPoint {
                #expect(cursor.x >= 0 && cursor.x <= 1 && cursor.y >= 0 && cursor.y <= 1)
            }
        }

        let rippleState = engine.evaluate(at: 0.65, segments: segments, cursorSamples: samples, clicks: clicks, autoZoomEnabled: true)
        #expect(rippleState.activeClickRipple != nil)
    }

    @Test("ScreenRecordingCompositor 导出合法 H.264 + AAC 48kHz MP4（含静音兜底）并由 ffprobe 验证")
    func compositorExportAndFFprobeValidation() async throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("lucidshot_rec_test_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let (frames, meta) = ScreenRecordingCompositor.makeDemoFrames(width: 1280, height: 720, duration: 2.0, fps: 15)
        let options = RecordingCompositionOptions(
            fps: 15,
            autoZoomEnabled: true,
            zoomScale: 1.6,
            backdropPreset: .cobaltAurora,
            padding: 32,
            cornerRadius: 12,
            shadowStrength: 0.6,
            showCursor: true,
            showClickRipples: true,
            outputWidth: 1281, // 刻意传奇数，校验偶数对齐
            outputHeight: 721
        )
        #expect(options.outputWidth == 1282)
        #expect(options.outputHeight == 722)

        let mp4URL = tmpDir.appendingPathComponent("out.mp4")
        let compositor = ScreenRecordingCompositor()
        try await compositor.exportMP4(frames: frames, metadata: meta, options: options, outputURL: mp4URL)
        #expect(FileManager.default.fileExists(atPath: mp4URL.path))

        guard let ffprobe = TTSNarrationClient.resolveBinary(named: "ffprobe") else {
            return
        }

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: ffprobe)
        proc.arguments = ["-v", "error", "-show_streams", "-of", "json", mp4URL.path]
        let outPipe = Pipe()
        proc.standardOutput = outPipe
        try proc.run()
        let jsonData = outPipe.fileHandleForReading.readDataToEndOfFile()
        proc.waitUntilExit()
        #expect(proc.terminationStatus == 0)

        struct ProbeStream: Decodable {
            let codec_type: String?
            let codec_name: String?
            let width: Int?
            let height: Int?
            let sample_rate: String?
        }
        struct ProbeResult: Decodable {
            let streams: [ProbeStream]
        }

        let probe = try JSONDecoder().decode(ProbeResult.self, from: jsonData)
        let videoStream = try #require(probe.streams.first(where: { $0.codec_type == "video" }))
        let audioStream = try #require(probe.streams.first(where: { $0.codec_type == "audio" }))

        #expect(videoStream.codec_name == "h264")
        #expect(videoStream.width == 1282)
        #expect(videoStream.height == 722)
        #expect(audioStream.codec_name == "aac")
        #expect(audioStream.sample_rate == "48000")
    }

    @Test("TTSNarrationClient 远程分片拉取 + ffmpeg 拼接 + SRT 生成与离线提示校验")
    func ttsClientMockAndMuxValidation() async throws {
        guard let ffmpeg = TTSNarrationClient.resolveBinary(named: "ffmpeg"),
              let ffprobe = TTSNarrationClient.resolveBinary(named: "ffprobe") else {
            return
        }

        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("lucidshot_tts_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        // 先用本机 ffmpeg 生成一段 0.25s 真实 MP3 测试音频片段供 Mock Server 分发
        let sampleMP3 = tmpDir.appendingPathComponent("sample.mp3")
        let genProc = Process()
        genProc.executableURL = URL(fileURLWithPath: ffmpeg)
        genProc.arguments = ["-y", "-f", "lavfi", "-i", "sine=frequency=440:duration=0.25", "-c:a", "libmp3lame", sampleMP3.path]
        genProc.standardOutput = Pipe()
        genProc.standardError = Pipe()
        try genProc.run()
        genProc.waitUntilExit()
        try #require(genProc.terminationStatus == 0)
        let mp3Data = try Data(contentsOf: sampleMP3)

        let mockServer = try MockTTSHTTPServer(mp3Data: mp3Data)
        defer { mockServer.stop() }
        let port = try await mockServer.start()
        let baseURL = "http://127.0.0.1:\(port)"

        let client = TTSNarrationClient(timeoutSeconds: 5, ffmpegPath: ffmpeg, ffprobePath: ffprobe)
        let health = try await client.health(baseURL: baseURL)
        #expect(health.status == "ok")
        #expect(TTSNarrationClient.isLocalEndpoint("http://192.0.2.10:18785") == false)
        #expect(TTSNarrationClient.isLocalEndpoint("http://127.0.0.1:18785") == true)

        let lines = [
            NarrationLineInput(text: "第一句演示旁白", pauseAfterMs: 250),
            NarrationLineInput(text: "第二句演示旁白", pauseAfterMs: 200)
        ]
        let outWorkDir = tmpDir.appendingPathComponent("assembled", isDirectory: true)
        let assembled = try await client.synthesizeBatchAndAssemble(
            lines: lines,
            preset: "video_narrator",
            baseURL: baseURL,
            workDir: outWorkDir
        )
        #expect(assembled.usedRemoteAssembly == true)
        #expect(assembled.totalItems == 2)
        #expect(FileManager.default.fileExists(atPath: assembled.audioURL.path))
        #expect(FileManager.default.fileExists(atPath: assembled.srtURL.path))

        let srt = try String(contentsOf: assembled.srtURL, encoding: .utf8)
        #expect(srt.contains("第一句演示旁白"))
        #expect(srt.contains("00:00:00,000 --> 00:00:00,250"))

        // 验证将配音 + SRT 混流合入 MP4 并通过 ffprobe 校验视频+音频+字幕轨
        let (frames, meta) = ScreenRecordingCompositor.makeDemoFrames(width: 640, height: 360, duration: 1.0, fps: 12)
        let rawVideo = tmpDir.appendingPathComponent("base.mp4")
        let compositor = ScreenRecordingCompositor()
        try await compositor.exportMP4(
            frames: frames,
            metadata: meta,
            options: RecordingCompositionOptions(fps: 12, outputWidth: 640, outputHeight: 360),
            outputURL: rawVideo
        )
        let muxedMP4 = tmpDir.appendingPathComponent("muxed_with_tts.mp4")
        try await client.muxNarrationIntoVideo(
            videoURL: rawVideo,
            narrationAudioURL: assembled.audioURL,
            srtURL: assembled.srtURL,
            outputURL: muxedMP4,
            duckOriginalAudio: true
        )
        #expect(FileManager.default.fileExists(atPath: muxedMP4.path))
        let probeProc = Process()
        probeProc.executableURL = URL(fileURLWithPath: ffprobe)
        probeProc.arguments = ["-v", "error", "-show_streams", "-of", "json", muxedMP4.path]
        let probeOut = Pipe()
        probeProc.standardOutput = probeOut
        try probeProc.run()
        let probeData = probeOut.fileHandleForReading.readDataToEndOfFile()
        probeProc.waitUntilExit()
        #expect(probeProc.terminationStatus == 0)
        let probeStr = String(data: probeData, encoding: .utf8) ?? ""
        #expect(probeStr.contains("\"codec_type\": \"video\""))
        #expect(probeStr.contains("\"codec_type\": \"audio\""))
        #expect(probeStr.contains("\"codec_type\": \"subtitle\""))

        // 离线端口中文错误提示校验
        do {
            _ = try await client.health(baseURL: "http://127.0.0.1:59997", timeout: 1.0)
            Issue.record("预期离线端口应抛出 TTSNarrationError.offline")
        } catch let err as TTSNarrationError {
            if case .offline = err {
                #expect(err.localizedDescription.contains("TTS"))
            } else {
                Issue.record("非预期错误类型: \(err)")
            }
        }
    }
}

private final class MockTTSHTTPServer: @unchecked Sendable {
    private let listener: NWListener
    private let mp3Data: Data
    private let queue = DispatchQueue(label: "io.github.congxiao9399.LucidShot.mockTTS")
    private let resumeLock = NSLock()
    private var resumed = false

    init(mp3Data: Data) throws {
        self.mp3Data = mp3Data
        self.listener = try NWListener(using: .tcp, on: .any)
    }

    func start() async throws -> UInt16 {
        try await withCheckedThrowingContinuation { cont in
            listener.stateUpdateHandler = { [weak self] state in
                guard let self else { return }
                let shouldProceed: Bool = self.resumeLock.withLock {
                    guard !self.resumed else { return false }
                    if case .ready = state { self.resumed = true; return true }
                    if case .failed = state { self.resumed = true; return true }
                    return false
                }
                guard shouldProceed else { return }
                switch state {
                case .ready:
                    cont.resume(returning: self.listener.port?.rawValue ?? 0)
                case .failed(let err):
                    cont.resume(throwing: err)
                default:
                    break
                }
            }
            listener.newConnectionHandler = { [weak self] conn in
                self?.handle(conn)
            }
            listener.start(queue: queue)
        }
    }

    func stop() {
        listener.cancel()
    }

    private func handle(_ conn: NWConnection) {
        conn.start(queue: queue)
        conn.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, _, _ in
            guard let self, let data, let raw = String(data: data, encoding: .utf8) else {
                conn.cancel()
                return
            }
            let firstLine = raw.components(separatedBy: "\r\n").first ?? ""
            let parts = firstLine.split(separator: " ")
            let path = parts.count >= 2 ? String(parts[1]) : "/"

            if path == "/health" {
                let json = #"{"status":"ok","default_preset":"video_narrator","provider_configured":true,"ffmpeg_ok":true}"#
                self.sendResponse(conn, status: "200 OK", contentType: "application/json", body: Data(json.utf8))
            } else if path == "/v1/tts/batch" {
                // 故意将 merged_audio_path 置 null，强制客户端走远程拉取 /v1/audio/... + ffmpeg 拼接 + 本地 SRT
                let json = """
                {
                  "total_items": 2,
                  "cache_hits": 1,
                  "generated_count": 1,
                  "total_duration_ms": 950,
                  "merged_audio_path": null,
                  "srt_path": null,
                  "items": [
                    {
                      "id": "s01",
                      "text": "第一句演示旁白",
                      "start_ms": 0,
                      "end_ms": 250,
                      "duration_ms": 250,
                      "pause_after_ms": 250,
                      "cache_hit": true,
                      "cache_key": "k1",
                      "audio_path": "/remote/k1.mp3",
                      "audio_url": "/v1/audio/k1.mp3"
                    },
                    {
                      "id": "s02",
                      "text": "第二句演示旁白",
                      "start_ms": 500,
                      "end_ms": 750,
                      "duration_ms": 250,
                      "pause_after_ms": 200,
                      "cache_hit": false,
                      "cache_key": "k2",
                      "audio_path": "/remote/k2.mp3",
                      "audio_url": "/v1/audio/k2.mp3"
                    }
                  ]
                }
                """
                self.sendResponse(conn, status: "200 OK", contentType: "application/json", body: Data(json.utf8))
            } else if path.hasPrefix("/v1/audio/") {
                self.sendResponse(conn, status: "200 OK", contentType: "audio/mpeg", body: self.mp3Data)
            } else {
                self.sendResponse(conn, status: "404 Not Found", contentType: "application/json", body: Data(#"{"detail":"not found"}"#.utf8))
            }
        }
    }

    private func sendResponse(_ conn: NWConnection, status: String, contentType: String, body: Data) {
        let header = "HTTP/1.1 \(status)\r\nContent-Type: \(contentType)\r\nContent-Length: \(body.count)\r\nConnection: close\r\n\r\n"
        var payload = Data(header.utf8)
        payload.append(body)
        conn.send(content: payload, completion: .contentProcessed { _ in
            conn.cancel()
        })
    }
}
