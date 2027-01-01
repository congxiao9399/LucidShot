using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Reflection;
using System.Windows;
using System.Windows.Interop;
using LucidShot.Core;
using LucidShot.Windows.Native;
using LucidShot.Windows.UI;
using WinForms = System.Windows.Forms;

namespace LucidShot.Windows.Tray;

/// <summary>
/// Windows System Tray controller, customizable global hotkey host,
/// 10-language live menu switcher, update checker, and full feature coordinator.
/// </summary>
public sealed class TrayAppController : IDisposable
{
    private const int HotkeyCaptureId = 9001;
    private const int HotkeyRecordId = 9002;
    private const int HotkeyExitGhostId = 9003;

    private readonly WinForms.NotifyIcon _trayIcon;
    private readonly Window _hotkeyHost;
    private readonly IntPtr _hostHandle;
    private HwndSource? _hwndSource;
    private SettingsWindow? _settingsWindow;
    private readonly ScreenRecorderService _recorder = new();
    private bool _overlayOpen;

    public TrayAppController()
    {
        _trayIcon = new WinForms.NotifyIcon
        {
            Text = "LucidShot",
            Visible = true,
            Icon = LoadTrayIcon()
        };
        _trayIcon.DoubleClick += (_, _) => System.Windows.Application.Current.Dispatcher.Invoke(() => OpenSettings());

        _hotkeyHost = new Window
        {
            Width = 0,
            Height = 0,
            WindowStyle = WindowStyle.None,
            ShowInTaskbar = false,
            ShowActivated = false,
            Visibility = Visibility.Hidden
        };
        var helper = new WindowInteropHelper(_hotkeyHost);
        _hostHandle = helper.EnsureHandle();
        _hwndSource = HwndSource.FromHwnd(_hostHandle);
        _hwndSource?.AddHook(WndProc);

        RegisterGlobalHotkeys();
        RebuildTrayMenu();
        L10n.LanguageChanged += _ => System.Windows.Application.Current.Dispatcher.Invoke(RebuildTrayMenu);
        AppSettingsStore.Shared.Changed += () => System.Windows.Application.Current.Dispatcher.Invoke(() =>
        {
            RegisterGlobalHotkeys();
            RebuildTrayMenu();
        });
    }

    public void RegisterGlobalHotkeys()
    {
        if (_hostHandle == IntPtr.Zero) return;
        Win32Interop.UnregisterHotKey(_hostHandle, HotkeyCaptureId);
        Win32Interop.UnregisterHotKey(_hostHandle, HotkeyRecordId);
        Win32Interop.UnregisterHotKey(_hostHandle, HotkeyExitGhostId);

        var conflicts = new List<string>();
        bool capOk;
        if (Win32Interop.ParseHotkey(AppSettingsStore.Shared.Data.CaptureHotkey, out var capMods, out var capVk))
        {
            capOk = Win32Interop.RegisterHotKey(_hostHandle, HotkeyCaptureId, capMods, capVk);
        }
        else
        {
            capOk = Win32Interop.RegisterHotKey(_hostHandle, HotkeyCaptureId, Win32Interop.MOD_ALT | Win32Interop.MOD_NOREPEAT, (uint)WinForms.Keys.A);
        }
        if (!capOk) conflicts.Add(AppSettingsStore.Shared.Data.CaptureHotkey);

        bool recOk;
        if (Win32Interop.ParseHotkey(AppSettingsStore.Shared.Data.RecordHotkey, out var recMods, out var recVk))
        {
            recOk = Win32Interop.RegisterHotKey(_hostHandle, HotkeyRecordId, recMods, recVk);
        }
        else
        {
            recOk = Win32Interop.RegisterHotKey(_hostHandle, HotkeyRecordId, Win32Interop.MOD_ALT | Win32Interop.MOD_SHIFT | Win32Interop.MOD_NOREPEAT, (uint)WinForms.Keys.R);
        }
        if (!recOk) conflicts.Add(AppSettingsStore.Shared.Data.RecordHotkey);

        Win32Interop.RegisterHotKey(_hostHandle, HotkeyExitGhostId, Win32Interop.MOD_ALT | Win32Interop.MOD_SHIFT | Win32Interop.MOD_NOREPEAT, (uint)WinForms.Keys.X);

        if (conflicts.Count > 0)
        {
            var keys = string.Join(", ", conflicts);
            _trayIcon.ShowBalloonTip(
                4500,
                L10n.Tr("Shortcut Conflict Detected"),
                L10n.Tr("{keys} is already used by another app. Rebind it in Settings → General.", new Dictionary<string, string> { ["keys"] = keys }),
                WinForms.ToolTipIcon.Warning);
        }
    }

