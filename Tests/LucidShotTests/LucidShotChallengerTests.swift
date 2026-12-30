import Foundation
import CoreGraphics
import Network
import Testing
@testable import LucidShotCore

@Suite("ZoomTrajectoryEngine & Compositor 边界压测")
struct ZoomAndCompositorChallengerTests {
    @Test("ZoomTrajectoryEngine 极速连点 (<100ms)、四角/越界点击、空点击与零时长边界")
    func rapidBurstCornerAndZeroDurationBoundaries() {
        let engine = ZoomTrajectoryEngine()

        // 1. 空点击与零时长/负时长
        #expect(engine.buildSegments(clicks: [], targetScale: 2.0, totalDuration: 5.0).isEmpty)
        #expect(engine.buildSegments(
            clicks: [RecordedMouseClick(time: 0.5, normalizedPoint: CGPoint(x: 0.5, y: 0.5))],
            targetScale: 2.0,
            totalDuration: 0.0
        ).isEmpty)
        #expect(engine.buildSegments(
            clicks: [RecordedMouseClick(time: 0.5, normalizedPoint: CGPoint(x: 0.5, y: 0.5))],
            targetScale: 2.0,
            totalDuration: -1.5
        ).isEmpty)

        let emptyState = engine.evaluate(
            at: 1.0,
            segments: [],
            cursorSamples: [],
            clicks: [],
            autoZoomEnabled: true
        )
        #expect(emptyState.scale == 1.0)
        #expect(emptyState.normalizedViewport == CGRect(x: 0, y: 0, width: 1, height: 1))
        #expect(emptyState.cursorPoint == nil)
        #expect(emptyState.activeClickRipple == nil)

        // 2. 极速连点 (<100ms 间隔) + 四个极限角落 + 越界坐标 (-0.2, 1.3) / (1.4, -0.3)
        let burstClicks: [RecordedMouseClick] = [
            RecordedMouseClick(time: 0.50, normalizedPoint: CGPoint(x: 0.0, y: 0.0)),
            RecordedMouseClick(time: 0.56, normalizedPoint: CGPoint(x: -0.2, y: 1.3)),
            RecordedMouseClick(time: 0.62, normalizedPoint: CGPoint(x: 1.0, y: 1.0)),
            RecordedMouseClick(time: 0.69, normalizedPoint: CGPoint(x: 1.4, y: -0.3)),
            RecordedMouseClick(time: 0.75, normalizedPoint: CGPoint(x: 1.0, y: 0.0)),
            RecordedMouseClick(time: 0.82, normalizedPoint: CGPoint(x: 0.0, y: 1.0)),
            RecordedMouseClick(time: 3.10, normalizedPoint: CGPoint(x: -0.15, y: -0.15)),
            RecordedMouseClick(time: 3.15, normalizedPoint: CGPoint(x: 0.02, y: 0.03)),
            RecordedMouseClick(time: 5.50, normalizedPoint: CGPoint(x: 1.25, y: 1.25))
        ]

        let segments = engine.buildSegments(clicks: burstClicks, targetScale: 3.5, totalDuration: 7.0)
        #expect(!segments.isEmpty)
        for seg in segments {
            #expect(seg.startTime >= 0)
            #expect(seg.endTime <= 7.0)
            #expect(seg.startTime <= seg.endTime)
            #expect(seg.holdStartTime <= seg.holdEndTime)
            #expect(seg.focusCenter.x >= 0 && seg.focusCenter.x <= 1)
            #expect(seg.focusCenter.y >= 0 && seg.focusCenter.y <= 1)
        }

        // 含越界坐标的光标样本，检验 Catmull-Rom 插值过冲后仍严格夹紧在 [0, 1]
        let extremeSamples: [RecordedCursorSample] = [
            RecordedCursorSample(time: 0.0, normalizedPoint: CGPoint(x: 0.0, y: 0.0)),
            RecordedCursorSample(time: 0.5, normalizedPoint: CGPoint(x: -0.3, y: 1.4)),
            RecordedCursorSample(time: 1.0, normalizedPoint: CGPoint(x: 1.3, y: -0.2)),
            RecordedCursorSample(time: 3.0, normalizedPoint: CGPoint(x: 1.0, y: 1.0)),
            RecordedCursorSample(time: 6.0, normalizedPoint: CGPoint(x: 0.99, y: 0.99))
        ]

        for t in stride(from: -0.2, through: 7.2, by: 0.05) {
            let st = engine.evaluate(
                at: t,
                segments: segments,
                cursorSamples: extremeSamples,
                clicks: burstClicks,
                autoZoomEnabled: true
            )
            let vp = st.normalizedViewport
            #expect(vp.minX >= -0.000001 && vp.minY >= -0.000001)
            #expect(vp.maxX <= 1.000001 && vp.maxY <= 1.000001)
            #expect(vp.width > 0 && vp.width <= 1.000001)
            #expect(vp.height > 0 && vp.height <= 1.000001)
            #expect(st.scale >= 1.0 && st.scale <= 3.5)

            if let c = st.cursorPoint {
                #expect(c.x >= 0.0 && c.x <= 1.0)
                #expect(c.y >= 0.0 && c.y <= 1.0)
            }
            if let r = st.activeClickRipple {
                #expect(r.point.x >= 0.0 && r.point.x <= 1.0)
                #expect(r.point.y >= 0.0 && r.point.y <= 1.0)
                #expect(r.progress >= 0.0 && r.progress <= 1.0)
            }
        }

        // 单独校验极限四角 + 越界直接调用 clampedNormalizedViewport
        let testCenters = [
            CGPoint(x: 0, y: 0),
            CGPoint(x: 1, y: 1),
            CGPoint(x: 0, y: 1),
            CGPoint(x: 1, y: 0),
            CGPoint(x: -0.2, y: 1.3),
            CGPoint(x: 1.5, y: -0.5)
        ]
        for pt in testCenters {
            for scale: CGFloat in [1.0, 1.75, 2.5, 3.5] {
                let vp = engine.clampedNormalizedViewport(center: pt, scale: scale)
                #expect(vp.minX >= 0.0 && vp.minY >= 0.0)
                #expect(vp.maxX <= 1.000001 && vp.maxY <= 1.000001)
            }
        }
    }

    @Test("ScreenRecordingCompositor recomposeVideo 二次重渲染与 ffprobe 零坏包/像素格式校验")
    func recomposeVideoAndPacketIntegrity() async throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("lucidshot_recompose_probe_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let (frames, meta) = ScreenRecordingCompositor.makeDemoFrames(width: 640, height: 360, duration: 1.2, fps: 12)
        let rawURL = tmpDir.appendingPathComponent("raw.mp4")
        let finalURL = tmpDir.appendingPathComponent("recomposed.mp4")

        let compositor = ScreenRecordingCompositor()
        try await compositor.exportMP4(
            frames: frames,
            metadata: meta,
            options: RecordingCompositionOptions(fps: 12, outputWidth: 640, outputHeight: 360),
            outputURL: rawURL
        )

        var recomposeOpts = RecordingCompositionOptions(
            fps: 24,
            autoZoomEnabled: true,
            zoomScale: 2.1,
            backdropPreset: .obsidianSlate,
            padding: 40,
            cornerRadius: 18,
            showCursor: true,
            showClickRipples: true,
            outputWidth: 853, // 故意给奇数，校验偶数对齐 -> 854
            outputHeight: 481 // -> 482
        )
        recomposeOpts.outputWidth = 853
        recomposeOpts.outputHeight = 481

        try await compositor.recomposeVideo(
            rawVideoURL: rawURL,
            metadata: meta,
            options: recomposeOpts,
            outputURL: finalURL
        )
        #expect(FileManager.default.fileExists(atPath: finalURL.path))

        guard let ffprobe = TTSNarrationClient.resolveBinary(named: "ffprobe"),
              let ffmpeg = TTSNarrationClient.resolveBinary(named: "ffmpeg") else {
            return
        }

        let probeProc = Process()
        probeProc.executableURL = URL(fileURLWithPath: ffprobe)
        probeProc.arguments = ["-v", "error", "-show_format", "-show_streams", "-of", "json", finalURL.path]
        let outPipe = Pipe()
        probeProc.standardOutput = outPipe
        try probeProc.run()
        let jsonData = outPipe.fileHandleForReading.readDataToEndOfFile()
        probeProc.waitUntilExit()
        #expect(probeProc.terminationStatus == 0)

        struct StreamInfo: Decodable {
            let codec_type: String?
            let codec_name: String?
            let width: Int?
            let height: Int?
            let pix_fmt: String?
            let sample_rate: String?
        }
        struct FormatInfo: Decodable {
            let duration: String?
        }
        struct ProbeDoc: Decodable {
            let streams: [StreamInfo]
            let format: FormatInfo
        }

        let doc = try JSONDecoder().decode(ProbeDoc.self, from: jsonData)
        let v = try #require(doc.streams.first(where: { $0.codec_type == "video" }))
        let a = try #require(doc.streams.first(where: { $0.codec_type == "audio" }))
        #expect(v.codec_name == "h264")
        #expect(v.width == 854)
        #expect(v.height == 482)
        #expect(v.pix_fmt == "yuv420p")
        #expect(a.codec_name == "aac")
        #expect(a.sample_rate == "48000")
        let dur = Double(doc.format.duration ?? "0") ?? 0
        #expect(dur >= 1.0 && dur <= 2.0)

        // 全流解码无坏包校验
        let decProc = Process()
        decProc.executableURL = URL(fileURLWithPath: ffmpeg)
        decProc.arguments = ["-v", "error", "-i", finalURL.path, "-f", "null", "-"]
        let errPipe = Pipe()
        decProc.standardError = errPipe
        try decProc.run()
        let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
        decProc.waitUntilExit()
        #expect(decProc.terminationStatus == 0)
        #expect(String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true)
    }
}

