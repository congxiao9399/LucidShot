using System.Diagnostics;
using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;

namespace LucidShot.Core;

public sealed record AiChatMessage(string Role, string Content, string Reasoning = "");

/// <summary>
/// Multimodal AI Vision streaming client supporting DeepSeek, OpenAI, OpenRouter, Ollama (OpenAI-compatible)
/// and Google Gemini Native API, with reasoning-chain streaming and connection testing.
/// </summary>
public sealed class AIVisionClient
{
    private readonly HttpClient _http;

    public AIVisionClient(HttpClient? httpClient = null)
    {
        _http = httpClient ?? new HttpClient { Timeout = TimeSpan.FromSeconds(120) };
    }

    public async Task<string> TestConnectionAsync(AppSettingsStore settings, CancellationToken ct = default)
    {
        var sw = Stopwatch.StartNew();
        var model = settings.Data.AiModel.Trim();
        var baseUrl = settings.Data.AiBaseUrl.Trim().TrimEnd('/');
        var apiKey = settings.AiApiKey.Trim();

        if (!settings.IsAiConfigured)
        {
            throw new InvalidOperationException(L10n.Tr("API Key is not configured. Please enter your DeepSeek, Gemini, OpenAI, or compatible API Key."));
        }

        if (settings.AiProvider == AIProviderKind.Gemini)
        {
            var url = $"{baseUrl}/v1beta/models/{Uri.EscapeDataString(model)}:generateContent";
            var payload = new
            {
                contents = new[] { new { parts = new[] { new { text = "Reply OK" } } } },
                generationConfig = new { maxOutputTokens = 8 }
            };
            using var req = new HttpRequestMessage(HttpMethod.Post, url);
            req.Headers.Add("x-goog-api-key", apiKey);
            req.Content = new StringContent(JsonSerializer.Serialize(payload), Encoding.UTF8, "application/json");
            using var resp = await _http.SendAsync(req, ct);
            if (!resp.IsSuccessStatusCode)
            {
                var err = await resp.Content.ReadAsStringAsync(ct);
                throw new InvalidOperationException($"HTTP {(int)resp.StatusCode}: {err[..Math.Min(180, err.Length)]}");
            }
        }
        else
        {
            var endpoint = BuildOpenAIEndpoint(baseUrl);
            using var req = new HttpRequestMessage(HttpMethod.Post, endpoint);
            if (!string.IsNullOrWhiteSpace(apiKey))
            {
                req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", apiKey);
            }
            var payload = new
            {
                model,
                messages = new[] { new { role = "user", content = "Reply OK" } },
                max_tokens = 8
            };
            req.Content = new StringContent(JsonSerializer.Serialize(payload), Encoding.UTF8, "application/json");
            using var resp = await _http.SendAsync(req, ct);
            if (!resp.IsSuccessStatusCode)
            {
                var err = await resp.Content.ReadAsStringAsync(ct);
                throw new InvalidOperationException($"HTTP {(int)resp.StatusCode}: {err[..Math.Min(180, err.Length)]}");
            }
        }

        sw.Stop();
        return L10n.Tr("Connected · {model} ({ms} ms)", new Dictionary<string, string>
        {
            ["model"] = model,
            ["ms"] = sw.ElapsedMilliseconds.ToString()
        });
    }

