using System.Text.Json;
using System.Text.Json.Serialization;

namespace LucidShot.Core;

public enum AIProviderKind
{
    OpenAICompatible,
    Gemini
}

public enum AppAppearanceMode
{
    Light,
    Dark,
    System
}

public enum TranslationEngineMode
{
    FreeFast,
    AIVision
}

public sealed record AIProfilePreset(
    string Id,
    string Name,
    string Subtitle,
    AIProviderKind Provider,
    string BaseUrl,
    string Model);

public sealed record TranslationTargetOption(string Code, string NativeName);

public sealed class AppSettingsData
{
    public string AppLanguage { get; set; } = "en";
    public string AppearanceMode { get; set; } = "light";
    public string CaptureHotkey { get; set; } = "Alt+A";
    public string RecordHotkey { get; set; } = "Alt+Shift+R";
    public bool LaunchAtLogin { get; set; } = false;
    public bool EnableAutoSnap { get; set; } = true;
    public bool ShowMagnifier { get; set; } = true;
    public bool PlayCaptureSound { get; set; } = true;

    public string AiProvider { get; set; } = "openai_compatible";
    public string AiBaseUrl { get; set; } = "https://api.deepseek.com";
    public string AiModel { get; set; } = "deepseek-flash";

    public string TranslationTarget { get; set; } = "en";
    public string TranslationEngine { get; set; } = "free_fast";

    public string LocalSaveFolder { get; set; } = "";
    public string GoogleDriveCustomFolder { get; set; } = "";
    public string GoogleDriveSubfolderName { get; set; } = "LucidShot Captures";
    public bool GoogleDriveOrganizeByMonth { get; set; } = true;
    public bool GoogleDriveCopyToClipboardToo { get; set; } = true;
    public bool GoogleDriveSmartAINaming { get; set; } = true;

    public int RecFps { get; set; } = 30;
    public bool RecAutoZoomEnabled { get; set; } = true;
    public double RecZoomScale { get; set; } = 1.75;
    public string RecBackdropPreset { get; set; } = "glacierFrost";
    public double RecPadding { get; set; } = 48;
    public double RecCornerRadius { get; set; } = 16;
    public bool RecShowCursor { get; set; } = true;
    public bool RecCaptureSystemAudio { get; set; } = true;
    public string RecTtsServerUrl { get; set; } = "http://127.0.0.1:18785";
    public string RecTtsPreset { get; set; } = "video_narrator";
    public bool RecDuckOriginalAudio { get; set; } = true;
}

internal sealed class CredentialsPayload
{
    public string ApiKey { get; set; } = "";
}

/// <summary>
/// Isolated Windows settings & credentials store (%APPDATA%\LucidShot\).
/// Defaults to English (en) and supports live switching across all 10 languages.
/// </summary>
public sealed class AppSettingsStore
{
    private static readonly JsonSerializerOptions JsonOpts = new()
    {
        WriteIndented = true,
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        DefaultIgnoreCondition = JsonIgnoreCondition.Never
    };

    public static readonly TranslationTargetOption[] TranslationTargets =
    [
        new("en", "English"),
        new("zh-CN", "简体中文"),
        new("zh-TW", "繁體中文"),
        new("ja", "日本語"),
        new("ko", "한국어"),
        new("es", "Español"),
        new("fr", "Français"),
        new("it", "Italiano"),
        new("de", "Deutsch"),
        new("ar", "العربية")
    ];

    public static IReadOnlyList<AIProfilePreset> Presets =>
    [
        new("deepseek-flash", "DeepSeek Flash", L10n.Tr("Latest V4.1 native multimodal vision (Recommended)"), AIProviderKind.OpenAICompatible, "https://api.deepseek.com", "deepseek-flash"),
        new("deepseek-v4-pro", "DeepSeek V4 Pro", L10n.Tr("Flagship deep reasoning model"), AIProviderKind.OpenAICompatible, "https://api.deepseek.com", "deepseek-v4-pro"),
        new("gemini-2.5-flash", "Google Gemini 2.5 Flash", L10n.Tr("Fast multimodal vision & OCR"), AIProviderKind.Gemini, "https://generativelanguage.googleapis.com", "gemini-2.5-flash"),
        new("openai-gpt-4o", "OpenAI GPT-4o", L10n.Tr("OpenAI multimodal flagship"), AIProviderKind.OpenAICompatible, "https://api.openai.com/v1", "gpt-4o"),
        new("ollama-local", "Ollama (Local Offline)", L10n.Tr("100% private local vision model"), AIProviderKind.OpenAICompatible, "http://127.0.0.1:11434/v1", "qwen2.5vl:7b")
    ];

    public string SettingsDirectory { get; }
    public string SettingsPath => Path.Combine(SettingsDirectory, "settings.json");
    public string CredentialsPath => Path.Combine(SettingsDirectory, "credentials.json");