@Suite("TTSNarrationClient 远程协议与异常边界")
struct TTSNarrationChallengerTests {
    @Test("TTSBatchRequest 远程地址省略 output_dir + SRT 时间戳边界格式")
    func remoteOutputDirOmissionAndSRTFormatting() throws {
        // 1. 远端地址 isLocalEndpoint == false，且 outputDir 为 nil 时编码不含 output_dir 键
        #expect(TTSNarrationClient.isLocalEndpoint("http://192.0.2.10:18785") == false)
        #expect(TTSNarrationClient.isLocalEndpoint("http://198.51.100.10:18785") == false)
        #expect(TTSNarrationClient.isLocalEndpoint("http://127.0.0.1:18785") == true)
        #expect(TTSNarrationClient.isLocalEndpoint("http://localhost:18785") == true)

        let remoteReq = TTSBatchRequest(
            items: [TTSBatchLineRequest(id: "s01", text: "测试", pauseAfterMs: 300)],
            merge: false,
            exportSRT: false,
            outputDir: nil
        )
        let remoteJSON = try String(data: JSONEncoder().encode(remoteReq), encoding: .utf8) ?? ""
        #expect(!remoteJSON.contains("output_dir"))

        let localReq = TTSBatchRequest(
            items: [TTSBatchLineRequest(id: "s01", text: "测试", pauseAfterMs: 300)],
            merge: true,
            exportSRT: true,
            outputDir: "/tmp/local_dir"
        )
        let localJSON = try String(data: JSONEncoder().encode(localReq), encoding: .utf8) ?? ""
        #expect(localJSON.contains("\"output_dir\""))

        // 2. SRT HH:MM:SS,mmm 边界格式化
        #expect(SubtitleCue.formatSRTClock(-100) == "00:00:00,000")
        #expect(SubtitleCue.formatSRTClock(0) == "00:00:00,000")
        #expect(SubtitleCue.formatSRTClock(999) == "00:00:00,999")
        #expect(SubtitleCue.formatSRTClock(1_000) == "00:00:01,000")
        #expect(SubtitleCue.formatSRTClock(61_005) == "00:01:01,005")
        #expect(SubtitleCue.formatSRTClock(3_661_005) == "01:01:01,005")
        #expect(SubtitleCue.formatSRTClock(36_061_005) == "10:01:01,005")

        // 短于 200ms 的片段自动保底至 200ms
        let cues = TTSNarrationClient.buildSubtitleCues(from: [
            TTSBatchItemResult(
                id: "s01",
                text: "短句",
                start_ms: 100,
                end_ms: 150,
                duration_ms: 50,
                pause_after_ms: 0,
                cache_hit: false,
                cache_key: "k",
                audio_path: "",
                audio_url: ""
            )
        ])
        #expect(cues.count == 1)
        #expect(cues[0].endMs == 300)
        let srt = TTSNarrationClient.renderSRT(cues: cues)
        #expect(srt.contains("00:00:00,100 --> 00:00:00,300"))
    }