    private IntPtr WndProc(IntPtr hwnd, int msg, IntPtr wParam, IntPtr lParam, ref bool handled)
    {
        if (msg == Win32Interop.WM_HOTKEY)
        {
            int id = wParam.ToInt32();
            if (id == HotkeyCaptureId) { StartCapture(0); handled = true; }
            else if (id == HotkeyRecordId) { StartRecordingRegion(Win32Interop.GetVirtualScreenBounds(), asGif: false); handled = true; }
            else if (id == HotkeyExitGhostId) { PinWindow.ExitAllGhostModes(); handled = true; }
        }
        return IntPtr.Zero;
    }

    private void RebuildTrayMenu()
    {
        var oldMenu = _trayIcon.ContextMenuStrip;
        var menu = new WinForms.ContextMenuStrip();
        menu.Items.Add($"{L10n.Tr("Start Capture")}  ({AppSettingsStore.Shared.Data.CaptureHotkey})", null, (_, _) => StartCapture(0));
        menu.Items.Add(L10n.Tr("3s Delay"), null, (_, _) => StartCapture(3));
        menu.Items.Add(L10n.Tr("5s Delay"), null, (_, _) => StartCapture(5));
        menu.Items.Add(new WinForms.ToolStripSeparator());
        menu.Items.Add($"{L10n.Tr("Auto-Zoom Screen Recording")}  ({AppSettingsStore.Shared.Data.RecordHotkey})", null, (_, _) => StartRecordingRegion(Win32Interop.GetVirtualScreenBounds(), asGif: false));
        menu.Items.Add(L10n.Tr("Pin Clipboard Image"), null, (_, _) =>
        {
            var clip = Win32Interop.GetClipboardRgbaImage();
            if (clip is not null) ShowPin(clip);
        });

        var entries = HistoryStore.Shared.Entries;
        string histLabel = entries.Count > 0
            ? L10n.Tr("Screenshot History & Search ({count})", new Dictionary<string, string> { ["count"] = entries.Count.ToString() })
            : L10n.Tr("Screenshot History & Search");
        menu.Items.Add(histLabel, null, (_, _) => OpenSettings(SettingsSection.History));

        if (entries.Count > 0)
        {
            var recentMenu = new WinForms.ToolStripMenuItem(
                L10n.Tr("Recent Captures ({count})", new Dictionary<string, string> { ["count"] = Math.Min(8, entries.Count).ToString() }));
            foreach (var entry in entries.Take(8))
            {
                var capturedEntry = entry;
                var imgPath = HistoryStore.Shared.ResolveImagePath(capturedEntry);
                if (!File.Exists(imgPath)) continue;
                var sub = new WinForms.ToolStripMenuItem($"{capturedEntry.Timestamp.ToLocalTime():HH:mm:ss} · {capturedEntry.SourceLabel}");
                sub.DropDownItems.Add(L10n.Tr("Pin"), null, (_, _) => OpenHistoryImage(imgPath, ShowPin));
                sub.DropDownItems.Add(L10n.Tr("Beautify Screenshot"), null, (_, _) => OpenHistoryImage(imgPath, ShowBeautify));
                sub.DropDownItems.Add(L10n.Tr("Auto-Redact Sensitive Info"), null, (_, _) => OpenHistoryImage(imgPath, ShowRedact));
                sub.DropDownItems.Add(L10n.Tr("OCR Text & QR Scan"), null, (_, _) => OpenHistoryImage(imgPath, img => new OcrResultWindow(img, ShowTranslate, ShowAiVision).Show()));
                sub.DropDownItems.Add(L10n.Tr("Extract Table (Excel / CSV)"), null, (_, _) => OpenHistoryImage(imgPath, ShowTable));
                sub.DropDownItems.Add(L10n.Tr("Copy Image"), null, (_, _) => OpenHistoryImage(imgPath, Win32Interop.CopyRgbaToClipboard));
                recentMenu.DropDownItems.Add(sub);
            }
            if (recentMenu.DropDownItems.Count > 0)
            {
                menu.Items.Add(recentMenu);
            }
        }

        menu.Items.Add(new WinForms.ToolStripSeparator());

        var langMenu = new WinForms.ToolStripMenuItem(L10n.Tr("Language"));
        foreach (var lang in AppLanguageExtensions.AllLanguages)
        {
            var captured = lang;
            var item = new WinForms.ToolStripMenuItem(lang.NativeName())
            {
                Checked = lang == AppSettingsStore.Shared.AppLanguage
            };
            item.Click += (_, _) => AppSettingsStore.Shared.AppLanguage = captured;
            langMenu.DropDownItems.Add(item);
        }
        menu.Items.Add(langMenu);
        menu.Items.Add(L10n.Tr("Check for Updates…"), null, async (_, _) => await CheckForUpdatesAsync());
        menu.Items.Add(L10n.Tr("Settings"), null, (_, _) => OpenSettings());
        menu.Items.Add(new WinForms.ToolStripSeparator());
        menu.Items.Add(L10n.Tr("Quit LucidShot"), null, (_, _) =>
        {
            Dispose();
            System.Windows.Application.Current.Shutdown();
        });

        _trayIcon.ContextMenuStrip = menu;
        oldMenu?.Dispose();
    }

