import Foundation
import CoreGraphics

public enum AIProviderKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case openAICompatible = "openai_compatible"
    case gemini = "gemini"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .openAICompatible:
            return "DeepSeek / OpenAI 兼容接口"
        case .gemini:
            return "Google Gemini 原生接口"
        }
    }
}

public struct AIProfilePreset: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let subtitle: String
    public let provider: AIProviderKind
    public let baseURL: String
    public let model: String

    public init(id: String, name: String, subtitle: String, provider: AIProviderKind, baseURL: String, model: String) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.provider = provider
        self.baseURL = baseURL
        self.model = model
    }
}

public enum TranslationTargetLanguage: String, CaseIterable, Identifiable, Codable, Sendable {
    case zhCN = "zh-CN"
    case en = "en"
    case ja = "ja"
    case ko = "ko"
    case zhTW = "zh-TW"
    case fr = "fr"
    case de = "de"
    case es = "es"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .zhCN: return "简体中文"
        case .en: return "English"
        case .ja: return "日本語"
        case .ko: return "한국어"
        case .zhTW: return "繁體中文"
        case .fr: return "Français"
        case .de: return "Deutsch"
        case .es: return "Español"
        }
    }
}

public enum TranslationEngineMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case freeFast = "free_fast"
    case aiVision = "ai_vision"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .freeFast: return "免 Key 极速原位翻译"
        case .aiVision: return "DeepSeek / AI 大模型直译"
        }
    }
}

public enum AppAppearanceMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case light = "light"
    case dark = "dark"
    case system = "system"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .light:  return "浅色磨砂"
        case .dark:   return "深空曜石"
        case .system: return "跟随系统"
        }
    }
}

/// 纯核心配置持久化引擎（保留全部既有 UserDefaults 键与 credentials.json 0600 契约 + 新增 rec_ 录屏键）
public final class AppSettingsStore {
    public static let shared = AppSettingsStore()

    public static let presets: [AIProfilePreset] = [
        AIProfilePreset(
            id: "deepseek-flash",
            name: "DeepSeek Flash",
            subtitle: "最新 V4.1 原生多模态识图（推荐）",
            provider: .openAICompatible,
            baseURL: "https://api.deepseek.com",
            model: "deepseek-flash"
        ),
        AIProfilePreset(
            id: "deepseek-v4-pro",
            name: "DeepSeek V4 Pro",
            subtitle: "官方旗舰深度推理模型",
            provider: .openAICompatible,
            baseURL: "https://api.deepseek.com",
            model: "deepseek-v4-pro"
        ),
        AIProfilePreset(
            id: "gemini-flash",
            name: "Gemini 2.5 Flash",
            subtitle: "Google 原生高速多模态",
            provider: .gemini,
            baseURL: "https://generativelanguage.googleapis.com",
            model: "gemini-2.5-flash"
        ),
        AIProfilePreset(
            id: "openai-gpt4o",
            name: "OpenAI GPT-4o",
            subtitle: "官方或兼容中转接口",
            provider: .openAICompatible,
            baseURL: "https://api.openai.com/v1",
            model: "gpt-4o"
        ),
        AIProfilePreset(
            id: "openrouter",
            name: "OpenRouter",
            subtitle: "单 Key 聚合多模型",
            provider: .openAICompatible,
            baseURL: "https://openrouter.ai/api/v1",
            model: "deepseek/deepseek-flash"
        ),
        AIProfilePreset(
            id: "ollama-local",
            name: "本地 Ollama",
            subtitle: "完全离线运行，免 Key",
            provider: .openAICompatible,
            baseURL: "http://127.0.0.1:11434/v1",
            model: "qwen2.5vl:7b"
        )
    ]

    public let defaults: UserDefaults
    public let credentialsURL: URL

