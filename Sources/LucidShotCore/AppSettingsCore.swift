import Foundation
import CoreGraphics
import CryptoKit
import IOKit

public enum AIProviderKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case openAICompatible = "openai_compatible"
    case gemini = "gemini"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .openAICompatible:
            return L10n.tr("DeepSeek / OpenAI-Compatible API")
        case .gemini:
            return L10n.tr("Google Gemini Native API")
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
    case en = "en"
    case zhCN = "zh-CN"
    case zhTW = "zh-TW"
    case ja = "ja"
    case ko = "ko"
    case es = "es"
    case fr = "fr"
    case it = "it"
    case de = "de"
    case ar = "ar"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .en:   return "English"
        case .zhCN: return "简体中文"
        case .zhTW: return "繁體中文"
        case .ja:   return "日本語"
        case .ko:   return "한국어"
        case .es:   return "Español"
        case .fr:   return "Français"
        case .it:   return "Italiano"
        case .de:   return "Deutsch"
        case .ar:   return "العربية"
        }
    }
}

public enum TranslationEngineMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case freeFast = "free_fast"
    case aiVision = "ai_vision"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .freeFast: return L10n.tr("Fast In-Place Translation (No Key)")
        case .aiVision: return L10n.tr("AI Vision Direct Translation")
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
        case .light:  return L10n.tr("Light Frost")
        case .dark:   return L10n.tr("Obsidian Dark")
        case .system: return L10n.tr("Follow System")
        }
    }
}

/// Core settings persistence engine (UserDefaults + 0600 credentials.json + recording & language settings).
public final class AppSettingsStore {
    public static let shared = AppSettingsStore()

    public static var presets: [AIProfilePreset] {
        [
            AIProfilePreset(
                id: "deepseek-flash",
                name: "DeepSeek Flash",
                subtitle: L10n.tr("Latest V4.1 native multimodal vision (Recommended)"),
                provider: .openAICompatible,
                baseURL: "https://api.deepseek.com",
                model: "deepseek-flash"
            ),
            AIProfilePreset(
                id: "deepseek-v4-pro",
                name: "DeepSeek V4 Pro",
                subtitle: L10n.tr("Flagship deep reasoning model"),
                provider: .openAICompatible,
                baseURL: "https://api.deepseek.com",
                model: "deepseek-v4-pro"
            ),
            AIProfilePreset(
                id: "gemini-flash",
                name: "Gemini 2.5 Flash",
                subtitle: L10n.tr("Google native high-speed multimodal"),
                provider: .gemini,
                baseURL: "https://generativelanguage.googleapis.com",
                model: "gemini-2.5-flash"
            ),
            AIProfilePreset(
                id: "openai-gpt4o",
                name: "OpenAI GPT-4o",
                subtitle: L10n.tr("Official or OpenAI-compatible relay"),
                provider: .openAICompatible,
                baseURL: "https://api.openai.com/v1",
                model: "gpt-4o"
            ),
            AIProfilePreset(
                id: "openrouter",
                name: "OpenRouter",
                subtitle: L10n.tr("Multi-model gateway with a single API key"),
                provider: .openAICompatible,
                baseURL: "https://openrouter.ai/api/v1",
                model: "deepseek/deepseek-flash"
            ),
            AIProfilePreset(
                id: "ollama-local",
                name: L10n.tr("Local Ollama"),
                subtitle: L10n.tr("100% offline local inference, no API key required"),
                provider: .openAICompatible,
                baseURL: "http://127.0.0.1:11434/v1",
                model: "qwen2.5vl:7b"
            )
        ]
    }

    public let defaults: UserDefaults
    public let credentialsURL: URL
    private let syncGlobalLanguage: Bool

    // Interface language (defaults to English)
    public var appLanguage: AppLanguage {
        didSet {
            defaults.set(appLanguage.rawValue, forKey: "appLanguage")
            if syncGlobalLanguage {
                L10n.setLanguage(appLanguage)
            }
        }
    }

    // AI settings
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