    private void OpenHistoryImage(string path, Action<RgbaImage> action)
    {
        try
        {
            if (!File.Exists(path)) return;
            var img = Win32Interop.LoadRgbaFromFile(path);
            action(img);
        }
        catch (Exception ex)
        {
            _trayIcon.ShowBalloonTip(2800, "LucidShot", ex.Message, WinForms.ToolTipIcon.Warning);
        }
    }

    private async Task CheckForUpdatesAsync()
    {
        try
        {
            var ver = Assembly.GetExecutingAssembly().GetName().Version;
            var current = ver is not null ? $"{ver.Major}.{ver.Minor}.{ver.Build}" : "1.3.1";
            var res = await UpdateChecker.CheckLatestAsync(current);
            if (res.IsUpdateAvailable)
            {
                var answer = System.Windows.MessageBox.Show(
                    $"{L10n.Tr("New Version Available: v{version}", new Dictionary<string, string> { ["version"] = res.LatestVersion })}\n\n" +
                    L10n.Tr("You are running v{current}. Click to open the release page.", new Dictionary<string, string> { ["current"] = res.CurrentVersion }),
                    "LucidShot",
                    MessageBoxButton.YesNo,
                    MessageBoxImage.Information);
                if (answer == MessageBoxResult.Yes)
                {
                    Process.Start(new ProcessStartInfo(res.ReleaseUrl) { UseShellExecute = true });
                }
            }
            else
            {
                _trayIcon.ShowBalloonTip(
                    2800,
                    L10n.Tr("You're Up to Date"),
                    L10n.Tr("LucidShot v{version} is the latest release.", new Dictionary<string, string> { ["version"] = res.CurrentVersion }),
                    WinForms.ToolTipIcon.Info);
            }
        }
        catch (Exception ex)
        {
            _trayIcon.ShowBalloonTip(3000, L10n.Tr("Update Check Failed"), ex.Message, WinForms.ToolTipIcon.Warning);
        }
    }

