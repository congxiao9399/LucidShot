using System.Diagnostics;
using System.Drawing;
using System.IO;
using LucidShot.Core;

namespace LucidShot.Windows.Native;

public sealed record WindowsOcrOutput(string Text, long ElapsedMs, string EngineNote);

/// <summary>
/// Offline OCR helper on Windows: invokes installed Tesseract CLI if present, or falls back cleanly
/// to AI Vision OCR when configured.
/// </summary>
public static class WindowsOcrService
{
    public static async Task<WindowsOcrOutput> RecognizeAsync(RgbaImage image, AppSettingsStore settings, CancellationToken ct = default)
    {
        var sw = Stopwatch.StartNew();
        var png = image.ToPngBytes();

        // 1. Try local offline Tesseract CLI if installed (fast, 100% offline)
        var tesseract = TTSNarrationClient.ResolveBinary("tesseract");
        if (tesseract is not null)
        {
            var tmpPng = Path.Combine(Path.GetTempPath(), $"lucidshot_ocr_{Guid.NewGuid():N}.png");
            try
            {
                await File.WriteAllBytesAsync(tmpPng, png, ct);
                var psi = new ProcessStartInfo
                {
                    FileName = tesseract,
                    UseShellExecute = false,
                    CreateNoWindow = true,
                    RedirectStandardOutput = true,
                    RedirectStandardError = true
                };
                psi.ArgumentList.Add(tmpPng);
                psi.ArgumentList.Add("stdout");
                using var proc = Process.Start(psi);
                if (proc is not null)
                {
                    var text = await proc.StandardOutput.ReadToEndAsync(ct);
                    await proc.WaitForExitAsync(ct);
                    if (proc.ExitCode == 0)
                    {
                        sw.Stop();
                        return new WindowsOcrOutput(text.Trim(), sw.ElapsedMilliseconds, "Tesseract Offline OCR");
                    }
                }
            }
            catch { }
            finally
            {
                try { if (File.Exists(tmpPng)) File.Delete(tmpPng); } catch { }
            }
        }

        // 2. Try configured AI Vision model for high-accuracy multilingual OCR
        if (settings.IsAiConfigured)
        {
            var ai = new AIVisionClient();
            var sb = new System.Text.StringBuilder();
            await ai.StreamChatAsync(
                settings,
                png,
                [new AiChatMessage("user", "Extract all visible text from this screenshot verbatim, preserving layout and line breaks. Output only the extracted text.")],
                chunk => sb.Append(chunk),
                null,
                ct);
            sw.Stop();
            return new WindowsOcrOutput(sb.ToString().Trim(), sw.ElapsedMilliseconds, settings.Data.AiModel);
        }

        sw.Stop();
        return new WindowsOcrOutput(
            "",
            sw.ElapsedMilliseconds,
            L10n.Tr("API Key is not configured. Please enter your DeepSeek, Gemini, OpenAI, or compatible API Key."));
    }
}

public sealed record RecordedSessionResult(
    string OutputPath,
    string Format,
    int Width,
    int Height,
    int Fps,
    double DurationSeconds,
    long FileSizeBytes,
    RgbaImage PosterFrame,
    IReadOnlyList<(RgbaImage Frame, double Time)> RawFrames,
    IReadOnlyList<RecordedCursorSample> CursorSamples,
    IReadOnlyList<RecordedMouseClick> Clicks);

/// <summary>
/// Native Windows Auto-Zoom Screen Recorder & GIF recorder powered by GDI capture + ZoomTrajectoryEngine + FFmpeg.
/// </summary>
public sealed class ScreenRecorderService
{
    private readonly List<(RgbaImage Frame, double Time)> _frames = [];
    private readonly List<RecordedCursorSample> _cursorSamples = [];
    private readonly List<RecordedMouseClick> _clicks = [];
    private CancellationTokenSource? _cts;
    private Task? _captureTask;
    private Rectangle _region;
    private int _fps;
    private Stopwatch _sw = new();

    public bool IsRecording { get; private set; }
    public int ClickCount => _clicks.Count;
    public double ElapsedSeconds => _sw.Elapsed.TotalSeconds;