    private readonly bool _syncGlobalLanguage;
    public AppSettingsData Data { get; private set; }
    private string _apiKey = "";

    public event Action? Changed;

    public static AppSettingsStore Shared { get; } = new AppSettingsStore();

    public AppSettingsStore(string? directoryOverride = null, bool? syncGlobalLanguage = null)
    {
        _syncGlobalLanguage = syncGlobalLanguage ?? (directoryOverride is null);
        SettingsDirectory = directoryOverride ?? Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
            "LucidShot");

        Data = LoadSettings();
        if (string.IsNullOrWhiteSpace(Data.LocalSaveFolder))
        {
            var pics = Environment.GetFolderPath(Environment.SpecialFolder.MyPictures);
            if (string.IsNullOrWhiteSpace(pics)) pics = SettingsDirectory;
            Data.LocalSaveFolder = Path.Combine(pics, "LucidShot");
        }
        _apiKey = LoadCredentials();

        if (_syncGlobalLanguage)
        {
            L10n.SetLanguage(AppLanguage);
        }
    }

    public AppLanguage AppLanguage
    {
        get => AppLanguageExtensions.Parse(Data.AppLanguage);
        set
        {
            Data.AppLanguage = value.Code();
            SaveSettings();
            if (_syncGlobalLanguage)
            {
                L10n.SetLanguage(value);
            }
            Changed?.Invoke();
        }
    }

    public AppAppearanceMode AppearanceMode
    {
        get => Data.AppearanceMode switch
        {
            "dark" => AppAppearanceMode.Dark,
            "system" => AppAppearanceMode.System,
            _ => AppAppearanceMode.Light
        };
        set
        {
            Data.AppearanceMode = value switch
            {
                AppAppearanceMode.Dark => "dark",
                AppAppearanceMode.System => "system",
                _ => "light"
            };
            SaveSettings();
            Changed?.Invoke();
        }
    }

    public AIProviderKind AiProvider
    {
        get => Data.AiProvider == "gemini" ? AIProviderKind.Gemini : AIProviderKind.OpenAICompatible;
        set
        {
            Data.AiProvider = value == AIProviderKind.Gemini ? "gemini" : "openai_compatible";
            SaveSettings();
            Changed?.Invoke();
        }
    }

    public string AiApiKey
    {
        get => _apiKey;
        set
        {
            _apiKey = value ?? "";
            SaveCredentials(_apiKey);
            Changed?.Invoke();
        }
    }

    public bool IsAiConfigured =>
        !string.IsNullOrWhiteSpace(_apiKey) ||
        Data.AiBaseUrl.Contains("127.0.0.1", StringComparison.OrdinalIgnoreCase) ||
        Data.AiBaseUrl.Contains("localhost", StringComparison.OrdinalIgnoreCase);

    public void ApplyPreset(AIProfilePreset preset)
    {
        Data.AiProvider = preset.Provider == AIProviderKind.Gemini ? "gemini" : "openai_compatible";
        Data.AiBaseUrl = preset.BaseUrl;
        Data.AiModel = preset.Model;
        SaveSettings();
        Changed?.Invoke();
    }

    public void Save()
    {
        SaveSettings();
        Changed?.Invoke();
    }

    private AppSettingsData LoadSettings()
    {
        try
        {
            if (File.Exists(SettingsPath))
            {
                var json = File.ReadAllText(SettingsPath);
                var parsed = JsonSerializer.Deserialize<AppSettingsData>(json, JsonOpts);
                if (parsed is not null) return parsed;
            }
        }
        catch
        {
            // Fallback to clean defaults
        }
        return new AppSettingsData();
    }

    private void SaveSettings()
    {
        try
        {
            Directory.CreateDirectory(SettingsDirectory);
            var json = JsonSerializer.Serialize(Data, JsonOpts);
            File.WriteAllText(SettingsPath, json);
        }
        catch
        {
            // Non-fatal in read-only sandboxes
        }
    }

    private string LoadCredentials()
    {
        try
        {
            if (File.Exists(CredentialsPath))
            {
                var json = File.ReadAllText(CredentialsPath);
                var payload = JsonSerializer.Deserialize<CredentialsPayload>(json, JsonOpts);
                return payload?.ApiKey ?? "";
            }
        }
        catch
        {
            // Ignore malformed file
        }
        return "";
    }

    private void SaveCredentials(string key)
    {
        try
        {
            Directory.CreateDirectory(SettingsDirectory);
            var json = JsonSerializer.Serialize(new CredentialsPayload { ApiKey = key }, JsonOpts);
            File.WriteAllText(CredentialsPath, json);
            if (!OperatingSystem.IsWindows())
            {
                File.SetUnixFileMode(CredentialsPath, UnixFileMode.UserRead | UnixFileMode.UserWrite);
            }
        }
        catch
        {
            // Ignore file permission errors
        }
    }
}
