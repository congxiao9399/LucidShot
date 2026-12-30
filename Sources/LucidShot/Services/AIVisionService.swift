import Foundation
import AppKit
import LucidShotCore

struct AIChatMessage: Identifiable, Sendable {
    let id = UUID()
    let role: String // "user" or "assistant"
    var content: String
    var reasoning: String = ""
}

enum AIVisionError: LocalizedError {
    case notConfigured
    case imageEncodeFailed
    case invalidEndpoint(String)
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return L10n.tr("API Key is not configured. Please enter your DeepSeek, Gemini, OpenAI, or compatible API Key.")
        case .imageEncodeFailed:
            return L10n.tr("Failed to encode screenshot data.")
        case .invalidEndpoint(let url):
            return L10n.tr("Invalid API endpoint: {url}", ["url": url])
        case .apiError(let msg):
            return L10n.tr("AI API error: {message}", ["message": msg])
        }
    }
}

final class AIVisionService {
    /// 一键测试当前 API Key 与模型连通性（轻量文本探测）
    @MainActor
    static func testConnection() async throws -> String {
        let settings = AppSettings.shared
        guard settings.isAIConfigured else {
            throw AIVisionError.notConfigured
        }

        let baseURL = settings.aiBaseURL.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let model = settings.aiModel.trimmingCharacters(in: .whitespacesAndNewlines)
        let apiKey = settings.aiAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let start = CFAbsoluteTimeGetCurrent()

        switch settings.aiProvider {
        case .openAICompatible:
            let endpoint = baseURL.hasSuffix("/chat/completions") ? baseURL : "\(baseURL)/chat/completions"
            guard let url = URL(string: endpoint) else { throw AIVisionError.invalidEndpoint(endpoint) }
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = 20
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            if !apiKey.isEmpty {
                req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
            }
            let body: [String: Any] = [
                "model": model,
                "max_tokens": 16,
                "messages": [["role": "user", "content": "Reply OK"]]
            ]
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (data, resp) = try await SharedNetworkSession.session.data(for: req)
            if let http = resp as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                let txt = String(data: data, encoding: .utf8) ?? ""
                throw AIVisionError.apiError("HTTP \(http.statusCode)：\(extractFriendlyError(txt))")
            }
            let ms = Int((CFAbsoluteTimeGetCurrent() - start) * 1000)
            return L10n.tr("Connected · {model} ({ms} ms)", ["model": model, "ms": "\(ms)"])

        case .gemini:
            let cleanModel = model.hasPrefix("models/") ? String(model.dropFirst("models/".count)) : model
            let endpoint = "\(baseURL)/v1beta/models/\(cleanModel):generateContent"
            guard let url = URL(string: endpoint) else { throw AIVisionError.invalidEndpoint(endpoint) }
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = 20
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
            let body: [String: Any] = [
                "contents": [["role": "user", "parts": [["text": "Reply OK"]]]]
            ]
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (data, resp) = try await SharedNetworkSession.session.data(for: req)
            if let http = resp as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                let txt = String(data: data, encoding: .utf8) ?? ""
                throw AIVisionError.apiError("HTTP \(http.statusCode)：\(extractFriendlyError(txt))")
            }
            let ms = Int((CFAbsoluteTimeGetCurrent() - start) * 1000)
            return L10n.tr("Connected · {model} ({ms} ms)", ["model": cleanModel, "ms": "\(ms)"])
        }
    }

    /// 一次性非流式辅助调用（例如 AI 识图翻译）
    @MainActor
    static func completeOnce(image: NSImage, prompt: String) async throws -> String {
        var buffer = ""
        try await streamChat(
            image: image,
            history: [AIChatMessage(role: "user", content: prompt)],
            onChunk: { chunk in
                buffer += chunk
            },
            onReasoningChunk: nil
        )
        return buffer.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 流式多轮识图问答（完美支持 DeepSeek V4.1 Flash 多模态、思考流以及 Gemini / OpenAI 兼容接口）
    @MainActor
    static func streamChat(
        image: NSImage,
        history: [AIChatMessage],
        onChunk: @escaping @MainActor (String) -> Void,
        onReasoningChunk: (@MainActor (String) -> Void)? = nil
    ) async throws {
        let settings = AppSettings.shared
        guard settings.isAIConfigured else {
            throw AIVisionError.notConfigured
        }
        guard let jpegData = ScreenCaptureService.aiOptimizedJPEGData(from: image) else {
            throw AIVisionError.imageEncodeFailed
        }
        let base64 = jpegData.base64EncodedString()

        let provider = settings.aiProvider
        let baseURL = settings.aiBaseURL.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let model = settings.aiModel.trimmingCharacters(in: .whitespacesAndNewlines)
        let apiKey = settings.aiAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)

        switch provider {
        case .gemini:
            try await streamGemini(
                baseURL: baseURL,
                model: model,
                apiKey: apiKey,
                imageBase64: base64,
                history: history,
                onChunk: onChunk
            )
        case .openAICompatible:
            try await streamOpenAICompatible(
                baseURL: baseURL,
                model: model,
                apiKey: apiKey,
                imageBase64: base64,
                history: history,
                onChunk: onChunk,
                onReasoningChunk: onReasoningChunk
            )
        }
    }

    // MARK: - Google Gemini Native SSE Streaming

    private static func streamGemini(
        baseURL: String,
        model: String,
        apiKey: String,
        imageBase64: String,
        history: [AIChatMessage],
        onChunk: @escaping @MainActor (String) -> Void
    ) async throws {
        let cleanModel = model.hasPrefix("models/") ? String(model.dropFirst("models/".count)) : model
        let endpoint = "\(baseURL)/v1beta/models/\(cleanModel):streamGenerateContent?alt=sse"
        guard let url = URL(string: endpoint) else {
            throw AIVisionError.invalidEndpoint(endpoint)
        }

        var contents: [[String: Any]] = []
        var imageAttached = false

        for msg in history {
            let role = msg.role == "assistant" ? "model" : "user"
            var parts: [[String: Any]] = []
            if role == "user" && !imageAttached {
                parts.append([
                    "inline_data": [
                        "mime_type": "image/jpeg",
                        "data": imageBase64
                    ]
                ])
                imageAttached = true
            }
            parts.append(["text": msg.content])
            contents.append([
                "role": role,
                "parts": parts
            ])
        }

        let bodyObj: [String: Any] = [
            "system_instruction": [
                "parts": [[
                    "text": "You are LucidShot, a macOS screenshot AI assistant. Analyze the user's captured screen image and answer clearly, concisely, and in a well-structured format in \(L10n.currentLanguage.aiPromptLanguageName) unless the user requests another language."
                ]]
            ],
            "contents": contents
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = try JSONSerialization.data(withJSONObject: bodyObj)

        let (bytes, response) = try await SharedNetworkSession.session.bytes(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            var errText = ""
            for try await line in bytes.lines { errText += line }
            throw AIVisionError.apiError("HTTP \(http.statusCode)：\(extractFriendlyError(errText))")
        }

        for try await line in bytes.lines {
            try Task.checkCancellation()
            guard line.hasPrefix("data:") else { continue }
            let payload = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
            guard !payload.isEmpty, payload != "[DONE]",
                  let data = payload.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let candidates = json["candidates"] as? [[String: Any]],
                  let content = candidates.first?["content"] as? [String: Any],
                  let parts = content["parts"] as? [[String: Any]] else {
                continue
            }
            for part in parts {
                if let text = part["text"] as? String, !text.isEmpty {
                    await onChunk(text)
                }
            }
        }
    }

    // MARK: - DeepSeek / OpenAI-Compatible SSE Streaming

    private static func streamOpenAICompatible(
        baseURL: String,
        model: String,
        apiKey: String,
        imageBase64: String,
        history: [AIChatMessage],
        onChunk: @escaping @MainActor (String) -> Void,
        onReasoningChunk: (@MainActor (String) -> Void)?
    ) async throws {
        let endpoint = baseURL.hasSuffix("/chat/completions") ? baseURL : "\(baseURL)/chat/completions"
        guard let url = URL(string: endpoint) else {
            throw AIVisionError.invalidEndpoint(endpoint)
        }

        var messages: [[String: Any]] = [[
            "role": "system",
            "content": "You are LucidShot, a macOS screenshot AI assistant. Analyze the user's captured screen image and answer clearly, concisely, and in a well-structured format in \(L10n.currentLanguage.aiPromptLanguageName) unless the user requests another language."
        ]]

        var imageAttached = false
        for msg in history {
            if msg.role == "user" && !imageAttached {
                messages.append([
                    "role": "user",
                    "content": [
                        [
                            "type": "text",
                            "text": msg.content
                        ],
                        [
                            "type": "image_url",
                            "image_url": [
                                "url": "data:image/jpeg;base64,\(imageBase64)",
                                "detail": "auto"
                            ]
                        ]
                    ]
                ])
                imageAttached = true
            } else {
                messages.append([
                    "role": msg.role,
                    "content": msg.content
                ])
            }
        }

        let bodyObj: [String: Any] = [
            "model": model,
            "stream": true,
            "messages": messages
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !apiKey.isEmpty {
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: bodyObj)

        let (bytes, response) = try await SharedNetworkSession.session.bytes(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            var errText = ""
            for try await line in bytes.lines { errText += line }
            throw AIVisionError.apiError("HTTP \(http.statusCode)：\(extractFriendlyError(errText))")
        }

        for try await line in bytes.lines {
            try Task.checkCancellation()
            guard line.hasPrefix("data:") else { continue }
            let payload = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
            guard !payload.isEmpty, payload != "[DONE]",
                  let data = payload.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let choices = json["choices"] as? [[String: Any]],
                  let delta = choices.first?["delta"] as? [String: Any] else {
                continue
            }
            if let reasoning = delta["reasoning_content"] as? String, !reasoning.isEmpty {
                await onReasoningChunk?(reasoning)
            }
            if let text = delta["content"] as? String, !text.isEmpty {
                await onChunk(text)
            }
        }
    }

    private static func extractFriendlyError(_ raw: String) -> String {
        if let data = raw.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let errObj = json["error"] as? [String: Any], let msg = errObj["message"] as? String {
                return msg
            }
            if let msg = json["message"] as? String {
                return msg
            }
        }
        return String(raw.prefix(240))
    }
}