    // Translation settings
    public var translationTarget: TranslationTargetLanguage {
        didSet { defaults.set(translationTarget.rawValue, forKey: "translationTarget") }
    }
    public var translationEngine: TranslationEngineMode {
        didSet { defaults.set(translationEngine.rawValue, forKey: "translationEngine") }
    }

    // Google Drive settings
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

    // Global capture hotkey (default Option + A)
    public var captureHotKeyCode: UInt32 {
        didSet { defaults.set(Int(captureHotKeyCode), forKey: "captureHotKeyCode") }
    }
    public var captureHotKeyModifiers: UInt32 {
        didSet { defaults.set(Int(captureHotKeyModifiers), forKey: "captureHotKeyModifiers") }
    }

    // Local save & experience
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

    // Auto-zoom screen recording & optional TTS settings (rec_* namespace)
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

    // Last capture selection memory
    public var lastCaptureDisplayID: CGDirectDisplayID?
    public var lastCaptureFlippedRect: CGRect?

    public init(suiteName: String? = nil, credentialsURL: URL? = nil, syncGlobalLanguage: Bool? = nil) {
        let shouldSyncLanguage = syncGlobalLanguage ?? (suiteName == nil)
        self.syncGlobalLanguage = shouldSyncLanguage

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

        let resolvedLang = defaults.string(forKey: "appLanguage").flatMap(AppLanguage.init(rawValue:)) ?? .en
        self.appLanguage = resolvedLang
        if shouldSyncLanguage {
            L10n.setLanguage(resolvedLang)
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

        self.translationTarget = defaults.string(forKey: "translationTarget").flatMap(TranslationTargetLanguage.init(rawValue:)) ?? .en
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
        self.appearanceMode = defaults.string(forKey: "appearanceMode").flatMap(AppAppearanceMode.init(rawValue:)) ?? .system

        // Recording defaults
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

    private static let machineEncryptionKey: SymmetricKey = {
        let uuid = hardwarePlatformUUID() ?? ProcessInfo.processInfo.hostName
        let material = Data("io.github.congxiao9399.LucidShot.cred.v1|\(uuid)|\(NSUserName())".utf8)
        let digest = SHA256.hash(data: material)
        return SymmetricKey(data: digest)
    }()

    private static func hardwarePlatformUUID() -> String? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPlatformExpertDevice"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        guard let cfProp = IORegistryEntryCreateCFProperty(service, "IOPlatformUUID" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() else {
            return nil
        }
        return cfProp as? String
    }

    private static func loadSecretAPIKey(from url: URL) -> String {
        guard let data = try? Data(contentsOf: url),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: String] else {
            return ""
        }
        // Encrypted v1 envelope (AES-256-GCM bound to local machine + user)
        if let enc = dict["enc_v1"], !enc.isEmpty,
           let combined = Data(base64Encoded: enc),
           let box = try? AES.GCM.SealedBox(combined: combined),
           let plain = try? AES.GCM.open(box, using: machineEncryptionKey),
           let key = String(data: plain, encoding: .utf8) {
            return key
        }
        // Seamless one-time migration from legacy plaintext credentials.json
        if let legacy = dict["ai_api_key"], !legacy.isEmpty {
            writeEncryptedSecret(legacy, to: url)
            return legacy
        }
        return ""
    }

    private static func writeEncryptedSecret(_ key: String, to url: URL) {
        let dir = url.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let payload: [String: String]
        if key.isEmpty {
            payload = ["enc_v1": ""]
        } else if let sealed = try? AES.GCM.seal(Data(key.utf8), using: machineEncryptionKey),
                  let combined = sealed.combined {
            payload = ["enc_v1": combined.base64EncodedString()]
        } else {
            payload = ["ai_api_key": key]
        }
        if let data = try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted]) {
            try? data.write(to: url, options: .atomic)
            try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        }
    }

    private func saveSecretAPIKey(_ key: String) {
        Self.writeEncryptedSecret(key, to: credentialsURL)
    }
}