    // AI 配置（旧键全量兼容）
    public var aiProvider: AIProviderKind {
        didSet { defaults.set(aiProvider.rawValue, forKey: "aiProvider") }
    }
    public var aiBaseURL: String {
        didSet { defaults.set(aiBaseURL, forKey: "aiBaseURL") }
    }
    public var aiModel: String {
        didSet { defaults.set(aiModel, forKey: "aiModel") }
    }
    public var aiAPIKey: String {
        didSet { saveSecretAPIKey(aiAPIKey) }
    }

    // 翻译配置
    public var translationTarget: TranslationTargetLanguage {
        didSet { defaults.set(translationTarget.rawValue, forKey: "translationTarget") }
    }
    public var translationEngine: TranslationEngineMode {
        didSet { defaults.set(translationEngine.rawValue, forKey: "translationEngine") }
    }

    // Google Drive 配置
    public var googleDriveCustomFolder: String {
        didSet { defaults.set(googleDriveCustomFolder, forKey: "googleDriveCustomFolder") }
    }
    public var googleDriveSubfolderName: String {
        didSet { defaults.set(googleDriveSubfolderName, forKey: "googleDriveSubfolderName") }
    }
    public var googleDriveOrganizeByMonth: Bool {
        didSet { defaults.set(googleDriveOrganizeByMonth, forKey: "googleDriveOrganizeByMonth") }
    }
    public var googleDriveCopyToClipboardToo: Bool {
        didSet { defaults.set(googleDriveCopyToClipboardToo, forKey: "googleDriveCopyToClipboardToo") }
    }
    public var googleDriveSmartAINaming: Bool {
        didSet { defaults.set(googleDriveSmartAINaming, forKey: "googleDriveSmartAINaming") }
    }

    // 快捷键（默认 Option + A）
    public var captureHotKeyCode: UInt32 {
        didSet { defaults.set(Int(captureHotKeyCode), forKey: "captureHotKeyCode") }
    }
    public var captureHotKeyModifiers: UInt32 {
        didSet { defaults.set(Int(captureHotKeyModifiers), forKey: "captureHotKeyModifiers") }
    }

    // 本地保存与体验
    public var localSaveFolder: String {
        didSet { defaults.set(localSaveFolder, forKey: "localSaveFolder") }
    }
    public var enableAutoSnap: Bool {
        didSet { defaults.set(enableAutoSnap, forKey: "enableAutoSnap") }
    }
    public var showMagnifier: Bool {
        didSet { defaults.set(showMagnifier, forKey: "showMagnifier") }
    }
    public var playCaptureSound: Bool {
        didSet { defaults.set(playCaptureSound, forKey: "playCaptureSound") }
    }
    public var appearanceMode: AppAppearanceMode {
        didSet { defaults.set(appearanceMode.rawValue, forKey: "appearanceMode") }
    }

    // 自动缩放录屏与可选 TTS 配音配置（rec_* 命名空间）
    public var recFPS: Int {
        didSet { defaults.set(recFPS, forKey: "rec_fps") }
    }
    public var recAutoZoomEnabled: Bool {
        didSet { defaults.set(recAutoZoomEnabled, forKey: "rec_autoZoomEnabled") }
    }
    public var recZoomScale: Double {
        didSet { defaults.set(recZoomScale, forKey: "rec_zoomScale") }
    }
    public var recBackdropPreset: BeautifyBackgroundPreset {
        didSet { defaults.set(recBackdropPreset.rawValue, forKey: "rec_backdropPreset") }
    }
    public var recPadding: Double {
        didSet { defaults.set(recPadding, forKey: "rec_padding") }
    }
    public var recCornerRadius: Double {
        didSet { defaults.set(recCornerRadius, forKey: "rec_cornerRadius") }
    }
    public var recShowCursor: Bool {
        didSet { defaults.set(recShowCursor, forKey: "rec_showCursor") }
    }
    public var recCaptureSystemAudio: Bool {
        didSet { defaults.set(recCaptureSystemAudio, forKey: "rec_captureSystemAudio") }
    }
    public var recCaptureMicrophone: Bool {
        didSet { defaults.set(recCaptureMicrophone, forKey: "rec_captureMicrophone") }
    }
    public var recTTSServerURL: String {
        didSet { defaults.set(recTTSServerURL, forKey: "rec_ttsServerURL") }
    }
    public var recTTSPreset: String {
        didSet { defaults.set(recTTSPreset, forKey: "rec_ttsPreset") }
    }
    public var recDuckOriginalAudio: Bool {
        didSet { defaults.set(recDuckOriginalAudio, forKey: "rec_duckOriginalAudio") }
    }

