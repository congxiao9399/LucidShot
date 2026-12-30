import Foundation
@preconcurrency import AVFoundation

public struct TTSServerHealth: Codable, Sendable, Equatable {
    public let status: String
    public let defaultPreset: String?
    public let providerConfigured: Bool?
    public let ffmpegOk: Bool?

    enum CodingKeys: String, CodingKey {
        case status
        case defaultPreset = "default_preset"
        case providerConfigured = "provider_configured"
        case ffmpegOk = "ffmpeg_ok"
    }
}

public struct TTSPresetInfo: Codable, Sendable, Equatable, Identifiable {
    public var id: String { name }
    public let name: String
    public let label: String
    public let model: String
    public let voiceID: String
    public let speed: Double
    public let postprocess: String

    public init(name: String, label: String, model: String, voiceID: String, speed: Double, postprocess: String) {
        self.name = name
        self.label = label
        self.model = model
        self.voiceID = voiceID
        self.speed = speed
        self.postprocess = postprocess
    }
}

public struct TTSSynthesizeRequest: Codable, Sendable {
    public let text: String
    public let preset: String?
    public let voice_id: String?
    public let speed: Double?
    public let cache_mode: String
    public let postprocess: String
    public let format: String
    public let return_audio: Bool

    public init(
        text: String,
        preset: String? = "video_narrator",
        voiceID: String? = nil,
        speed: Double? = nil,
        cacheMode: String = "static",
        postprocess: String = "broadcast",
        format: String = "mp3",
        returnAudio: Bool = false
    ) {
        self.text = text
        self.preset = preset
        self.voice_id = voiceID
        self.speed = speed
        self.cache_mode = cacheMode
        self.postprocess = postprocess
        self.format = format
        self.return_audio = returnAudio
    }
}

public struct TTSSynthesizeResult: Codable, Sendable, Equatable {
    public let cache_key: String
    public let cache_hit: Bool
    public let audio_path: String
    public let audio_url: String
    public let duration_ms: Int
    public let size_bytes: Int
    public let loudness_lufs: Double?
    public let format: String?
}

public struct TTSBatchLineRequest: Codable, Sendable {
    public let id: String?
    public let text: String
    public let pause_after_ms: Int

    public init(id: String?, text: String, pauseAfterMs: Int) {
        self.id = id
        self.text = text
        self.pause_after_ms = pauseAfterMs
    }
}

public struct TTSBatchRequest: Codable, Sendable {
    public let items: [TTSBatchLineRequest]
    public let preset: String?
    public let speed: Double?
    public let format: String
    public let cache_mode: String
    public let postprocess: String
    public let merge: Bool
    public let export_srt: Bool
    public let output_dir: String?

    public init(
        items: [TTSBatchLineRequest],
        preset: String? = "video_narrator",
        speed: Double? = nil,
        format: String = "mp3",
        cacheMode: String = "static",
        postprocess: String = "broadcast",
        merge: Bool = true,
        exportSRT: Bool = true,
        outputDir: String? = nil
    ) {
        self.items = items
        self.preset = preset
        self.speed = speed
        self.format = format
        self.cache_mode = cacheMode
        self.postprocess = postprocess
        self.merge = merge
        self.export_srt = exportSRT
        self.output_dir = outputDir
    }
}

public struct TTSBatchItemResult: Codable, Sendable, Equatable {
    public let id: String
    public let text: String
    public let start_ms: Int
    public let end_ms: Int
    public let duration_ms: Int
    public let pause_after_ms: Int
    public let cache_hit: Bool
    public let cache_key: String
    public let audio_path: String
    public let audio_url: String
}

public struct TTSBatchResult: Codable, Sendable, Equatable {
    public let total_items: Int
    public let cache_hits: Int
    public let generated_count: Int?
    public let total_duration_ms: Int
    public let merged_audio_path: String?
    public let srt_path: String?
    public let timeline_path: String?
    public let items: [TTSBatchItemResult]
}

public struct TTSAssembledNarration: Sendable, Equatable {
    public let audioURL: URL
    public let srtURL: URL
    public let cues: [SubtitleCue]
    public let totalDurationMs: Int
    public let cacheHits: Int
    public let totalItems: Int
    public let usedRemoteAssembly: Bool
}

public enum TTSNarrationError: LocalizedError, Equatable {
    case offline(String)
    case invalidURL(String)
    case serverError(Int, String)
    case decodeFailed(String)
    case ffmpegMissing
    case ffmpegFailed(String)
    case emptyScript

