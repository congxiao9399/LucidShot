using System.Diagnostics;
using System.Drawing;
using System.Globalization;
using System.IO;
using System.Runtime.InteropServices.WindowsRuntime;
using System.Text;
using LucidShot.Core;
using Windows.Globalization;
using Windows.Graphics.Imaging;
using Windows.Media.Ocr;

namespace LucidShot.Windows.Native;

public sealed record WindowsOcrOutput(
    string Text,
    long ElapsedMs,
    string EngineNote,
    IReadOnlyList<OcrWordBox> Boxes);

/// <summary>
/// Built-in zero-dependency Windows 10/11 offline OCR engine (Windows.Media.Ocr.OcrEngine)
/// with word-level bounding boxes for Smart Table Extraction & Smart PII Auto-Redact.
/// Gracefully falls back to local Tesseract CLI or configured AI Vision if needed.
/// </summary>
public static class WindowsOcrService
{
    public static async Task<WindowsOcrOutput> RecognizeAsync(RgbaImage image, AppSettingsStore settings, CancellationToken ct = default)
    {
        var sw = Stopwatch.StartNew();

        // 1. Primary: Built-in zero-dependency Windows 10/11 WinRT Offline OCR (returns word-level boxes!)
        try
        {
            var nativeRes = await TryWinRtOcrAsync(image);
            if (nativeRes is not null && (!string.IsNullOrWhiteSpace(nativeRes.Value.Text) || nativeRes.Value.Boxes.Count > 0))
            {
                sw.Stop();
                return new WindowsOcrOutput(
                    nativeRes.Value.Text,
                    sw.ElapsedMilliseconds,
                    L10n.Tr("Windows Native Offline OCR"),
                    nativeRes.Value.Boxes);
            }
        }
        catch
        {
            // Fall through cleanly if running on an unsupported edition or missing language pack
        }

        var png = image.ToPngBytes();

        // 2. Fallback: Local offline Tesseract CLI if installed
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
                        return new WindowsOcrOutput(text.Trim(), sw.ElapsedMilliseconds, "Tesseract Offline OCR", []);
                    }
                }
            }
            catch { }
            finally
            {
                try { if (File.Exists(tmpPng)) File.Delete(tmpPng); } catch { }
            }
        }

        // 3. Fallback: Configured AI Vision model for high-accuracy multilingual OCR
        if (settings.IsAiConfigured)
        {
            var ai = new AIVisionClient();
            var sb = new StringBuilder();
            await ai.StreamChatAsync(
                settings,
                png,
                [new AiChatMessage("user", "Extract all visible text from this screenshot verbatim, preserving layout and line breaks. Output only the extracted text.")],
                chunk => sb.Append(chunk),
                null,
                ct);
            sw.Stop();
            return new WindowsOcrOutput(sb.ToString().Trim(), sw.ElapsedMilliseconds, settings.Data.AiModel, []);
        }

        sw.Stop();
        return new WindowsOcrOutput(
            "",
            sw.ElapsedMilliseconds,
            L10n.Tr("API Key is not configured. Please enter your DeepSeek, Gemini, OpenAI, or compatible API Key."),
            []);
    }

    private static async Task<(string Text, List<OcrWordBox> Boxes)?> TryWinRtOcrAsync(RgbaImage image)
    {
        OcrEngine? engine = OcrEngine.TryCreateFromUserProfileLanguages();
        if (engine is null)
        {
            try
            {
                engine = OcrEngine.TryCreateFromLanguage(new Language("en"));
            }
            catch
            {
                engine = null;
            }
        }
        if (engine is null && OcrEngine.AvailableRecognizerLanguages.Count > 0)
        {
            engine = OcrEngine.TryCreateFromLanguage(OcrEngine.AvailableRecognizerLanguages[0]);
        }
        if (engine is null) return null;

        int w = image.Width;
        int h = image.Height;
        var bgra = new byte[w * h * 4];
        var src = image.Pixels;
        for (int i = 0; i < src.Length; i += 4)
        {
            bgra[i] = src[i + 2];     // B
            bgra[i + 1] = src[i + 1]; // G
            bgra[i + 2] = src[i];     // R
            bgra[i + 3] = src[i + 3]; // A
        }

        using var softwareBitmap = SoftwareBitmap.CreateCopyFromBuffer(
            bgra.AsBuffer(),
            BitmapPixelFormat.Bgra8,
            w,
            h,
            BitmapAlphaMode.Premultiplied);

        var ocrResult = await engine.RecognizeAsync(softwareBitmap);
        var lines = new List<string>();
        var boxes = new List<OcrWordBox>();

        double invW = 1.0 / Math.Max(1, w);
        double invH = 1.0 / Math.Max(1, h);

        foreach (var line in ocrResult.Lines)
        {
            lines.Add(line.Text);
            if (line.Words.Count == 0) continue;

            // Emit line-level span for multi-token PII matches (e.g. "+1 (415) 555-0194") AND individual word boxes for table reconstruction
            double minX = double.MaxValue, minY = double.MaxValue, maxX = 0, maxY = 0;
            foreach (var word in line.Words)
            {
                var r = word.BoundingRect;
                minX = Math.Min(minX, r.X);
                minY = Math.Min(minY, r.Y);
                maxX = Math.Max(maxX, r.X + r.Width);
                maxY = Math.Max(maxY, r.Y + r.Height);
                boxes.Add(new OcrWordBox(
                    word.Text,
                    Math.Clamp(r.X * invW, 0, 1),
                    Math.Clamp(r.Y * invH, 0, 1),
                    Math.Clamp(r.Width * invW, 0, 1),
                    Math.Clamp(r.Height * invH, 0, 1)));
            }

            // If line has spaces/punctuation that split a phone/card across multiple WinRT words, also check line box for PII
            if (line.Words.Count > 1 && maxX > minX && maxY > minY)
            {
                var lineMatches = SensitiveInfoDetector.DetectMatches(line.Text);
                if (lineMatches.Count > 0)
                {
                    boxes.Add(new OcrWordBox(
                        line.Text,
                        Math.Clamp(minX * invW, 0, 1),
                        Math.Clamp(minY * invH, 0, 1),
                        Math.Clamp((maxX - minX) * invW, 0, 1),
                        Math.Clamp((maxY - minY) * invH, 0, 1)));
                }
            }
        }

        return (string.Join(Environment.NewLine, lines).Trim(), boxes);
    }
}