    @Test("TTSNarrationClient 畸形 JSON、HTTP 500、请求超时回退及空脚本校验")
    func malformedJSONServerErrorTimeoutAndEmptyScript() async throws {
        let server = try EdgeMockTTSServer()
        defer { server.stop() }
        let port = try await server.start()
        let baseURL = "http://127.0.0.1:\(port)"

        // 1. 畸形 JSON -> TTSNarrationError.decodeFailed
        server.mode = .malformedJSON
        let fastClient = TTSNarrationClient(timeoutSeconds: 0.4)
        do {
            _ = try await fastClient.presets(baseURL: baseURL)
            Issue.record("畸形 JSON 应抛出 decodeFailed")
        } catch let err as TTSNarrationError {
            if case .decodeFailed = err {
                // ok
            } else {
                Issue.record("预期 decodeFailed，实际 \(err)")
            }
        }

        do {
            _ = try await fastClient.synthesize(TTSSynthesizeRequest(text: "你好"), baseURL: baseURL)
            Issue.record("畸形 JSON 应抛出 decodeFailed")
        } catch let err as TTSNarrationError {
            if case .decodeFailed = err {
                // ok
            } else {
                Issue.record("预期 decodeFailed，实际 \(err)")
            }
        }

        // 2. HTTP 500 -> TTSNarrationError.serverError(500, ...)
        server.mode = .http500
        do {
            _ = try await fastClient.health(baseURL: baseURL)
            Issue.record("HTTP 500 应抛出 serverError")
        } catch let err as TTSNarrationError {
            if case .serverError(let code, _) = err {
                #expect(code == 500)
            } else {
                Issue.record("预期 serverError(500)，实际 \(err)")
            }
        }

        // 3. 超时无响应 -> TTSNarrationError.offline
        server.mode = .hang
        do {
            _ = try await fastClient.presets(baseURL: baseURL)
            Issue.record("超时请求应抛出 offline")
        } catch let err as TTSNarrationError {
            if case .offline = err {
                // ok
            } else {
                Issue.record("预期 offline，实际 \(err)")
            }
        }

        // 4. 空脚本校验 -> TTSNarrationError.emptyScript
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("lucidshot_tts_empty_\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }
        do {
            _ = try await fastClient.synthesizeBatchAndAssemble(
                lines: [NarrationLineInput(text: "   \n  ")],
                baseURL: baseURL,
                workDir: tmpDir
            )
            Issue.record("空文稿应抛出 emptyScript")
        } catch let err as TTSNarrationError {
            #expect(err == .emptyScript)
        }
    }
}

@Suite("设置键与热键隔离校验")
struct SettingsAndShortcutChallengerTests {
    @Test("AppSettingsStore 完整读取 19 项 UserDefaults 键与 0600 密钥文件")
    func preservesAllAppSettingsKeys() throws {
        let suite = "io.github.congxiao9399.LucidShot.settings.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("lucidshot_cred_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer {
            UserDefaults().removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: tmpDir)
        }