    public var errorDescription: String? {
        switch self {
        case .offline(let endpoint):
            return L10n.tr("Unable to connect to TTS server ({endpoint}). Make sure the server is running or check its URL in the preview sidebar.", ["endpoint": endpoint])
        case .invalidURL(let url):
            return L10n.tr("Invalid TTS server URL: {url}", ["url": url])
        case .serverError(let code, let detail):
            return L10n.tr("TTS server returned HTTP {code}: {detail}", ["code": "\(code)", "detail": detail])
        case .decodeFailed(let msg):
            return L10n.tr("Failed to decode TTS server response: {message}", ["message": msg])
        case .ffmpegMissing:
            return L10n.tr("ffmpeg executable not found. Install it via `brew install ffmpeg` to concatenate or mux audio.")
        case .ffmpegFailed(let msg):
            return L10n.tr("FFmpeg audio/video muxing failed: {message}", ["message": msg])
        case .emptyScript:
            return L10n.tr("Narration script is empty. Please enter at least one line.")
        }
    }
}

/// 可选自定义 HTTP TTS 解说配音与字幕合成客户端（兼容本机与局域网自建 TTS 服务，详见 docs/TTS_SERVER_API.md）
public final class TTSNarrationClient: @unchecked Sendable {
    public static let defaultProbeEndpoints = [
        "http://127.0.0.1:18785"
    ]

    public let session: URLSession
    public let ffmpegPath: String
    public let ffprobePath: String

    public init(
        timeoutSeconds: TimeInterval = 30,
        ffmpegPath: String? = nil,
        ffprobePath: String? = nil
    ) {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = timeoutSeconds
        cfg.timeoutIntervalForResource = max(60, timeoutSeconds * 3)
        cfg.connectionProxyDictionary = [:] // 免疫本地代理拦截
        cfg.urlCache = nil
        self.session = URLSession(configuration: cfg)
        self.ffmpegPath = ffmpegPath ?? Self.resolveBinary(named: "ffmpeg") ?? "ffmpeg"
        self.ffprobePath = ffprobePath ?? Self.resolveBinary(named: "ffprobe") ?? "ffprobe"
    }

    /// 跨机器自动探测可执行文件路径（优先检查 PATH，再回退 Homebrew / 标准目录）
    public static func resolveBinary(named name: String) -> String? {
        let fm = FileManager.default
        var candidates: [String] = []
        if let envPath = ProcessInfo.processInfo.environment["PATH"] {
            for dir in envPath.split(separator: ":") {
                candidates.append(String(dir) + "/\(name)")
            }
        }
        let standard = [
            "/opt/homebrew/bin/\(name)",
            "/usr/local/bin/\(name)",
            NSHomeDirectory() + "/.local/bin/\(name)",
            "/usr/bin/\(name)"
        ]
        for path in standard where !candidates.contains(path) {
            candidates.append(path)
        }
        for path in candidates where fm.isExecutableFile(atPath: path) {
            return path
        }
        return nil
    }

    public static func isLocalEndpoint(_ baseURL: String) -> Bool {
        guard let url = URL(string: baseURL), let host = url.host?.lowercased() else { return false }
        return host == "127.0.0.1" || host == "localhost" || host == "::1"
    }

    public func probeFirstHealthyEndpoint(preferred: String? = nil) async -> String? {
        var candidates: [String] = []
        if let p = preferred?.trimmingCharacters(in: .whitespacesAndNewlines), !p.isEmpty {
            candidates.append(p)
        }
        for ep in Self.defaultProbeEndpoints where !candidates.contains(ep) {
            candidates.append(ep)
        }
        for ep in candidates {
            if (try? await health(baseURL: ep, timeout: 1.5)) != nil {
                return ep
            }
        }
        return nil
    }

    public func health(baseURL: String, timeout: TimeInterval = 3.0) async throws -> TTSServerHealth {
        let url = try buildURL(baseURL: baseURL, path: "/health")
        var req = URLRequest(url: url)
        req.timeoutInterval = timeout
        let data = try await perform(req, endpointLabel: baseURL)
        do {
            return try JSONDecoder().decode(TTSServerHealth.self, from: data)
        } catch {
            throw TTSNarrationError.decodeFailed(error.localizedDescription)
        }
    }