/// <summary>
/// Scrolling long-screenshot capture service on Windows powered by Win32 wheel scroll + ScrollStitcher.
/// </summary>
public static class ScrollCaptureService
{
    public static async Task<RgbaImage> CaptureScrollingAsync(
        Rectangle region,
        RgbaImage initialFrame,
        int maxSteps = 18,
        Action<int>? onProgress = null,
        CancellationToken ct = default)
    {
        var frames = new List<RgbaImage> { initialFrame };
        var previous = initialFrame;
        onProgress?.Invoke(frames.Count);

        // Move cursor to center of capture region so wheel events scroll the intended pane
        int cx = region.Left + Math.Max(1, region.Width / 2);
        int cy = region.Top + Math.Max(1, region.Height / 2);
        Win32Interop.SetCursorPos(cx, cy);
        try { await Task.Delay(80, ct); } catch { return initialFrame; }

        for (int step = 0; step < maxSteps && !ct.IsCancellationRequested; step++)
        {
            Win32Interop.SetCursorPos(cx, cy);
            Win32Interop.SendMouseWheelScroll(-420);
            try { await Task.Delay(260, ct); } catch { break; }

            var next = Win32Interop.CaptureScreenRegion(region);
            int overlap = ScrollStitcher.DetectVerticalOverlap(previous, next);
            // If nearly identical (>94% overlap), we reached the bottom of the scrollable view
            if (overlap >= (int)(next.Height * 0.94))
            {
                break;
            }
            frames.Add(next);
            previous = next;
            onProgress?.Invoke(frames.Count);
        }

        return ScrollStitcher.StitchVertical(frames);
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
/// Supports Trim Start/End and Playback Speed (0.75x - 2.0x) on re-render.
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
        double? zoomScaleOverride = null,
        double trimStartSeconds = 0.0,
        double? trimEndSeconds = null,
        double playbackSpeed = 1.0)
    {
        var engine = new ZoomTrajectoryEngine();
        bool autoZoom = autoZoomOverride ?? settings.Data.RecAutoZoomEnabled;
        double zoomScale = zoomScaleOverride ?? settings.Data.RecZoomScale;
        var backdrop = backdropOverride ?? BeautifyPresetInfo.ParseBackdrop(settings.Data.RecBackdropPreset);
        var segments = engine.BuildSegments(clicks, zoomScale, duration);

        double trimStart = Math.Clamp(trimStartSeconds, 0.0, Math.Max(0.0, duration - 0.25));
        double trimEnd = trimEndSeconds.HasValue
            ? Math.Clamp(trimEndSeconds.Value, trimStart + 0.25, duration)
            : duration;
        double speed = Math.Clamp(playbackSpeed, 0.5, 3.0);

        var filtered = rawFrames.Where(f => f.Time >= trimStart - 0.001 && f.Time <= trimEnd + 0.001).ToList();
        if (filtered.Count == 0) filtered = rawFrames.ToList();
        double outDuration = Math.Max(0.25, (trimEnd - trimStart) / speed);
        double effectiveFps = Math.Clamp(fps * speed, 6.0, 60.0);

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
            for (int i = 0; i < filtered.Count; i++)
            {
                var (src, t) = filtered[i];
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

                if (i == filtered.Count / 2 || poster is null) poster = finalFrame;
                var framePath = Path.Combine(tempFramesDir, $"f_{i:00000}.png");
                await File.WriteAllBytesAsync(framePath, finalFrame.ToPngBytes());
            }

            string ext = asGif ? "gif" : "mp4";
            string outPath = Path.Combine(outDir, $"LucidShot_{stamp}.{ext}");
            var inputPattern = Path.Combine(tempFramesDir, "f_%05d.png");
            string fpsArg = effectiveFps.ToString("0.##", CultureInfo.InvariantCulture);

            bool ok;
            if (asGif)
            {
                ok = await TTSNarrationClient.RunFfmpegAsync([
                    "-y", "-framerate", fpsArg, "-i", inputPattern,
                    "-vf", "scale=960:-1:flags=lanczos,split[s0][s1];[s0]palettegen=max_colors=192[p];[s1][p]paletteuse",
                    "-loop", "0", outPath
                ]);
            }
            else
            {
                ok = await TTSNarrationClient.RunFfmpegAsync([
                    "-y", "-framerate", fpsArg, "-i", inputPattern,
                    "-c:v", "libx264", "-pix_fmt", "yuv420p", "-movflags", "+faststart", outPath
                ]);
            }

            if (!ok || !File.Exists(outPath))
            {
                // Graceful fallback: save poster PNG if ffmpeg is not installed
                outPath = Path.Combine(outDir, $"LucidShot_{stamp}_poster.png");
                await File.WriteAllBytesAsync(outPath, (poster ?? filtered[0].Frame).ToPngBytes());
                ext = "png";
            }

            long size = File.Exists(outPath) ? new FileInfo(outPath).Length : 0;
            return new RecordedSessionResult(
                outPath, ext, outW, outH, (int)Math.Round(effectiveFps), outDuration, size,
                poster ?? filtered[0].Frame,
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
