using System.Text;
using System.Text.Json;

namespace LucidShot.Core;

public sealed record TranslationResult(string OriginalText, string TranslatedText, string EngineLabel);

/// <summary>
/// Fast zero-key text translation (public endpoint) + AI Vision direct image translation across 10 languages.
/// </summary>
public sealed class TranslationClient
{
    private readonly HttpClient _http;

    public TranslationClient(HttpClient? httpClient = null)
    {
        _http = httpClient ?? new HttpClient { Timeout = TimeSpan.FromSeconds(25) };
    }

    public async Task<string> TranslateTextFastAsync(string text, string targetCode, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(text)) return "";
        var url = $"https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl={Uri.EscapeDataString(targetCode)}&dt=t&q={Uri.EscapeDataString(text)}";
        using var resp = await _http.GetAsync(url, ct);
        resp.EnsureSuccessStatusCode();
        var body = await resp.Content.ReadAsStringAsync(ct);

        using var doc = JsonDocument.Parse(body);
        var sb = new StringBuilder();
        if (doc.RootElement.ValueKind == JsonValueKind.Array && doc.RootElement.GetArrayLength() > 0)
        {
            var outer = doc.RootElement[0];
            if (outer.ValueKind == JsonValueKind.Array)
            {
                foreach (var seg in outer.EnumerateArray())
                {
                    if (seg.ValueKind == JsonValueKind.Array && seg.GetArrayLength() > 0 && seg[0].ValueKind == JsonValueKind.String)
                    {
                        sb.Append(seg[0].GetString());
                    }
                }
            }
        }
        return sb.ToString();
    }

    public async Task<TranslationResult> TranslateWithAIAsync(
        AppSettingsStore settings,
        byte[] pngImageBytes,
        string targetDisplayName,
        CancellationToken ct = default)
    {
        var ai = new AIVisionClient(_http);
        var sb = new StringBuilder();
        var prompt = $"Extract all visible text from this screenshot and translate it accurately into {targetDisplayName}. Return only the clean translated text preserving line breaks.";
        await ai.StreamChatAsync(settings, pngImageBytes, [new AiChatMessage("user", prompt)], chunk => sb.Append(chunk), null, ct);
        return new TranslationResult(
            L10n.Tr("Source screenshot analyzed directly by AI Vision"),
            sb.ToString().Trim(),
            L10n.Tr("AI Vision Direct Translation"));
    }
}