    public func presets(baseURL: String) async throws -> (defaultPreset: String, presets: [TTSPresetInfo]) {
        let url = try buildURL(baseURL: baseURL, path: "/v1/presets")
        let req = URLRequest(url: url)
        let data = try await perform(req, endpointLabel: baseURL)

        struct RawPreset: Decodable {
            let label: String?
            let model: String?
            let voice_id: String?
            let speed: Double?
            let postprocess: String?
        }
        struct RawResponse: Decodable {
            let default_preset: String?
            let presets: [String: RawPreset]
        }

        do {
            let raw = try JSONDecoder().decode(RawResponse.self, from: data)
            let list = raw.presets.map { key, val in
                TTSPresetInfo(
                    name: key,
                    label: val.label ?? key,
                    model: val.model ?? "default",
                    voiceID: val.voice_id ?? "",
                    speed: val.speed ?? 1.0,
                    postprocess: val.postprocess ?? "broadcast"
                )
            }.sorted { a, b in
                if a.name == (raw.default_preset ?? "video_narrator") { return true }
                if b.name == (raw.default_preset ?? "video_narrator") { return false }
                return a.name < b.name
            }
            return (raw.default_preset ?? "video_narrator", list)
        } catch {
            throw TTSNarrationError.decodeFailed(error.localizedDescription)
        }
    }

    public func synthesize(_ requestPayload: TTSSynthesizeRequest, baseURL: String) async throws -> TTSSynthesizeResult {
        let url = try buildURL(baseURL: baseURL, path: "/v1/tts")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(requestPayload)

        let data = try await perform(req, endpointLabel: baseURL)
        do {
            return try JSONDecoder().decode(TTSSynthesizeResult.self, from: data)
        } catch {
            throw TTSNarrationError.decodeFailed(error.localizedDescription)
        }
    }

    /// 批量配音并在本机或远程模式下始终交付可访问的合成音频 + UTF-8 SRT 字幕
    public func synthesizeBatchAndAssemble(
        lines: [NarrationLineInput],
        preset: String = "video_narrator",
        speed: Double? = nil,
        postprocess: String = "broadcast",
        format: String = "mp3",
        baseURL: String,
        workDir: URL
    ) async throws -> TTSAssembledNarration {
        let cleanLines = lines.map {
            NarrationLineInput(
                id: $0.id,
                text: $0.text.trimmingCharacters(in: .whitespacesAndNewlines),
                pauseAfterMs: max(0, min(5000, $0.pauseAfterMs))
            )
        }.filter { !$0.text.isEmpty }

        guard !cleanLines.isEmpty else {
            throw TTSNarrationError.emptyScript
        }

        try FileManager.default.createDirectory(at: workDir, withIntermediateDirectories: true)

        let isLocal = Self.isLocalEndpoint(baseURL)
        // 远程连接不传本地 output_dir；本机连接可传 workDir 由服务端顺便写入，若返回路径本机不可读仍走 HTTP 拉取兜底
        let batchReq = TTSBatchRequest(
            items: cleanLines.enumerated().map { idx, line in
                TTSBatchLineRequest(
                    id: String(format: "s%02d", idx + 1),
                    text: line.text,
                    pauseAfterMs: line.pauseAfterMs
                )
            },
            preset: preset,
            speed: speed,
            format: format,
            cacheMode: "static",
            postprocess: postprocess,
            merge: isLocal,
            exportSRT: isLocal,
            outputDir: isLocal ? workDir.path : nil
        )

        let url = try buildURL(baseURL: baseURL, path: "/v1/tts/batch")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(batchReq)

        let data = try await perform(req, endpointLabel: baseURL)
        let batchResult: TTSBatchResult
        do {
            batchResult = try JSONDecoder().decode(TTSBatchResult.self, from: data)
        } catch {
            throw TTSNarrationError.decodeFailed(error.localizedDescription)
        }

        let cues = Self.buildSubtitleCues(from: batchResult.items)
        let localSRTURL = workDir.appendingPathComponent("narration.srt")
        let localAudioURL = workDir.appendingPathComponent("narration_merged.\(format)")

        // 若为本机且服务端合并文件与 SRT 本机均直接可读，可直接使用；否则走远程兼容协议：逐段拉取 /v1/audio/{cache_key}.{format} + 本机 ffmpeg 拼接 + 本机写 SRT
        if isLocal,
           let mergedPath = batchResult.merged_audio_path,
           let serverSrtPath = batchResult.srt_path,
           FileManager.default.isReadableFile(atPath: mergedPath),
           FileManager.default.isReadableFile(atPath: serverSrtPath) {
            let serverAudio = URL(fileURLWithPath: mergedPath)
            let serverSRT = URL(fileURLWithPath: serverSrtPath)
            return TTSAssembledNarration(
                audioURL: serverAudio,
                srtURL: serverSRT,
                cues: cues,
                totalDurationMs: batchResult.total_duration_ms,
                cacheHits: batchResult.cache_hits,
                totalItems: batchResult.total_items,
                usedRemoteAssembly: false
            )
        }

        // 远程兼容路径（或服务端文件不可本地直读时）：
        let srtText = Self.renderSRT(cues: cues)
        try srtText.write(to: localSRTURL, atomically: true, encoding: .utf8)

        let segmentsDir = workDir.appendingPathComponent("segments", isDirectory: true)
        try FileManager.default.createDirectory(at: segmentsDir, withIntermediateDirectories: true)

        var segmentFiles: [(audioURL: URL, pauseAfterMs: Int)] = []
        for (idx, item) in batchResult.items.enumerated() {
            let audioEndpointURL: URL
            if item.audio_url.lowercased().hasPrefix("http://") || item.audio_url.lowercased().hasPrefix("https://") {
                guard let abs = URL(string: item.audio_url) else {
                    throw TTSNarrationError.invalidURL(item.audio_url)
                }
                audioEndpointURL = abs
            } else {
                let pathPart = item.audio_url.isEmpty
                    ? "/v1/audio/\(item.cache_key).\(format)"
                    : item.audio_url
                audioEndpointURL = try buildURL(baseURL: baseURL, path: pathPart)
            }

            let segData = try await perform(URLRequest(url: audioEndpointURL), endpointLabel: baseURL)
            let segURL = segmentsDir.appendingPathComponent(String(format: "%03d_%@.%@", idx, item.cache_key, format))
            try segData.write(to: segURL, options: .atomic)
            segmentFiles.append((segURL, item.pause_after_ms))
        }

        try await concatenateSegmentsWithFFmpeg(
            segments: segmentFiles,
            outputURL: localAudioURL,
            workDir: segmentsDir
        )

        return TTSAssembledNarration(
            audioURL: localAudioURL,
            srtURL: localSRTURL,
            cues: cues,
            totalDurationMs: batchResult.total_duration_ms,
            cacheHits: batchResult.cache_hits,
            totalItems: batchResult.total_items,
            usedRemoteAssembly: true
        )
    }