        let credURL = tmpDir.appendingPathComponent("credentials.json")
        let credData = try JSONSerialization.data(withJSONObject: ["ai_api_key": "sk-test-12345"], options: [.prettyPrinted])
        try credData.write(to: credURL, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: credURL.path)

        defaults.set(AIProviderKind.gemini.rawValue, forKey: "aiProvider")
        defaults.set("https://custom.endpoint.example/v1", forKey: "aiBaseURL")
        defaults.set("custom-model-v4", forKey: "aiModel")
        defaults.set(TranslationTargetLanguage.ja.rawValue, forKey: "translationTarget")
        defaults.set(TranslationEngineMode.aiVision.rawValue, forKey: "translationEngine")
        defaults.set("/tmp/DriveCustom", forKey: "googleDriveCustomFolder")
        defaults.set("CustomCaptures", forKey: "googleDriveSubfolderName")
        defaults.set(false, forKey: "googleDriveOrganizeByMonth")
        defaults.set(false, forKey: "googleDriveCopyToClipboardToo")
        defaults.set(false, forKey: "googleDriveSmartAINaming")
        defaults.set(12, forKey: "captureHotKeyCode") // Q
        defaults.set(4096, forKey: "captureHotKeyModifiers") // Control
        defaults.set("/tmp/LocalShots", forKey: "localSaveFolder")
        defaults.set(false, forKey: "enableAutoSnap")
        defaults.set(false, forKey: "showMagnifier")
        defaults.set(false, forKey: "playCaptureSound")
        defaults.set(AppAppearanceMode.dark.rawValue, forKey: "appearanceMode")
        defaults.set(987654, forKey: "lastDisplayID")
        defaults.set(120.5, forKey: "lastRectX")
        defaults.set(240.5, forKey: "lastRectY")
        defaults.set(640.0, forKey: "lastRectW")
        defaults.set(480.0, forKey: "lastRectH")

