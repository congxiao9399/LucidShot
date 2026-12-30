import Foundation

/// Supported interface languages for LucidShot (defaults to English).
public enum AppLanguage: String, CaseIterable, Identifiable, Codable, Sendable {
    case en = "en"
    case zhHans = "zh-Hans"
    case zhHant = "zh-Hant"
    case ja = "ja"
    case ko = "ko"
    case es = "es"
    case fr = "fr"
    case it = "it"
    case de = "de"
    case ar = "ar"

    public var id: String { rawValue }

    /// Native language name shown in the in-app language picker.
    public var nativeName: String {
        switch self {
        case .en:     return "English"
        case .zhHans: return "简体中文"
        case .zhHant: return "繁體中文"
        case .ja:     return "日本語"
        case .ko:     return "한국어"
        case .es:     return "Español"
        case .fr:     return "Français"
        case .it:     return "Italiano"
        case .de:     return "Deutsch"
        case .ar:     return "العربية"
        }
    }

    /// Language name used when instructing multimodal AI models.
    public var aiPromptLanguageName: String {
        switch self {
        case .en:     return "English"
        case .zhHans: return "Simplified Chinese"
        case .zhHant: return "Traditional Chinese"
        case .ja:     return "Japanese"
        case .ko:     return "Korean"
        case .es:     return "Spanish"
        case .fr:     return "French"
        case .it:     return "Italian"
        case .de:     return "German"
        case .ar:     return "Arabic"
        }
    }

    /// Whether this language uses right-to-left layout direction.
    public var isRightToLeft: Bool {
        self == .ar
    }
}

/// Lightweight, crash-proof runtime localization engine backed by bundled JSON locale tables.
/// Works seamlessly inside `LucidShot.app`, `swift run`, Xcode, and `swift test`.
public enum L10n {
    private static let lock = NSLock()
    private static var _currentLanguage: AppLanguage = .en
    private static var tableCache: [AppLanguage: [String: String]] = [:]

    public static var currentLanguage: AppLanguage {
        lock.withLock { _currentLanguage }
    }

    public static func setLanguage(_ language: AppLanguage) {
        lock.withLock {
            _currentLanguage = language
        }
    }

    /// Translate an English canonical string into the active (or specified) language.
    public static func tr(_ english: String, language: AppLanguage? = nil) -> String {
        let lang = language ?? currentLanguage
        let dict = translations(for: lang)
        if let translated = dict[english], !translated.isEmpty {
            return translated
        }
        return english
    }

    /// Translate a parameterized English template using named `{placeholder}` substitutions.
    public static func tr(_ english: String, _ params: [String: String], language: AppLanguage? = nil) -> String {
        var result = tr(english, language: language)
        for (key, value) in params {
            result = result.replacingOccurrences(of: "{\(key)}", with: value)
        }
        return result
    }

    /// Return the full loaded translation dictionary for a given language (used by unit tests).
    public static func translations(for language: AppLanguage) -> [String: String] {
        if let cached = lock.withLock({ tableCache[language] }) {
            return cached
        }
        let loaded = loadLocaleJSON(for: language)
        lock.withLock {
            tableCache[language] = loaded
        }
        return loaded
    }

    private static func loadLocaleJSON(for language: AppLanguage) -> [String: String] {
        let code = language.rawValue

        // 1. Check Bundle.main paths first so standalone packaged .app bundles never invoke
        //    SwiftPM's Bundle.module accessor (which fatalErrors if the build-dir bundle is absent).
        var mainCandidates: [URL] = []
        if let u = Bundle.main.url(forResource: code, withExtension: "json", subdirectory: "Locales") {
            mainCandidates.append(u)
        }
        if let resURL = Bundle.main.resourceURL {
            mainCandidates.append(resURL.appendingPathComponent("Locales/\(code).json"))
            mainCandidates.append(resURL.appendingPathComponent("LucidShot_LucidShotCore.bundle/Locales/\(code).json"))
            mainCandidates.append(resURL.appendingPathComponent("LucidShot_LucidShotCore.bundle/Contents/Resources/Locales/\(code).json"))
        }
        for url in mainCandidates {
            if let decoded = decodeLocaleFile(at: url) {
                return decoded
            }
        }

        // 2. Fallback to SwiftPM Bundle.module (used by `swift test` and `swift run`).
        var moduleCandidates: [URL] = []
        if let u = Bundle.module.url(forResource: code, withExtension: "json", subdirectory: "Locales") {
            moduleCandidates.append(u)
        }
        if let u = Bundle.module.url(forResource: code, withExtension: "json", subdirectory: "Resources/Locales") {
            moduleCandidates.append(u)
        }
        for url in moduleCandidates {
            if let decoded = decodeLocaleFile(at: url) {
                return decoded
            }
        }
        return [:]
    }

    private static func decodeLocaleFile(at url: URL) -> [String: String]? {
        guard let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: String].self, from: data),
              !decoded.isEmpty else {
            return nil
        }
        return decoded
    }
}