    public void Start(Rectangle region, int fps = 15)
    {
        if (IsRecording) return;
        _frames.Clear();
        _cursorSamples.Clear();
        _clicks.Clear();
        _region = region;
        _fps = Math.Clamp(fps, 8, 30);
        _cts = new CancellationTokenSource();
        _sw = Stopwatch.StartNew();
        IsRecording = true;

        var token = _cts.Token;
        _captureTask = Task.Run(async () =>
        {
            bool prevDown = false;
            int frameMs = Math.Max(25, 1000 / _fps);
            while (!token.IsCancellationRequested)
            {
                var loopStart = _sw.ElapsedMilliseconds;
                double t = _sw.Elapsed.TotalSeconds;
                try
                {
                    var frame = Win32Interop.CaptureScreenRegion(_region);
                    _frames.Add((frame, t));

                    if (Win32Interop.GetCursorPos(out var pt))
                    {
                        double nx = Math.Clamp((pt.X - _region.Left) / (double)Math.Max(1, _region.Width), 0.0, 1.0);
                        double ny = Math.Clamp((pt.Y - _region.Top) / (double)Math.Max(1, _region.Height), 0.0, 1.0);
                        _cursorSamples.Add(new RecordedCursorSample(t, new NormPoint(nx, ny)));

                        bool down = Win32Interop.IsLeftMouseDown();
                        if (down && !prevDown)
                        {
                            _clicks.Add(new RecordedMouseClick(t, new NormPoint(nx, ny)));
                        }
                        prevDown = down;
                    }
                }
                catch { }

                int spent = (int)(_sw.ElapsedMilliseconds - loopStart);
                int wait = frameMs - spent;
                if (wait > 2)
                {
                    try { await Task.Delay(wait, token); } catch { break; }
                }
            }
        }, token);
    }

    public async Task<RecordedSessionResult?> StopAndComposeAsync(
        AppSettingsStore settings,
        bool asGif = false,
        BeautifyBackgroundPreset? backdropOverride = null,
        bool? autoZoomOverride = null,
        double? zoomScaleOverride = null)
    {
        if (!IsRecording) return null;
        IsRecording = false;
        _cts?.Cancel();
        if (_captureTask is not null)
        {
            try { await _captureTask; } catch { }
        }
        _sw.Stop();

        if (_frames.Count == 0) return null;
        double duration = Math.Max(0.4, _sw.Elapsed.TotalSeconds);
        return await ComposeFramesAsync(
            _frames,
            _cursorSamples,
            _clicks,
            duration,
            _fps,
            settings,
            asGif,
            backdropOverride,
            autoZoomOverride,
            zoomScaleOverride);
    }