    public static func buildSubtitleCues(from items: [TTSBatchItemResult]) -> [SubtitleCue] {
        items.enumerated().map { idx, item in
            let safeEnd = max(item.start_ms + 200, item.end_ms)
            return SubtitleCue(
                id: item.id,
                index: idx + 1,
                startMs: item.start_ms,
                endMs: safeEnd,
                text: item.text
            )
        }
    }

    public static func renderSRT(cues: [SubtitleCue]) -> String {
        cues.map { cue in
            """
            \(cue.index)
            \(SubtitleCue.formatSRTClock(cue.startMs)) --> \(SubtitleCue.formatSRTClock(cue.endMs))
            \(cue.text)
            """
        }.joined(separator: "\n\n") + (cues.isEmpty ? "" : "\n")
    }

    private func concatenateSegmentsWithFFmpeg(
        segments: [(audioURL: URL, pauseAfterMs: Int)],
        outputURL: URL,
        workDir: URL
    ) async throws {
        guard FileManager.default.isExecutableFile(atPath: ffmpegPath) else {
            throw TTSNarrationError.ffmpegMissing
        }
        guard !segments.isEmpty else {
            throw TTSNarrationError.emptyScript
        }

        // 统一重采样拼接，避免不同片段采样率/静音格式冲突导致 concat 失败
        var inputs: [String] = []
        var filterParts: [String] = []
        var concatInputs: [String] = []
        var inputIdx = 0

        for (i, seg) in segments.enumerated() {
            inputs.append(contentsOf: ["-i", seg.audioURL.path])
            filterParts.append("[\(inputIdx):a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo[a\(i)]")
            concatInputs.append("[a\(i)]")
            inputIdx += 1

            if seg.pauseAfterMs > 0 && i < segments.count - 1 {
                let sec = String(format: "%.3f", Double(seg.pauseAfterMs) / 1000.0)
                inputs.append(contentsOf: ["-f", "lavfi", "-t", sec, "-i", "anullsrc=r=48000:cl=stereo"])
                filterParts.append("[\(inputIdx):a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo[s\(i)]")
                concatInputs.append("[s\(i)]")
                inputIdx += 1
            }
        }

        let filterComplex = filterParts.joined(separator: ";") + ";" +
            concatInputs.joined() + "concat=n=\(concatInputs.count):v=0:a=1[outa]"

        var args = ["-y"] + inputs + ["-filter_complex", filterComplex, "-map", "[outa]"]
        if outputURL.pathExtension.lowercased() == "wav" {
            args.append(contentsOf: ["-c:a", "pcm_s16le", outputURL.path])
        } else {
            args.append(contentsOf: ["-c:a", "libmp3lame", "-b:a", "192k", outputURL.path])
        }

        try await runProcess(executablePath: ffmpegPath, arguments: args)
    }