    public void OpenSettings(SettingsSection tab = SettingsSection.General)
    {
        if (_settingsWindow is null || !_settingsWindow.IsLoaded)
        {
            _settingsWindow = new SettingsWindow(
                StartCapture,
                () => StartRecordingRegion(Win32Interop.GetVirtualScreenBounds(), asGif: false),
                ShowPin,
                ShowBeautify,
                tab);
            _settingsWindow.Show();
        }
        else
        {
            _settingsWindow.SelectSection(tab);
            _settingsWindow.Show();
            _settingsWindow.Activate();
        }
    }

    public async void StartCapture(int delaySeconds)
    {
        try
        {
            if (_overlayOpen) return;
            if (delaySeconds > 0)
            {
                await Task.Delay(delaySeconds * 1000);
            }

            _overlayOpen = true;
            var overlay = new CaptureOverlayWindow(completion =>
            {
                _overlayOpen = false;
                HandleCaptureCompletion(completion);
            });
            overlay.Closed += (_, _) => _overlayOpen = false;
            overlay.Show();
            overlay.Activate();
        }
        catch (Exception ex)
        {
            _overlayOpen = false;
            _trayIcon.ShowBalloonTip(3200, "LucidShot", ex.Message, WinForms.ToolTipIcon.Error);
        }
    }

    private async void HandleCaptureCompletion(CaptureCompletion c)
    {
        try
        {
            switch (c.Action)
            {
                case "copy":
                    Win32Interop.CopyRgbaToClipboard(c.Image);
                    HistoryStore.Shared.AddCapture(c.Image.ToPngBytes(), c.Image.Width, c.Image.Height, L10n.Tr("Copy"));
                    RebuildTrayMenu();
                    break;
                case "save":
                    SaveImageLocal(c.Image);
                    RebuildTrayMenu();
                    break;
                case "drive":
                    SaveImageDrive(c.Image);
                    RebuildTrayMenu();
                    break;
                case "pin":
                    ShowPin(c.Image);
                    break;
                case "beautify":
                    ShowBeautify(c.Image);
                    break;
                case "redact":
                    ShowRedact(c.Image);
                    break;
                case "scroll":
                    await RunScrollCaptureAsync(c.ScreenRegion, c.Image);
                    RebuildTrayMenu();
                    break;
                case "ocr":
                    new OcrResultWindow(c.Image, ShowTranslate, ShowAiVision).Show();
                    break;
                case "table":
                    ShowTable(c.Image);
                    break;
                case "translate":
                    ShowTranslate(c.Image);
                    break;
                case "ai":
                    ShowAiVision(c.Image);
                    break;
                case "record_mp4":
                    StartRecordingRegion(c.ScreenRegion, asGif: false);
                    break;
                case "record_gif":
                    StartRecordingRegion(c.ScreenRegion, asGif: true);
                    break;
            }
        }
        catch (Exception ex)
        {
            _trayIcon.ShowBalloonTip(3200, "LucidShot", ex.Message, WinForms.ToolTipIcon.Error);
        }
    }

    private async Task RunScrollCaptureAsync(Rectangle region, RgbaImage initial)
    {
        using var cts = new CancellationTokenSource();
        var hud = new ScrollCaptureHudWindow(() => cts.Cancel());
        hud.Show();
        RgbaImage stitched;
        try
        {
            stitched = await ScrollCaptureService.CaptureScrollingAsync(
                region,
                initial,
                maxSteps: 18,
                onProgress: count => hud.UpdateFrameCount(count),
                ct: cts.Token);
        }
        finally
        {
            hud.Close();
        }
        Win32Interop.CopyRgbaToClipboard(stitched);
        HistoryStore.Shared.AddCapture(stitched.ToPngBytes(), stitched.Width, stitched.Height, L10n.Tr("Scroll"));
        ShowPin(stitched);
    }

    public void ShowPin(RgbaImage image)
    {
        new PinWindow(
            image,
            ShowBeautify,
            img => new OcrResultWindow(img, ShowTranslate, ShowAiVision).Show(),
            ShowTranslate,
            ShowAiVision,
            SaveImageDrive,
            SaveImageLocal,
            ShowRedact,
            ShowTable).Show();
    }

