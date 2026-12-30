import Foundation
import Testing
@testable import LucidShotCore

@Suite("LucidShotCore 10-Language Localization Verification", .serialized)
struct LocalizationTests {
    private func extractPlaceholders(from string: String) -> [String] {
        var tokens: [String] = []
        var i = string.startIndex
        while i < string.endIndex {
            if string[i] == "{" {
                if let close = string[i...].firstIndex(of: "}") {
                    let token = String(string[i...close])
                    if token.count >= 3 && token.dropFirst().dropLast().allSatisfy({ $0.isLetter || $0.isNumber || $0 == "_" }) {
                        tokens.append(token)
                        i = string.index(after: close)
                        continue
                    }
                }
            }
            i = string.index(after: i)
        }
        return tokens.sorted()
    }

    @Test("Default language is English and all 10 languages are registered")
    func defaultLanguageAndCatalogCount() throws {
        let suite = "io.github.congxiao9399.LucidShot.l10n.\(UUID().uuidString)"
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("lucidshot_l10n_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer {
            UserDefaults().removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: tmpDir)
        }

        let store = AppSettingsStore(
            suiteName: suite,
            credentialsURL: tmpDir.appendingPathComponent("credentials.json"),
            syncGlobalLanguage: false
        )
        #expect(store.appLanguage == .en)
        #expect(store.translationTarget == .en)
        #expect(AppLanguage.allCases.count == 10)
        #expect(AppLanguage.ar.isRightToLeft == true)
        #expect(AppLanguage.en.isRightToLeft == false)

        // Verify persistence across reloads
        store.appLanguage = .ja
        let reloaded = AppSettingsStore(
            suiteName: suite,
            credentialsURL: tmpDir.appendingPathComponent("credentials.json"),
            syncGlobalLanguage: false
        )
        #expect(reloaded.appLanguage == .ja)
        // Restore global language to default English
        L10n.setLanguage(.en)
    }

    @Test("All 10 locale JSON files load cleanly with 100% key and placeholder parity")
    func allLocalesHaveCompleteKeysAndMatchingPlaceholders() throws {
        let enTable = L10n.translations(for: .en)
        #expect(enTable.count >= 550)

        let enKeys = Set(enTable.keys)
        for lang in AppLanguage.allCases {
            let table = L10n.translations(for: lang)
            #expect(!table.isEmpty, "Locale \(lang.rawValue) failed to load")
            let keys = Set(table.keys)
            #expect(keys == enKeys, "Key mismatch in locale \(lang.rawValue): missing=\(enKeys.subtracting(keys).count), extra=\(keys.subtracting(enKeys).count)")

            for (key, enVal) in enTable {
                let translated = try #require(table[key], "Missing key \(key) in \(lang.rawValue)")
                #expect(!translated.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Empty value for \(key) in \(lang.rawValue)")

                let enPH = extractPlaceholders(from: enVal)
                let trPH = extractPlaceholders(from: translated)
                #expect(trPH == enPH, "Placeholder mismatch in \(lang.rawValue) for key '\(key)': expected \(enPH), got \(trPH)")
            }
        }
    }

    @Test("Named placeholder substitution and runtime language switching work accurately")
    func runtimeSubstitutionAndSwitching() {
        defer { L10n.setLanguage(.en) }

        L10n.setLanguage(.en)
        #expect(L10n.tr("Start Capture") == "Start Capture")
        #expect(L10n.tr("Connected · {model} ({ms} ms)", ["model": "deepseek-flash", "ms": "42"]) == "Connected · deepseek-flash (42 ms)")

        L10n.setLanguage(.zhHans)
        #expect(L10n.tr("Start Capture") == "开始截图")
        #expect(L10n.tr("Connected · {model} ({ms} ms)", ["model": "deepseek-flash", "ms": "42"]).contains("deepseek-flash"))

        for lang in [AppLanguage.zhHant, .ja, .ko, .es, .fr, .it, .de, .ar] {
            let translated = L10n.tr("Start Capture", language: lang)
            #expect(!translated.isEmpty)
            #expect(translated != "Start Capture", "Expected translated Start Capture for \(lang.rawValue)")
        }
    }
}
