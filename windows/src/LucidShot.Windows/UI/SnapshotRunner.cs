using System.IO;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using LucidShot.Core;
using LucidShot.Windows.Native;

namespace LucidShot.Windows.UI;

/// <summary>
/// Headless WPF snapshot renderer (`LucidShot.exe --snapshot <dir>`) used by Windows CI
/// to verify live UI rendering and capture real Windows screenshots.
/// </summary>
public static class SnapshotRunner
{
    public static void RunAndExit(string outDir)
    {
        Directory.CreateDirectory(outDir);
        L10n.SetLanguage(AppLanguage.En);

        // 1. Settings (Light & Dark) — build fresh visual trees (never re-parent attached controls)
        var settingsLightWin = new SettingsWindow(_ => { }, () => { }, _ => { }, _ => { }, SettingsSection.General, forceDark: false);
        RenderWindowContent(settingsLightWin, 940, 660, Path.Combine(outDir, "windows-settings-light.png"));

        var settingsDarkWin = new SettingsWindow(_ => { }, () => { }, _ => { }, _ => { }, SettingsSection.General, forceDark: true);
        RenderWindowContent(settingsDarkWin, 940, 660, Path.Combine(outDir, "windows-settings-dark.png"));

        // 2. Beautify Studio wrapping the real rendered Windows Settings screenshot
        var settingsShot = LoadPngRgba(Path.Combine(outDir, "windows-settings-light.png")) ?? RgbaImage.CreateSolid(900, 600, 245, 247, 251);
        var beautifyWin = new BeautifyWindow(settingsShot, _ => { }, _ => { }, _ => { }, forceDark: false, initialWatermark: "LucidShot · v1.3");
        RenderWindowContent(beautifyWin, 960, 660, Path.Combine(outDir, "windows-beautify-studio.png"));

        // 3. Auto-Zoom Recording Studio
        var poster = BeautifyEngine.Render(settingsShot.ResizeBilinear(640, 440), new BeautifyOptions(BeautifyBackgroundPreset.GlacierFrost, 36, 14, 0.6));
        var demoResult = new RecordedSessionResult(
            OutputPath: Path.Combine(outDir, "demo.mp4"),
            Format: "mp4",
            Width: 1280,
            Height: 720,
            Fps: 30,
            DurationSeconds: 2.6,
            FileSizeBytes: 184_320,
            PosterFrame: poster,
            RawFrames: [],
            CursorSamples: [],
            Clicks: []);
        var recWin = new RecordingStudioWindow(demoResult, forceDark: false);
        RenderWindowContent(recWin, 1040, 760, Path.Combine(outDir, "windows-recording-studio.png"));
    }

    private static void RenderWindowContent(Window window, int width, int height, string filePath)
    {
        if (window.Content is not UIElement element)
        {
            throw new InvalidOperationException($"Window {window.GetType().Name} has no UIElement content.");
        }
        // Detach from unshown Window so WPF renders the element cleanly offscreen without double-parenting
        window.Content = null;

        var size = new System.Windows.Size(width, height);
        element.Measure(size);
        element.Arrange(new Rect(size));
        element.UpdateLayout();

        var rtb = new RenderTargetBitmap(width, height, 96, 96, PixelFormats.Pbgra32);
        rtb.Render(element);
        File.WriteAllBytes(filePath, Win32Interop.BitmapSourceToPng(rtb));
    }

    private static RgbaImage? LoadPngRgba(string path)
    {
        try
        {
            if (!File.Exists(path)) return null;
            var bi = new BitmapImage();
            bi.BeginInit();
            bi.CacheOption = BitmapCacheOption.OnLoad;
            bi.UriSource = new Uri(Path.GetFullPath(path));
            bi.EndInit();
            bi.Freeze();
            return Win32Interop.BitmapSourceToRgba(bi);
        }
        catch { return null; }
    }
}
