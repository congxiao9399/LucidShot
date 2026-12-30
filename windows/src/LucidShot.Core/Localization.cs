using System.Text.Json;

namespace LucidShot.Core;

public enum AppLanguage
{
    En,
    ZhHans,
    ZhHant,
    Ja,
    Ko,
    Es,
    Fr,
    It,
    De,
    Ar
}

public static class AppLanguageExtensions
{
    public static readonly AppLanguage[] AllLanguages =
    [
        AppLanguage.En,
        AppLanguage.ZhHans,
        AppLanguage.ZhHant,
        AppLanguage.Ja,
        AppLanguage.Ko,
        AppLanguage.Es,
        AppLanguage.Fr,
        AppLanguage.It,
        AppLanguage.De,
        AppLanguage.Ar
    ];

    public static string Code(this AppLanguage lang) => lang switch
    {
        AppLanguage.En => "en",
        AppLanguage.ZhHans => "zh-Hans",
        AppLanguage.ZhHant => "zh-Hant",
        AppLanguage.Ja => "ja",
        AppLanguage.Ko => "ko",
        AppLanguage.Es => "es",
        AppLanguage.Fr => "fr",
        AppLanguage.It => "it",
        AppLanguage.De => "de",
        AppLanguage.Ar => "ar",
        _ => "en"
    };

    public static string NativeName(this AppLanguage lang) => lang switch
    {
        AppLanguage.En => "English",
        AppLanguage.ZhHans => "简体中文",
        AppLanguage.ZhHant => "繁體中文",
        AppLanguage.Ja => "日本語",
        AppLanguage.Ko => "한국어",
        AppLanguage.Es => "Español",
        AppLanguage.Fr => "Français",
        AppLanguage.It => "Italiano",
        AppLanguage.De => "Deutsch",
        AppLanguage.Ar => "العربية",
        _ => "English"
    };

    public static string AiPromptLanguageName(this AppLanguage lang) => lang switch
    {
        AppLanguage.En => "English",
        AppLanguage.ZhHans => "Simplified Chinese",
        AppLanguage.ZhHant => "Traditional Chinese",
        AppLanguage.Ja => "Japanese",
        AppLanguage.Ko => "Korean",
        AppLanguage.Es => "Spanish",
        AppLanguage.Fr => "French",
        AppLanguage.It => "Italian",
        AppLanguage.De => "German",
        AppLanguage.Ar => "Arabic",
        _ => "English"
    };

    public static bool IsRightToLeft(this AppLanguage lang) => lang == AppLanguage.Ar;

    public static AppLanguage Parse(string? code) => code switch
    {
        "en" => AppLanguage.En,
        "zh-Hans" => AppLanguage.ZhHans,
        "zh-Hant" => AppLanguage.ZhHant,
        "ja" => AppLanguage.Ja,
        "ko" => AppLanguage.Ko,
        "es" => AppLanguage.Es,
        "fr" => AppLanguage.Fr,
        "it" => AppLanguage.It,
        "de" => AppLanguage.De,
        "ar" => AppLanguage.Ar,
        _ => AppLanguage.En
    };
}

/// <summary>
/// Thread-safe, crash-proof 10-language localization engine backed by the shared JSON locale catalogs.
/// </summary>
public static class L10n
{
    private static readonly object Sync = new();
    private static AppLanguage _current = AppLanguage.En;
    private static readonly Dictionary<AppLanguage, IReadOnlyDictionary<string, string>> Cache = new();

    public static event Action<AppLanguage>? LanguageChanged;

    public static AppLanguage CurrentLanguage
    {
        get { lock (Sync) return _current; }
    }

    public static void SetLanguage(AppLanguage language)
    {
        bool changed;
        lock (Sync)
        {
            changed = _current != language;
            _current = language;
        }
        if (changed)
        {
            LanguageChanged?.Invoke(language);
        }
    }

    public static string Tr(string english, AppLanguage? language = null)
    {
        var lang = language ?? CurrentLanguage;
        var dict = Translations(lang);
        if (dict.TryGetValue(english, out var value) && !string.IsNullOrEmpty(value))
        {
            return value;
        }
        return english;
    }

    public static string Tr(string english, IReadOnlyDictionary<string, string> parameters, AppLanguage? language = null)
    {
        var text = Tr(english, language);
        foreach (var kv in parameters)
        {
            text = text.Replace("{" + kv.Key + "}", kv.Value, StringComparison.Ordinal);
        }
        return text;
    }

    public static IReadOnlyDictionary<string, string> Translations(AppLanguage language)
    {
        lock (Sync)
        {
            if (Cache.TryGetValue(language, out var cached))
            {
                return cached;
            }
        }

        var loaded = LoadLocaleJson(language);
        lock (Sync)
        {
            Cache[language] = loaded;
        }
        return loaded;
    }

    private static IReadOnlyDictionary<string, string> LoadLocaleJson(AppLanguage language)
    {
        var fileName = $"{language.Code()}.json";
        var baseDir = AppContext.BaseDirectory;
        var candidates = new List<string>
        {
            Path.Combine(baseDir, "Locales", fileName),
            Path.Combine(baseDir, fileName),
            Path.GetFullPath(Path.Combine(baseDir, "..", "..", "..", "..", "..", "..", "Sources", "LucidShotCore", "Resources", "Locales", fileName)),
            Path.GetFullPath(Path.Combine(Directory.GetCurrentDirectory(), "Sources", "LucidShotCore", "Resources", "Locales", fileName))
        };

        foreach (var path in candidates)
        {
            if (!File.Exists(path)) continue;
            try
            {
                var json = File.ReadAllText(path);
                var dict = JsonSerializer.Deserialize<Dictionary<string, string>>(json);
                if (dict is { Count: > 0 })
                {
                    return dict;
                }
            }
            catch
            {
                // Try next candidate
            }
        }

        return new Dictionary<string, string>();
    }
}