    /// 将配音音轨与字幕合入最终 MP4（支持原系统音 -18dB 自动闪避混音）
    public func muxNarrationIntoVideo(
        videoURL: URL,
        narrationAudioURL: URL,
        srtURL: URL?,
        outputURL: URL,
        duckOriginalAudio: Bool = true
    ) async throws {
        guard FileManager.default.isExecutableFile(atPath: ffmpegPath) else {
            throw TTSNarrationError.ffmpegMissing
        }

        let asset = AVURLAsset(url: videoURL)
        let audioTracks = (try? await asset.loadTracks(withMediaType: .audio)) ?? []
        let hasOriginalAudio = !audioTracks.isEmpty

        try? FileManager.default.removeItem(at: outputURL)
        var args = ["-y", "-i", videoURL.path, "-i", narrationAudioURL.path]

        var hasSRT = false
        if let srt = srtURL, FileManager.default.isReadableFile(atPath: srt.path) {
            args.append(contentsOf: ["-i", srt.path])
            hasSRT = true
        }

        if hasOriginalAudio && duckOriginalAudio {
            // 原声压低 -18dB（约 0.126 倍幅值）与配音混音
            args.append(contentsOf: [
                "-filter_complex",
                "[0:a]aresample=48000,volume=0.126[bg];[1:a]aresample=48000[fg];[bg][fg]amix=inputs=2:duration=longest:dropout_transition=0.2[aout]",
                "-map", "0:v:0",
                "-map", "[aout]"
            ])
        } else {
            args.append(contentsOf: [
                "-map", "0:v:0",
                "-map", "1:a:0"
            ])
        }

        if hasSRT {
            args.append(contentsOf: ["-map", "2:0", "-c:s", "mov_text"])
        }

        args.append(contentsOf: [
            "-c:v", "copy",
            "-c:a", "aac",
            "-b:a", "192k",
            "-movflags", "+faststart",
            outputURL.path
        ])

        try await runProcess(executablePath: ffmpegPath, arguments: args)
    }

    private func buildURL(baseURL: String, path: String) throws -> URL {
        let trimmed = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw TTSNarrationError.invalidURL(baseURL) }
        let normalizedBase = trimmed.hasSuffix("/") ? String(trimmed.dropLast()) : trimmed
        let normalizedPath = path.hasPrefix("/") ? path : "/\(path)"
        guard let url = URL(string: normalizedBase + normalizedPath) else {
            throw TTSNarrationError.invalidURL(baseURL + normalizedPath)
        }
        return url
    }

    private func perform(_ request: URLRequest, endpointLabel: String) async throws -> Data {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw TTSNarrationError.offline(endpointLabel)
        }
        guard let http = response as? HTTPURLResponse else {
            throw TTSNarrationError.offline(endpointLabel)
        }
        guard (200...299).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw TTSNarrationError.serverError(http.statusCode, msg)
        }
        return data
    }

    private func runProcess(executablePath: String, arguments: [String]) async throws {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            DispatchQueue.global(qos: .userInitiated).async {
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: executablePath)
                proc.arguments = arguments
                let errPipe = Pipe()
                proc.standardError = errPipe
                proc.standardOutput = Pipe()
                do {
                    try proc.run()
                } catch {
                    cont.resume(throwing: TTSNarrationError.ffmpegFailed(error.localizedDescription))
                    return
                }
                let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
                proc.waitUntilExit()
                if proc.terminationStatus == 0 {
                    cont.resume()
                } else {
                    let msg = String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? L10n.tr("Exit code {code}", ["code": "\(proc.terminationStatus)"])
                    cont.resume(throwing: TTSNarrationError.ffmpegFailed(String(msg.suffix(400))))
                }
            }
        }
    }
}