    public void ShowBeautify(RgbaImage image)
    {
        new BeautifyWindow(image, ShowPin, SaveImageDrive, SaveImageLocal).Show();
    }

    public void ShowRedact(RgbaImage image)
    {
        new PrivacyRedactWindow(image, ShowPin, ShowBeautify, SaveImageDrive, SaveImageLocal).Show();
    }

    public void ShowTable(RgbaImage image)
    {
        new SmartTableWindow(image).Show();
    }

    public void ShowTranslate(RgbaImage image)
    {
        new TranslationWindow(image, ShowAiVision).Show();
    }

    public void ShowAiVision(RgbaImage image)
    {
        new AiVisionWindow(image).Show();
    }

    public void SaveImageLocal(RgbaImage image)
    {
        Directory.CreateDirectory(AppSettingsStore.Shared.Data.LocalSaveFolder);
        var dlg = new Microsoft.Win32.SaveFileDialog
        {
            InitialDirectory = AppSettingsStore.Shared.Data.LocalSaveFolder,
            FileName = $"LucidShot_{DateTime.Now:yyyyMMdd_HHmmss}.png",
            Filter = "PNG Image (*.png)|*.png"
        };
        if (dlg.ShowDialog() == true)
        {
            var png = image.ToPngBytes();
            File.WriteAllBytes(dlg.FileName, png);
            HistoryStore.Shared.AddCapture(png, image.Width, image.Height, L10n.Tr("Save Local"), savedPath: dlg.FileName);
        }
    }

    public void SaveImageDrive(RgbaImage image)
    {
        try
        {
            var png = image.ToPngBytes();
            var saved = GoogleDriveLocator.SavePngToDrive(png, AppSettingsStore.Shared);
            if (AppSettingsStore.Shared.Data.GoogleDriveCopyToClipboardToo)
            {
                Win32Interop.CopyRgbaToClipboard(image);
            }
            HistoryStore.Shared.AddCapture(png, image.Width, image.Height, "Google Drive", savedPath: saved);
            _trayIcon.ShowBalloonTip(2500, "LucidShot", $"Saved to Google Drive:\n{Path.GetFileName(saved)}", WinForms.ToolTipIcon.Info);
        }
        catch (Exception ex)
        {
            System.Windows.MessageBox.Show(ex.Message, "LucidShot · Google Drive", MessageBoxButton.OK, MessageBoxImage.Warning);
        }
    }

    public void StartRecordingRegion(Rectangle region, bool asGif)
    {
        if (_recorder.IsRecording) return;
        _recorder.Start(region, fps: asGif ? 12 : 18);
        var hud = new RecordingHudWindow(_recorder, async () =>
        {
            try
            {
                var res = await _recorder.StopAndComposeAsync(AppSettingsStore.Shared, asGif);
                if (res is not null)
                {
                    new RecordingStudioWindow(res).Show();
                }
            }
            catch (Exception ex)
            {
                _trayIcon.ShowBalloonTip(3200, "LucidShot", ex.Message, WinForms.ToolTipIcon.Error);
            }
        });
        hud.Show();
    }

    private static Icon LoadTrayIcon()
    {
        try
        {
            var icoPath = Path.Combine(AppContext.BaseDirectory, "Assets", "LucidShot.ico");
            if (File.Exists(icoPath)) return new Icon(icoPath);
        }
        catch { }
        return SystemIcons.Application;
    }

    public void Dispose()
    {
        try
        {
            if (_hostHandle != IntPtr.Zero)
            {
                Win32Interop.UnregisterHotKey(_hostHandle, HotkeyCaptureId);
                Win32Interop.UnregisterHotKey(_hostHandle, HotkeyRecordId);
                Win32Interop.UnregisterHotKey(_hostHandle, HotkeyExitGhostId);
            }
            _hwndSource?.Dispose();
            _trayIcon.Visible = false;
            _trayIcon.Dispose();
        }
        catch { }
    }
}