    public async Task StreamChatAsync(
        AppSettingsStore settings,
        byte[] pngImageBytes,
        IReadOnlyList<AiChatMessage> history,
        Action<string> onContentChunk,
        Action<string>? onReasoningChunk = null,
        CancellationToken ct = default)
    {
        if (!settings.IsAiConfigured)
        {
            throw new InvalidOperationException(L10n.Tr("API Key is not configured. Please enter your DeepSeek, Gemini, OpenAI, or compatible API Key."));
        }

        var base64 = Convert.ToBase64String(pngImageBytes);
        var model = settings.Data.AiModel.Trim();
        var baseUrl = settings.Data.AiBaseUrl.Trim().TrimEnd('/');
        var apiKey = settings.AiApiKey.Trim();
        var sysPrompt = $"You are LucidShot's multimodal visual assistant. Respond clearly and concisely in {settings.AppLanguage.AiPromptLanguageName()} unless the user asks for another language.";

        if (settings.AiProvider == AIProviderKind.Gemini)
        {
            var url = $"{baseUrl}/v1beta/models/{Uri.EscapeDataString(model)}:generateContent";
            var parts = new List<object>
            {
                new { inline_data = new { mime_type = "image/png", data = base64 } },
                new { text = sysPrompt + "\n\n" + string.Join("\n", history.Select(m => $"{m.Role}: {m.Content}")) }
            };
            var payload = new { contents = new[] { new { role = "user", parts } } };
            using var geminiReq = new HttpRequestMessage(HttpMethod.Post, url);
            geminiReq.Headers.Add("x-goog-api-key", apiKey);
            geminiReq.Content = new StringContent(JsonSerializer.Serialize(payload), Encoding.UTF8, "application/json");
            using var resp = await _http.SendAsync(geminiReq, ct);
            var body = await resp.Content.ReadAsStringAsync(ct);
            if (!resp.IsSuccessStatusCode)
            {
                throw new InvalidOperationException($"Gemini HTTP {(int)resp.StatusCode}: {body[..Math.Min(220, body.Length)]}");
            }
            using var doc = JsonDocument.Parse(body);
            if (doc.RootElement.TryGetProperty("candidates", out var cands) && cands.GetArrayLength() > 0)
            {
                var pArr = cands[0].GetProperty("content").GetProperty("parts");
                foreach (var p in pArr.EnumerateArray())
                {
                    if (p.TryGetProperty("text", out var t)) onContentChunk(t.GetString() ?? "");
                }
            }
            return;
        }

        var messages = new List<object> { new { role = "system", content = sysPrompt } };
        for (int i = 0; i < history.Count; i++)
        {
            var msg = history[i];
            if (i == 0 && msg.Role == "user")
            {
                messages.Add(new
                {
                    role = "user",
                    content = new object[]
                    {
                        new { type = "text", text = msg.Content },
                        new { type = "image_url", image_url = new { url = $"data:image/png;base64,{base64}" } }
                    }
                });
            }
            else
            {
                messages.Add(new { role = msg.Role, content = msg.Content });
            }
        }

        var endpoint = BuildOpenAIEndpoint(baseUrl);
        using var req = new HttpRequestMessage(HttpMethod.Post, endpoint);
        if (!string.IsNullOrWhiteSpace(apiKey))
        {
            req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", apiKey);
        }
        req.Content = new StringContent(
            JsonSerializer.Serialize(new { model, messages, stream = true }),
            Encoding.UTF8,
            "application/json");

        using var streamResp = await _http.SendAsync(req, HttpCompletionOption.ResponseHeadersRead, ct);
        if (!streamResp.IsSuccessStatusCode)
        {
            var err = await streamResp.Content.ReadAsStringAsync(ct);
            throw new InvalidOperationException($"HTTP {(int)streamResp.StatusCode}: {err[..Math.Min(220, err.Length)]}");
        }

        await using var stream = await streamResp.Content.ReadAsStreamAsync(ct);
        using var reader = new StreamReader(stream);
        while (!reader.EndOfStream && !ct.IsCancellationRequested)
        {
            var line = await reader.ReadLineAsync(ct);
            if (string.IsNullOrWhiteSpace(line) || !line.StartsWith("data:", StringComparison.Ordinal)) continue;
            var data = line[5..].Trim();
            if (data == "[DONE]") break;

            try
            {
                using var doc = JsonDocument.Parse(data);
                if (!doc.RootElement.TryGetProperty("choices", out var choices) || choices.GetArrayLength() == 0) continue;
                if (!choices[0].TryGetProperty("delta", out var delta)) continue;
                if (delta.TryGetProperty("reasoning_content", out var rc) && rc.ValueKind == JsonValueKind.String)
                {
                    var rs = rc.GetString();
                    if (!string.IsNullOrEmpty(rs)) onReasoningChunk?.Invoke(rs);
                }
                if (delta.TryGetProperty("content", out var cc) && cc.ValueKind == JsonValueKind.String)
                {
                    var cs = cc.GetString();
                    if (!string.IsNullOrEmpty(cs)) onContentChunk(cs);
                }
            }
            catch
            {
                // Ignore partial/keepalive JSON chunks
            }
        }
    }

    public static string BuildOpenAIEndpoint(string baseUrl)
    {
        var trimmed = baseUrl.Trim().TrimEnd('/');
        if (trimmed.EndsWith("/chat/completions", StringComparison.OrdinalIgnoreCase)) return trimmed;
        if (trimmed.EndsWith("/v1", StringComparison.OrdinalIgnoreCase)) return $"{trimmed}/chat/completions";
        return $"{trimmed}/v1/chat/completions";
    }
}