        let store = AppSettingsStore(suiteName: suite, credentialsURL: credURL)
        #expect(store.aiAPIKey == "sk-test-12345")
        #expect(store.aiProvider == .gemini)
        #expect(store.aiBaseURL == "https://custom.endpoint.example/v1")
        #expect(store.aiModel == "custom-model-v4")
        #expect(store.translationTarget == .ja)
        #expect(store.translationEngine == .aiVision)
        #expect(store.googleDriveCustomFolder == "/tmp/DriveCustom")
        #expect(store.googleDriveSubfolderName == "CustomCaptures")
        #expect(store.googleDriveOrganizeByMonth == false)
        #expect(store.googleDriveCopyToClipboardToo == false)
        #expect(store.googleDriveSmartAINaming == false)
        #expect(store.captureHotKeyCode == 12)
        #expect(store.captureHotKeyModifiers == 4096)
        #expect(store.localSaveFolder == "/tmp/LocalShots")
        #expect(store.enableAutoSnap == false)
        #expect(store.showMagnifier == false)
        #expect(store.playCaptureSound == false)
        #expect(store.appearanceMode == .dark)
        #expect(store.lastCaptureDisplayID == 987654)
        #expect(store.lastCaptureFlippedRect == CGRect(x: 120.5, y: 240.5, width: 640.0, height: 480.0))
    }

    @Test("CaptureShortcutCatalog 全量 26 浮层键位与全局热键零冲突")
    func overlayAndGlobalShortcutIsolation() {
        #expect(CaptureShortcutCatalog.allShortcuts.count == 26)
        #expect(CaptureShortcutCatalog.detectConflicts().isEmpty)
        #expect(Set(CaptureShortcutCatalog.allShortcuts.map(\.action)).count == 26)

        // 全局热键彼此无碰撞（⌥A / ⌥⇧X / ⌥⇧R）
        let defaultCapture = (code: UInt32(0), mods: UInt32(2048))
        let ghostExit = (code: UInt32(7), mods: UInt32(2048 | 512)) // kVK_ANSI_X, option | shift
        let screenRec = (
            code: CaptureShortcutCatalog.defaultScreenRecordKeyCode,
            mods: CaptureShortcutCatalog.defaultScreenRecordModifiers
        )
        #expect(defaultCapture != screenRec)
        #expect(ghostExit != screenRec)
        #expect(defaultCapture != ghostExit)
        #expect(HotKeyAction.allCases.count == 3)
    }
}

private final class EdgeMockTTSServer: @unchecked Sendable {
    enum Mode {
        case malformedJSON
        case http500
        case hang
    }

    var mode: Mode = .malformedJSON
    private let listener: NWListener
    private let queue = DispatchQueue(label: "io.github.congxiao9399.LucidShot.edgeMockTTS")
    private let lock = NSLock()
    private var resumed = false
    private var heldConnections: [NWConnection] = []

    init() throws {
        self.listener = try NWListener(using: .tcp, on: .any)
    }

    func start() async throws -> UInt16 {
        try await withCheckedThrowingContinuation { cont in
            listener.stateUpdateHandler = { [weak self] state in
                guard let self else { return }
                let proceed = self.lock.withLock {
                    guard !self.resumed else { return false }
                    switch state {
                    case .ready, .failed:
                        self.resumed = true
                        return true
                    default:
                        return false
                    }
                }
                guard proceed else { return }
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
        lock.withLock {
            for c in heldConnections { c.cancel() }
            heldConnections.removeAll()
        }
    }

    private func handle(_ conn: NWConnection) {
        conn.start(queue: queue)
        conn.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] _, _, _, _ in
            guard let self else { return }
            switch self.mode {
            case .malformedJSON:
                self.send(conn, status: "200 OK", body: Data("{not-valid-json".utf8))
            case .http500:
                self.send(conn, status: "500 Internal Server Error", body: Data("internal failure".utf8))
            case .hang:
                self.lock.withLock {
                    self.heldConnections.append(conn)
                }
            }
        }
    }

    private func send(_ conn: NWConnection, status: String, body: Data) {
        let header = "HTTP/1.1 \(status)\r\nContent-Type: application/json\r\nContent-Length: \(body.count)\r\nConnection: close\r\n\r\n"
        var payload = Data(header.utf8)
        payload.append(body)
        conn.send(content: payload, completion: .contentProcessed { _ in
            conn.cancel()
        })
    }
}