    // 上一次截图选区记忆
    public var lastCaptureDisplayID: CGDirectDisplayID?
    public var lastCaptureFlippedRect: CGRect?

    public init(suiteName: String? = nil, credentialsURL: URL? = nil) {
        if let suiteName {
            self.defaults = UserDefaults(suiteName: suiteName) ?? .standard
        } else {
            self.defaults = .standard
        }

        if let credentialsURL {
            self.credentialsURL = credentialsURL
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            let dir = appSupport.appendingPathComponent("LucidShot", isDirectory: true)
            self.credentialsURL = dir.appendingPathComponent("credentials.json")
        }

        let loadedKey = Self.loadSecretAPIKey(from: self.credentialsURL)
        let savedBase = defaults.string(forKey: "aiBaseURL")
        let savedModel = defaults.string(forKey: "aiModel")
        let savedProvider = defaults.string(forKey: "aiProvider").flatMap(AIProviderKind.init(rawValue:))

        if loadedKey.isEmpty && (savedBase == nil || savedBase == "https://generativelanguage.googleapis.com") {
            self.aiProvider = .openAICompatible
            self.aiBaseURL = "https://api.deepseek.com"
            self.aiModel = "deepseek-flash"
        } else {
            self.aiProvider = savedProvider ?? .openAICompatible
            self.aiBaseURL = savedBase ?? "https://api.deepseek.com"
            self.aiModel = savedModel ?? "deepseek-flash"
        }
        self.aiAPIKey = loadedKey

        self.translationTarget = defaults.string(forKey: "translationTarget").flatMap(TranslationTargetLanguage.init(rawValue:)) ?? .zhCN
        self.translationEngine = defaults.string(forKey: "translationEngine").flatMap(TranslationEngineMode.init(rawValue:)) ?? .freeFast

        self.googleDriveCustomFolder = defaults.string(forKey: "googleDriveCustomFolder") ?? ""
        self.googleDriveSubfolderName = defaults.string(forKey: "googleDriveSubfolderName") ?? "LucidShot Captures"
        self.googleDriveOrganizeByMonth = defaults.object(forKey: "googleDriveOrganizeByMonth") as? Bool ?? true
        self.googleDriveCopyToClipboardToo = defaults.object(forKey: "googleDriveCopyToClipboardToo") as? Bool ?? true
        self.googleDriveSmartAINaming = defaults.object(forKey: "googleDriveSmartAINaming") as? Bool ?? true

        if defaults.object(forKey: "captureHotKeyCode") != nil && defaults.object(forKey: "captureHotKeyModifiers") != nil {
            self.captureHotKeyCode = UInt32(defaults.integer(forKey: "captureHotKeyCode"))
            self.captureHotKeyModifiers = UInt32(defaults.integer(forKey: "captureHotKeyModifiers"))
        } else {
            self.captureHotKeyCode = 0 // kVK_ANSI_A
            self.captureHotKeyModifiers = 2048 // Carbon optionKey
        }

        let defaultPictures = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask).first?
            .appendingPathComponent("LucidShot").path ?? (NSHomeDirectory() + "/Pictures/LucidShot")
        self.localSaveFolder = defaults.string(forKey: "localSaveFolder") ?? defaultPictures

        self.enableAutoSnap = defaults.object(forKey: "enableAutoSnap") as? Bool ?? true
        self.showMagnifier = defaults.object(forKey: "showMagnifier") as? Bool ?? true
        self.playCaptureSound = defaults.object(forKey: "playCaptureSound") as? Bool ?? true
        self.appearanceMode = defaults.string(forKey: "appearanceMode").flatMap(AppAppearanceMode.init(rawValue:)) ?? .light

