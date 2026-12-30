using System.Diagnostics;
using System.Text;
using System.Text.Json;

namespace LucidShot.Core;

public sealed record SubtitleCue(int Index, int StartMs, int EndMs, string Text);
public sealed record TtsPresetInfo(string Name, string Label);

/// <summary>
/// Optional custom HTTP TTS narration client (compatible with docs/TTS_SERVER_API.md),
/// UTF-8 SRT subtitle generator, and FFmpeg resolver/muxer.
/// </summary>
public sealed class TTSNarrationClient
{
    private readonly HttpClient _http;

    public TTSNarrationClient(HttpClient? httpClient = null)
    {
        _http = httpClient ?? new HttpClient { Timeout = TimeSpan.FromSeconds(15) };
    }

    public static string FormatSrtTimestamp(int totalMs)
    {
        int clamped = Math.Max(0, totalMs);
        int hours = clamped / 3_600_000;
        int minutes = (clamped % 3_600_000) / 60_000;
        int seconds = (clamped % 60_000) / 1_000;
        int ms = clamped % 1_000;
        return $"{hours:00}:{minutes:00}:{seconds:00},{ms:000}";
    }

    public static string RenderSrt(IReadOnlyList<SubtitleCue> cues)
    {
        var sb = new StringBuilder();
        for (int i = 0; i < cues.Count; i++)
        {
            var c = cues[i];
            sb.AppendLine((i + 1).ToString());
            sb.AppendLine($"{FormatSrtTimestamp(c.StartMs)} --> {FormatSrtTimestamp(c.EndMs)}");
            sb.AppendLine(c.Text.Trim());
            sb.AppendLine();
        }
        return sb.ToString();
    }

    public async Task<(bool Online, IReadOnlyList<TtsPresetInfo> Presets, string Note)> ProbeAsync(string baseUrl, CancellationToken ct = default)
    {
        var trimmed = baseUrl.Trim().TrimEnd('/');
        if (string.IsNullOrWhiteSpace(trimmed))
        {
            return (false, DefaultPresets(), L10n.Tr("TTS server not configured"));
        }

        try
        {
            using var resp = await _http.GetAsync($"{trimmed}/api/presets", ct);
            if (!resp.IsSuccessStatusCode)
            {
                return (false, DefaultPresets(), $"HTTP {(int)resp.StatusCode}");
            }
            var body = await resp.Content.ReadAsStringAsync(ct);
            using var doc = JsonDocument.Parse(body);
            var list = new List<TtsPresetInfo>();
            if (doc.RootElement.TryGetProperty("presets", out var arr) && arr.ValueKind == JsonValueKind.Array)
            {
                foreach (var item in arr.EnumerateArray())
                {
                    var name = item.TryGetProperty("name", out var n) ? n.GetString() ?? "" : "";
                    var label = item.TryGetProperty("label", out var l) ? l.GetString() ?? name : name;
                    if (!string.IsNullOrWhiteSpace(name))
                    {
                        list.Add(new TtsPresetInfo(name, label));
                    }
                }
            }
            if (list.Count == 0) list.AddRange(DefaultPresets());
            return (true, list, L10n.Tr("TTS Server Connected ({endpoint})", new Dictionary<string, string> { ["endpoint"] = trimmed }));
        }
        catch (Exception ex)
        {
            return (false, DefaultPresets(), ex.Message);
        }
    }

    public static IReadOnlyList<TtsPresetInfo> DefaultPresets() =>
    [
        new("video_narrator", L10n.Tr("Default Narrator"))
    ];

    public static string? ResolveBinary(string name)
    {
        var exeName = OperatingSystem.IsWindows() ? $"{name}.exe" : name;
        var pathEnv = Environment.GetEnvironmentVariable("PATH") ?? "";
        foreach (var dir in pathEnv.Split(Path.PathSeparator, StringSplitOptions.RemoveEmptyEntries))
        {
            var full = Path.Combine(dir.Trim(), exeName);
            if (File.Exists(full)) return full;
        }
        if (OperatingSystem.IsWindows())
        {
            string[] extra =
            [
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "ffmpeg", "bin", exeName),
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Microsoft", "WinGet", "Links", exeName),
                Path.Combine(AppContext.BaseDirectory, exeName)
            ];
            foreach (var p in extra)
            {
                if (File.Exists(p)) return p;
            }
        }
        return null;
    }

    public static async Task<bool> RunFfmpegAsync(IReadOnlyList<string> args, CancellationToken ct = default)
    {
        var ffmpeg = ResolveBinary("ffmpeg");
        if (ffmpeg is null) return false;

        var psi = new ProcessStartInfo
        {
            FileName = ffmpeg,
            UseShellExecute = false,
            CreateNoWindow = true,
            RedirectStandardError = true,
            RedirectStandardOutput = true
        };
        foreach (var a in args) psi.ArgumentList.Add(a);

        using var proc = Process.Start(psi);
        if (proc is null) return false;
        await proc.WaitForExitAsync(ct);
        return proc.ExitCode == 0;
    }
}