    public static async Task<RecordedSessionResult> ComposeFramesAsync(
        IReadOnlyList<(RgbaImage Frame, double Time)> rawFrames,
        IReadOnlyList<RecordedCursorSample> cursorSamples,
        IReadOnlyList<RecordedMouseClick> clicks,
        double duration,
        int fps,
        AppSettingsStore settings,
        bool asGif,
        BeautifyBackgroundPreset? backdropOverride = null,
        bool? autoZoomOverride = null,
        double? zoomScaleOverride = null)
    {
        var engine = new ZoomTrajectoryEngine();
        bool autoZoom = autoZoomOverride ?? settings.Data.RecAutoZoomEnabled;
        double zoomScale = zoomScaleOverride ?? settings.Data.RecZoomScale;
        var backdrop = backdropOverride ?? BeautifyPresetInfo.ParseBackdrop(settings.Data.RecBackdropPreset);
        var segments = engine.BuildSegments(clicks, zoomScale, duration);

        var outDir = Path.Combine(settings.SettingsDirectory, "Recordings");
        Directory.CreateDirectory(outDir);
        var stamp = DateTime.Now.ToString("yyyyMMdd_HHmmss");
        var tempFramesDir = Path.Combine(Path.GetTempPath(), $"lucidshot_rec_{Guid.NewGuid():N}");
        Directory.CreateDirectory(tempFramesDir);

        RgbaImage? poster = null;
        int outW = 1280;
        int outH = 720;

        try
        {
            for (int i = 0; i < rawFrames.Count; i++)
            {
                var (src, t) = rawFrames[i];
                var state = engine.Evaluate(t, segments, cursorSamples, clicks, autoZoom);
                var cropped = CropZoomed(src, state.NormalizedViewport);
                var styled = BeautifyEngine.Render(cropped, new BeautifyOptions(
                    Background: backdrop,
                    Padding: Math.Clamp(settings.Data.RecPadding * 0.65, 16, 64),
                    CornerRadius: settings.Data.RecCornerRadius,
                    ShadowStrength: 0.55,
                    Aspect: BeautifyAspectPreset.Ratio16x9,
                    ShowWindowBar: false));

                // Ensure even dimensions for H.264
                int targetW = Math.Min(1280, styled.Width) & ~1;
                int targetH = Math.Min(720, styled.Height) & ~1;
                targetW = Math.Max(320, targetW);
                targetH = Math.Max(180, targetH);
                var finalFrame = styled.ResizeBilinear(targetW, targetH);
                outW = targetW;
                outH = targetH;

                if (i == rawFrames.Count / 2 || poster is null) poster = finalFrame;
                var framePath = Path.Combine(tempFramesDir, $"f_{i:00000}.png");
                await File.WriteAllBytesAsync(framePath, finalFrame.ToPngBytes());
            }

            string ext = asGif ? "gif" : "mp4";
            string outPath = Path.Combine(outDir, $"LucidShot_{stamp}.{ext}");
            var inputPattern = Path.Combine(tempFramesDir, "f_%05d.png");

            bool ok;
            if (asGif)
            {
                ok = await TTSNarrationClient.RunFfmpegAsync([
                    "-y", "-framerate", fps.ToString(), "-i", inputPattern,
                    "-vf", "scale=960:-1:flags=lanczos,split[s0][s1];[s0]palettegen=max_colors=192[p];[s1][p]paletteuse",
                    "-loop", "0", outPath
                ]);
            }
            else
            {
                ok = await TTSNarrationClient.RunFfmpegAsync([
                    "-y", "-framerate", fps.ToString(), "-i", inputPattern,
                    "-c:v", "libx264", "-pix_fmt", "yuv420p", "-movflags", "+faststart", outPath
                ]);
            }

            if (!ok || !File.Exists(outPath))
            {
                // Graceful fallback: save poster PNG if ffmpeg is not installed
                outPath = Path.Combine(outDir, $"LucidShot_{stamp}_poster.png");
                await File.WriteAllBytesAsync(outPath, (poster ?? rawFrames[0].Frame).ToPngBytes());
                ext = "png";
            }

            long size = File.Exists(outPath) ? new FileInfo(outPath).Length : 0;
            return new RecordedSessionResult(
                outPath, ext, outW, outH, fps, duration, size,
                poster ?? rawFrames[0].Frame,
                rawFrames.ToList(),
                cursorSamples.ToList(),
                clicks.ToList());
        }
        finally
        {
            try { if (Directory.Exists(tempFramesDir)) Directory.Delete(tempFramesDir, true); } catch { }
        }
    }

    private static RgbaImage CropZoomed(RgbaImage src, NormRect vp)
    {
        int x0 = Math.Clamp((int)Math.Round(vp.X * src.Width), 0, Math.Max(0, src.Width - 2));
        int y0 = Math.Clamp((int)Math.Round(vp.Y * src.Height), 0, Math.Max(0, src.Height - 2));
        int cw = Math.Clamp((int)Math.Round(vp.Width * src.Width), 2, src.Width - x0);
        int ch = Math.Clamp((int)Math.Round(vp.Height * src.Height), 2, src.Height - y0);

        if (x0 == 0 && y0 == 0 && cw == src.Width && ch == src.Height) return src;
        var cropped = new RgbaImage(cw, ch);
        for (int y = 0; y < ch; y++)
        {
            Buffer.BlockCopy(src.Pixels, ((y0 + y) * src.Width + x0) * 4, cropped.Pixels, y * cw * 4, cw * 4);
        }
        return cropped.ResizeBilinear(src.Width, src.Height);
    }
}