        // 录屏默认配置
        let savedFPS = defaults.integer(forKey: "rec_fps")
        self.recFPS = (savedFPS == 30 || savedFPS == 60) ? savedFPS : 30
        self.recAutoZoomEnabled = defaults.object(forKey: "rec_autoZoomEnabled") as? Bool ?? true
        let savedZoom = defaults.double(forKey: "rec_zoomScale")
        self.recZoomScale = (savedZoom >= 1.1 && savedZoom <= 3.0) ? savedZoom : 1.75
        self.recBackdropPreset = defaults.string(forKey: "rec_backdropPreset").flatMap(BeautifyBackgroundPreset.init(rawValue:)) ?? .glacierFrost
        let savedPad = defaults.object(forKey: "rec_padding") as? Double
        self.recPadding = savedPad ?? 48
        let savedRadius = defaults.object(forKey: "rec_cornerRadius") as? Double
        self.recCornerRadius = savedRadius ?? 16
        self.recShowCursor = defaults.object(forKey: "rec_showCursor") as? Bool ?? true
        self.recCaptureSystemAudio = defaults.object(forKey: "rec_captureSystemAudio") as? Bool ?? true
        self.recCaptureMicrophone = defaults.object(forKey: "rec_captureMicrophone") as? Bool ?? false
        self.recTTSServerURL = defaults.string(forKey: "rec_ttsServerURL") ?? "http://127.0.0.1:18785"
        self.recTTSPreset = defaults.string(forKey: "rec_ttsPreset") ?? "video_narrator"
        self.recDuckOriginalAudio = defaults.object(forKey: "rec_duckOriginalAudio") as? Bool ?? true

        if defaults.object(forKey: "lastRectW") != nil {
            let w = defaults.double(forKey: "lastRectW")
            let h = defaults.double(forKey: "lastRectH")
            if w >= 12 && h >= 12 {
                self.lastCaptureDisplayID = CGDirectDisplayID(defaults.integer(forKey: "lastDisplayID"))
                self.lastCaptureFlippedRect = CGRect(
                    x: defaults.double(forKey: "lastRectX"),
                    y: defaults.double(forKey: "lastRectY"),
                    width: w,
                    height: h
                )
            }
        }
    }

    public func rememberLastSelection(displayID: CGDirectDisplayID, flippedRect: CGRect) {
        lastCaptureDisplayID = displayID
        lastCaptureFlippedRect = flippedRect
        defaults.set(Int(displayID), forKey: "lastDisplayID")
        defaults.set(flippedRect.origin.x, forKey: "lastRectX")
        defaults.set(flippedRect.origin.y, forKey: "lastRectY")
        defaults.set(flippedRect.width, forKey: "lastRectW")
        defaults.set(flippedRect.height, forKey: "lastRectH")
    }

    public var captureHotKeyDisplay: String {
        HotKeyFormatter.displayString(keyCode: captureHotKeyCode, carbonModifiers: captureHotKeyModifiers)
    }

    public var isAIConfigured: Bool {
        if aiBaseURL.contains("127.0.0.1") || aiBaseURL.contains("localhost") {
            return !aiModel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        return !aiAPIKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               !aiModel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public func applyPreset(_ preset: AIProfilePreset) {
        aiProvider = preset.provider
        aiBaseURL = preset.baseURL
        aiModel = preset.model
    }

    private static func loadSecretAPIKey(from url: URL) -> String {
        guard let data = try? Data(contentsOf: url),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: String],
              let key = dict["ai_api_key"] else {
            return ""
        }
        return key
    }

    private func saveSecretAPIKey(_ key: String) {
        let dir = credentialsURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let payload = ["ai_api_key": key]
        if let data = try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted]) {
            try? data.write(to: credentialsURL, options: .atomic)
            try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: credentialsURL.path)
        }
    }
}
