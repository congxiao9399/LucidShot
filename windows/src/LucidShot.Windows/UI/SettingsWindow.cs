using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Media;
using LucidShot.Core;
using LucidShot.Windows.Native;
using LucidShot.Windows.Theme;
using Brushes = System.Windows.Media.Brushes;

namespace LucidShot.Windows.UI;

public enum SettingsSection { History, General, AiModels, GoogleDrive, About }

/// <summary>
/// Two-column Obsidian Optical Studio settings & searchable OCR history window for Windows,
/// matching the macOS design language with instant 10-language switching and Arabic RTL support.
/// </summary>
public sealed class SettingsWindow : Window
{
    private readonly Action<int> _onStartCapture;
    private readonly Action _onStartRecording;
    private readonly Action<RgbaImage> _onPin;
    private readonly Action<RgbaImage> _onBeautify;
    private SettingsSection _activeTab = SettingsSection.General;
    private bool? _forceDark;
    private string _historyQuery = "";
    private bool _isRecordingHotkey;
    private string? _updateMessage;
    private string? _updateReleaseUrl;

    public SettingsWindow(
        Action<int> onStartCapture,
        Action onStartRecording,
        Action<RgbaImage> onPin,
        Action<RgbaImage> onBeautify,
        SettingsSection initialTab = SettingsSection.General,
        bool? forceDark = null)
    {
        _onStartCapture = onStartCapture;
        _onStartRecording = onStartRecording;
        _onPin = onPin;
        _onBeautify = onBeautify;
        _activeTab = initialTab;
        _forceDark = forceDark;

        Title = "LucidShot";
        Width = 940;
        Height = 660;
        MinWidth = 800;
        MinHeight = 560;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        Win32Interop.ApplyDarkTitleBar(this, _forceDark);

        PreviewKeyDown += OnSettingsPreviewKeyDown;
        Rebuild();
        L10n.LanguageChanged += OnLanguageOrSettingsChanged;
        AppSettingsStore.Shared.Changed += OnSettingsChanged;
        Closed += (_, _) =>
        {
            L10n.LanguageChanged -= OnLanguageOrSettingsChanged;
            AppSettingsStore.Shared.Changed -= OnSettingsChanged;
        };
    }

    public void SelectSection(SettingsSection tab)
    {
        if (_activeTab != tab)
        {
            _activeTab = tab;
            Rebuild();
        }
    }

    private void OnSettingsPreviewKeyDown(object sender, System.Windows.Input.KeyEventArgs e)
    {
        if (!_isRecordingHotkey) return;
        e.Handled = true;
        var key = e.Key == System.Windows.Input.Key.System ? e.SystemKey : e.Key;
        if (key == System.Windows.Input.Key.Escape)
        {
            _isRecordingHotkey = false;
            Rebuild();
            return;
        }
        if (key is System.Windows.Input.Key.LeftAlt or System.Windows.Input.Key.RightAlt
            or System.Windows.Input.Key.LeftCtrl or System.Windows.Input.Key.RightCtrl
            or System.Windows.Input.Key.LeftShift or System.Windows.Input.Key.RightShift
            or System.Windows.Input.Key.LWin or System.Windows.Input.Key.RWin)
        {
            return;
        }

        var mods = System.Windows.Input.Keyboard.Modifiers;
        var parts = new List<string>();
        if ((mods & System.Windows.Input.ModifierKeys.Control) != 0) parts.Add("Ctrl");
        if ((mods & System.Windows.Input.ModifierKeys.Alt) != 0) parts.Add("Alt");
        if ((mods & System.Windows.Input.ModifierKeys.Shift) != 0) parts.Add("Shift");
        if (parts.Count == 0) return;

        parts.Add(key.ToString().ToUpperInvariant());
        var combo = string.Join("+", parts);
        _isRecordingHotkey = false;
        AppSettingsStore.Shared.Data.CaptureHotkey = combo;
        AppSettingsStore.Shared.Save();
    }

    private void OnLanguageOrSettingsChanged(AppLanguage _) => Dispatcher.Invoke(Rebuild);
    private void OnSettingsChanged() => Dispatcher.Invoke(Rebuild);

    public void Rebuild()
    {
        Title = "LucidShot · " + L10n.Tr("Settings");
        Win32Interop.ApplyDarkTitleBar(this, _forceDark);
        Content = BuildRootElement(_forceDark);
    }

    public UIElement BuildRootElement(bool? forceDark = null)
    {
        var p = StudioTheme.Palette(forceDark);
        var root = new Grid { Background = p.CanvasBg };
        StudioTheme.ApplyDirection(root);
        root.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(228) });
        root.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1) });
        root.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });

        var sidebar = BuildSidebar(p);
        Grid.SetColumn(sidebar, 0);
        root.Children.Add(sidebar);

        var div = new Border { Background = p.Divider };
        Grid.SetColumn(div, 1);
        root.Children.Add(div);

        var detailScroll = new ScrollViewer
        {
            VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
            Padding = new Thickness(26, 22, 26, 22),
            Content = _activeTab switch
            {
                SettingsSection.History => BuildHistoryPane(p),
                SettingsSection.General => BuildGeneralPane(p),
                SettingsSection.AiModels => BuildAiPane(p),
                SettingsSection.GoogleDrive => BuildDrivePane(p),
                _ => BuildAboutPane(p)
            }
        };
        Grid.SetColumn(detailScroll, 2);
        root.Children.Add(detailScroll);
        return root;
    }

    private UIElement BuildSidebar(StudioPalette p)
    {
        var dock = new DockPanel { Background = p.SidebarBg };

        // Bottom version footer
        var version = Assembly.GetExecutingAssembly().GetName().Version;
        var verStr = version is not null ? $"v{version.Major}.{version.Minor}.{version.Build}" : "v1.2.0";
        var modeName = AppSettingsStore.Shared.AppearanceMode switch
        {
            AppAppearanceMode.Dark => L10n.Tr("Obsidian Dark"),
            AppAppearanceMode.System => L10n.Tr("Follow System"),
            _ => L10n.Tr("Light Frost")
        };

        var footerWrap = new StackPanel();
        footerWrap.Children.Add(new Border { Height = 1, Background = p.Divider, Margin = new Thickness(14, 0, 14, 0) });
        var footerRow = new DockPanel { Margin = new Thickness(16, 11, 16, 12) };
        var dot = new Border
        {
            Width = 7, Height = 7, CornerRadius = new CornerRadius(3.5),
            Background = p.Success, VerticalAlignment = VerticalAlignment.Center
        };
        DockPanel.SetDock(dot, Dock.Right);
        footerRow.Children.Add(dot);
        footerRow.Children.Add(new TextBlock
        {
            Text = $"{verStr} · {modeName}",
            FontFamily = StudioTheme.UiFont,
            FontSize = 11,
            Foreground = p.InkMuted
        });
        footerWrap.Children.Add(footerRow);
        DockPanel.SetDock(footerWrap, Dock.Bottom);
        dock.Children.Add(footerWrap);

        // Top brand + primary capture CTA + nav list
        var top = new StackPanel { Margin = new Thickness(14, 22, 14, 12) };

        var brand = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal, Margin = new Thickness(2, 0, 2, 18) };
        brand.Children.Add(new Border
        {
            Width = 30, Height = 30, CornerRadius = new CornerRadius(8), Background = p.Accent,
            Margin = new Thickness(0, 0, 10, 0),
            Child = new TextBlock
            {
                Text = "⌖", Foreground = Brushes.White, FontSize = 16, FontWeight = FontWeights.Bold,
                HorizontalAlignment = System.Windows.HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Center
            }
        });
        var brandTxt = new StackPanel { VerticalAlignment = VerticalAlignment.Center };
        brandTxt.Children.Add(new TextBlock { Text = "LucidShot", FontSize = 15, FontWeight = FontWeights.SemiBold, Foreground = p.InkPrimary });
        brandTxt.Children.Add(new TextBlock { Text = "Windows Visual Studio", FontSize = 11, Foreground = p.InkMuted });
        brand.Children.Add(brandTxt);
        top.Children.Add(brand);

        // Start Capture primary CTA
        var capInner = new DockPanel();
        var hkPill = new Border
        {
            Background = new SolidColorBrush(System.Windows.Media.Color.FromArgb(48, 255, 255, 255)),
            CornerRadius = new CornerRadius(4),
            Padding = new Thickness(6, 2, 6, 2),
            Child = new TextBlock { Text = AppSettingsStore.Shared.Data.CaptureHotkey, Foreground = Brushes.White, FontFamily = StudioTheme.MonoFont, FontSize = 10.5 }
        };
        DockPanel.SetDock(hkPill, Dock.Right);
        capInner.Children.Add(hkPill);
        capInner.Children.Add(new TextBlock
        {
            Text = L10n.Tr("Start Capture"),
            Foreground = Brushes.White,
            FontWeight = FontWeights.SemiBold,
            FontSize = 12.5,
            VerticalAlignment = VerticalAlignment.Center
        });
        var capBtn = new System.Windows.Controls.Button
        {
            Background = p.Accent,
            BorderThickness = new Thickness(0),
            Padding = new Thickness(12, 9, 10, 9),
            HorizontalContentAlignment = System.Windows.HorizontalAlignment.Stretch,
            Cursor = System.Windows.Input.Cursors.Hand,
            Content = capInner
        };
        capBtn.Resources.Add(typeof(Border), StudioTheme.RoundedBorderStyle(9));
        capBtn.Click += (_, _) => _onStartCapture(0);
        top.Children.Add(capBtn);

        var delayGrid = new UniformGrid { Columns = 2, Margin = new Thickness(0, 6, 0, 16) };
        var d3 = StudioTheme.SecondaryButton(p, L10n.Tr("3s Delay"), () => _onStartCapture(3), compact: true);
        d3.Margin = new Thickness(0, 0, 4, 0);
        var d5 = StudioTheme.SecondaryButton(p, L10n.Tr("5s Delay"), () => _onStartCapture(5), compact: true);
        d5.Margin = new Thickness(4, 0, 0, 0);
        delayGrid.Children.Add(d3);
        delayGrid.Children.Add(d5);
        top.Children.Add(delayGrid);

        // Nav rows
        (SettingsSection Sec, string Label)[] navs =
        [
            (SettingsSection.History, L10n.Tr("History")),
            (SettingsSection.General, L10n.Tr("General")),
            (SettingsSection.AiModels, L10n.Tr("AI Models")),
            (SettingsSection.GoogleDrive, "Google Drive"),
            (SettingsSection.About, L10n.Tr("Permissions") + " & Info")
        ];
        foreach (var (sec, label) in navs)
        {
            bool sel = _activeTab == sec;
            var captured = sec;
            var navBtn = new System.Windows.Controls.Button
            {
                Content = label,
                HorizontalContentAlignment = System.Windows.HorizontalAlignment.Left,
                Background = sel ? p.SurfaceElevated : Brushes.Transparent,
                Foreground = sel ? p.InkPrimary : p.InkSecondary,
                BorderThickness = new Thickness(0),
                FontFamily = StudioTheme.UiFont,
                FontWeight = sel ? FontWeights.SemiBold : FontWeights.Medium,
                FontSize = 13,
                Padding = new Thickness(12, 8, 12, 8),
                Margin = new Thickness(0, 0, 0, 3),
                Cursor = System.Windows.Input.Cursors.Hand
            };
            navBtn.Resources.Add(typeof(Border), StudioTheme.RoundedBorderStyle(8));
            navBtn.Click += (_, _) => { _activeTab = captured; Rebuild(); };
            top.Children.Add(navBtn);
        }

        dock.Children.Add(top);
        return dock;
    }

    private UIElement BuildGeneralPane(StudioPalette p)
    {
        var stack = new StackPanel();
        stack.Children.Add(HeaderBlock(
            p,
            L10n.Tr("General & Pin Experience"),
            L10n.Tr("Remember just one global shortcut ({hotkey}), then press a single key or click the toolbar after selecting a region.",
                new Dictionary<string, string> { ["hotkey"] = AppSettingsStore.Shared.Data.CaptureHotkey })));

        // Shortcuts card with live Global Capture Hotkey recorder
        var hkCard = new StackPanel();
        var recHkPanel = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal, VerticalAlignment = VerticalAlignment.Center };
        var hkRecBtn = StudioTheme.SecondaryButton(
            p,
            _isRecordingHotkey ? L10n.Tr("Press Shortcut… (Esc)") : $"{AppSettingsStore.Shared.Data.CaptureHotkey}  ✎",
            () => { _isRecordingHotkey = !_isRecordingHotkey; Rebuild(); },
            compact: true);
        recHkPanel.Children.Add(hkRecBtn);
        hkCard.Children.Add(ControlRow(p, L10n.Tr("Global Capture Shortcut"), L10n.Tr("Smart window snapping, magnifier & full annotation toolbar"), recHkPanel));
        hkCard.Children.Add(RowDivider(p));
        hkCard.Children.Add(ShortcutRow(p, L10n.Tr("Post-Selection Action Keys"), L10n.Tr("Pin / Beautify / Redact / Scroll / GIF / Record / OCR / Table / Translate / AI / Drive"), "P · U · Z · W · I · Y · O · E · L · A · G"));
        hkCard.Children.Add(RowDivider(p));
        hkCard.Children.Add(ShortcutRow(p, L10n.Tr("Global Auto-Zoom Recording"), L10n.Tr("Start HD MP4 auto-zoom recording immediately (with optional TTS voiceover)"), AppSettingsStore.Shared.Data.RecordHotkey));
        hkCard.Children.Add(RowDivider(p));
        hkCard.Children.Add(ShortcutRow(p, L10n.Tr("Annotation & Sticker Keys"), L10n.Tr("Circle / Rect / Ellipse / Arrow / Brush / Highlighter / Steps / Text / Mosaic / Blur"), "X · R · C · V · B · H · N · T · M · F"));
        stack.Children.Add(StudioTheme.Card(p, hkCard, new Thickness(0)));

        stack.Children.Add(new TextBlock
        {
            Text = L10n.Tr("Appearance & Preferences"),
            FontSize = 13,
            FontWeight = FontWeights.SemiBold,
            Foreground = p.InkSecondary,
            Margin = new Thickness(0, 20, 0, 10)
        });

        var prefCard = new StackPanel();

        // Interface Language (10 languages live!)
        var langPicker = new System.Windows.Controls.ComboBox { Width = 176 };
        foreach (var lang in AppLanguageExtensions.AllLanguages) langPicker.Items.Add(lang.NativeName());
        langPicker.SelectedIndex = Array.IndexOf(AppLanguageExtensions.AllLanguages, AppSettingsStore.Shared.AppLanguage);
        langPicker.SelectionChanged += (_, _) =>
        {
            if (langPicker.SelectedIndex >= 0 && langPicker.SelectedIndex < AppLanguageExtensions.AllLanguages.Length)
            {
                var chosen = AppLanguageExtensions.AllLanguages[langPicker.SelectedIndex];
                if (chosen != AppSettingsStore.Shared.AppLanguage)
                {
                    AppSettingsStore.Shared.AppLanguage = chosen;
                }
            }
        };
        prefCard.Children.Add(ControlRow(p, L10n.Tr("Interface Language"), L10n.Tr("Choose display language (applies immediately)"), langPicker));
        prefCard.Children.Add(RowDivider(p));

        // Appearance Theme
        var themePicker = new System.Windows.Controls.ComboBox { Width = 176 };
        themePicker.Items.Add(L10n.Tr("Light Frost"));
        themePicker.Items.Add(L10n.Tr("Obsidian Dark"));
        themePicker.Items.Add(L10n.Tr("Follow System"));
        themePicker.SelectedIndex = AppSettingsStore.Shared.AppearanceMode switch
        {
            AppAppearanceMode.Dark => 1,
            AppAppearanceMode.System => 2,
            _ => 0
        };
        themePicker.SelectionChanged += (_, _) =>
        {
            var mode = themePicker.SelectedIndex switch
            {
                1 => AppAppearanceMode.Dark,
                2 => AppAppearanceMode.System,
                _ => AppAppearanceMode.Light
            };
            if (mode != AppSettingsStore.Shared.AppearanceMode)
            {
                AppSettingsStore.Shared.AppearanceMode = mode;
            }
        };
        prefCard.Children.Add(ControlRow(p, L10n.Tr("Appearance Theme"), L10n.Tr("Choose Light Frost, Obsidian Dark, or follow system appearance"), themePicker));
        prefCard.Children.Add(RowDivider(p));

        // Launch at Login
        var startupCb = new System.Windows.Controls.CheckBox { IsChecked = Win32Interop.IsLaunchAtLoginEnabled(), VerticalAlignment = VerticalAlignment.Center };
        startupCb.Checked += (_, _) => { Win32Interop.SetLaunchAtLogin(true); AppSettingsStore.Shared.Data.LaunchAtLogin = true; AppSettingsStore.Shared.Save(); };
        startupCb.Unchecked += (_, _) => { Win32Interop.SetLaunchAtLogin(false); AppSettingsStore.Shared.Data.LaunchAtLogin = false; AppSettingsStore.Shared.Save(); };
        prefCard.Children.Add(ControlRow(p, L10n.Tr("Launch at Login"), L10n.Tr("Start automatically in the system tray when signing into Windows"), startupCb));
        prefCard.Children.Add(RowDivider(p));

        // Auto Snap
        var snapCb = new System.Windows.Controls.CheckBox { IsChecked = AppSettingsStore.Shared.Data.EnableAutoSnap, VerticalAlignment = VerticalAlignment.Center };
        snapCb.Checked += (_, _) => { AppSettingsStore.Shared.Data.EnableAutoSnap = true; AppSettingsStore.Shared.Save(); };
        snapCb.Unchecked += (_, _) => { AppSettingsStore.Shared.Data.EnableAutoSnap = false; AppSettingsStore.Shared.Save(); };
        prefCard.Children.Add(ControlRow(p, L10n.Tr("Enable Smart Snapping by Default"), L10n.Tr("Automatically snap to visible windows (press Tab during capture to toggle)"), snapCb));
        prefCard.Children.Add(RowDivider(p));

        // Magnifier
        var magCb = new System.Windows.Controls.CheckBox { IsChecked = AppSettingsStore.Shared.Data.ShowMagnifier, VerticalAlignment = VerticalAlignment.Center };
        magCb.Checked += (_, _) => { AppSettingsStore.Shared.Data.ShowMagnifier = true; AppSettingsStore.Shared.Save(); };
        magCb.Unchecked += (_, _) => { AppSettingsStore.Shared.Data.ShowMagnifier = false; AppSettingsStore.Shared.Save(); };
        prefCard.Children.Add(ControlRow(p, L10n.Tr("Show 8× Pixel Magnifier & Color Picker"), L10n.Tr("Press C before locking a selection to copy the HEX color under cursor"), magCb));

        stack.Children.Add(StudioTheme.Card(p, prefCard, new Thickness(0)));

        // Software Updates card
        var updBtns = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal, VerticalAlignment = VerticalAlignment.Center };
        if (!string.IsNullOrEmpty(_updateReleaseUrl))
        {
            var dlBtn = StudioTheme.PrimaryButton(p, L10n.Tr("Download Release"), () =>
            {
                Process.Start(new ProcessStartInfo(_updateReleaseUrl!) { UseShellExecute = true });
            }, compact: true);
            dlBtn.Margin = new Thickness(0, 0, 8, 0);
            updBtns.Children.Add(dlBtn);
        }
        updBtns.Children.Add(StudioTheme.SecondaryButton(p, L10n.Tr("Check for Updates"), async () =>
        {
            _updateMessage = L10n.Tr("Checking…");
            Rebuild();
            try
            {
                var v = Assembly.GetExecutingAssembly().GetName().Version;
                var cur = v is not null ? $"{v.Major}.{v.Minor}.{v.Build}" : "1.3.0";
                var info = await UpdateChecker.CheckLatestAsync(cur);
                if (info.IsUpdateAvailable)
                {
                    _updateMessage = L10n.Tr("New Version Available: v{version}", new Dictionary<string, string> { ["version"] = info.LatestVersion });
                    _updateReleaseUrl = info.ReleaseUrl;
                }
                else
                {
                    _updateMessage = L10n.Tr("LucidShot v{version} is the latest release.", new Dictionary<string, string> { ["version"] = info.CurrentVersion });
                    _updateReleaseUrl = null;
                }
            }
            catch (Exception ex)
            {
                _updateMessage = L10n.Tr("Update Check Failed") + ": " + ex.Message;
            }
            Rebuild();
        }, compact: true));

        var updWrap = new StackPanel { Margin = new Thickness(0, 14, 0, 0) };
        var curVer = Assembly.GetExecutingAssembly().GetName().Version;
        var curVerStr = curVer is not null ? $"{curVer.Major}.{curVer.Minor}.{curVer.Build}" : "1.2.0";
        var updSub = _updateMessage ?? L10n.Tr("Current version: v{version} (Windows 10/11 Native)", new Dictionary<string, string> { ["version"] = curVerStr });
        updWrap.Children.Add(StudioTheme.Card(p, ControlRow(p, L10n.Tr("Software Updates"), updSub, updBtns), new Thickness(0)));
        stack.Children.Add(updWrap);

        return stack;
    }

    private UIElement BuildHistoryPane(StudioPalette p)
    {
        var stack = new StackPanel();
        stack.Children.Add(HeaderBlock(p, L10n.Tr("History"), L10n.Tr("Local searchable screenshot gallery with multi-keyword OCR lookup")));

        var searchBox = new System.Windows.Controls.TextBox
        {
            Text = _historyQuery,
            Padding = new Thickness(10, 7, 10, 7),
            Background = p.SurfaceElevated,
            Foreground = p.InkPrimary,
            BorderBrush = p.BorderStrong,
            Margin = new Thickness(0, 0, 0, 14)
        };
        searchBox.TextChanged += (_, _) => { _historyQuery = searchBox.Text; Rebuild(); };
        stack.Children.Add(searchBox);

        var items = HistoryStore.Filter(HistoryStore.Shared.Entries, _historyQuery);
        if (items.Count == 0)
        {
            stack.Children.Add(StudioTheme.Card(p, new TextBlock
            {
                Text = L10n.Tr("No captures yet — press Alt+A or click Start Capture to take your first screenshot."),
                Foreground = p.InkSecondary,
                FontSize = 13
            }));
            return stack;
        }

        foreach (var entry in items.Take(25))
        {
            var row = new DockPanel();
            var btns = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal };
            var path = HistoryStore.Shared.ResolveImagePath(entry);
            var del = StudioTheme.SecondaryButton(p, L10n.Tr("Delete"), () => { HistoryStore.Shared.Remove(entry.Id); Rebuild(); }, compact: true);
            btns.Children.Add(del);
            DockPanel.SetDock(btns, Dock.Right);
            row.Children.Add(btns);

            var info = new StackPanel();
            info.Children.Add(new TextBlock { Text = $"{entry.SourceLabel} · {entry.PixelWidth}×{entry.PixelHeight} · {entry.Timestamp:MM-dd HH:mm}", FontWeight = FontWeights.SemiBold, Foreground = p.InkPrimary });
            if (!string.IsNullOrWhiteSpace(entry.OcrText))
            {
                info.Children.Add(new TextBlock { Text = entry.OcrText, MaxHeight = 36, TextTrimming = TextTrimming.CharacterEllipsis, Foreground = p.InkSecondary, FontSize = 11.5 });
            }
            row.Children.Add(info);
            var card = StudioTheme.Card(p, row, new Thickness(12));
            card.Margin = new Thickness(0, 0, 0, 8);
            stack.Children.Add(card);
        }
        return stack;
    }

    private UIElement BuildAiPane(StudioPalette p)
    {
        var stack = new StackPanel();
        stack.Children.Add(HeaderBlock(p, L10n.Tr("AI Models"), L10n.Tr("Configure DeepSeek, Google Gemini, OpenAI, OpenRouter, or local offline Ollama")));

        var presetGrid = new UniformGrid { Columns = 2, Margin = new Thickness(0, 0, 0, 14) };
        foreach (var preset in AppSettingsStore.Presets)
        {
            var captured = preset;
            var btn = StudioTheme.SecondaryButton(p, $"{preset.Name}\n{preset.Model}", () => AppSettingsStore.Shared.ApplyPreset(captured), compact: true);
            btn.HorizontalContentAlignment = System.Windows.HorizontalAlignment.Left;
            btn.Margin = new Thickness(0, 0, 8, 8);
            presetGrid.Children.Add(btn);
        }
        stack.Children.Add(presetGrid);

        var form = new StackPanel();
        var urlBox = FormField(p, "Base URL", AppSettingsStore.Shared.Data.AiBaseUrl);
        var modelBox = FormField(p, "Model", AppSettingsStore.Shared.Data.AiModel);
        var keyBox = new PasswordBox { Password = AppSettingsStore.Shared.AiApiKey, Padding = new Thickness(8, 6, 8, 6), Margin = new Thickness(0, 4, 0, 12) };
        var status = new TextBlock { Foreground = p.InkSecondary, FontSize = 12, Margin = new Thickness(0, 8, 0, 0) };

        form.Children.Add(urlBox.Panel);
        form.Children.Add(modelBox.Panel);
        form.Children.Add(new TextBlock { Text = "API Key", FontSize = 12, FontWeight = FontWeights.SemiBold, Foreground = p.InkSecondary });
        form.Children.Add(keyBox);

        var actions = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal };
        var saveBtn = StudioTheme.PrimaryButton(p, L10n.Tr("Save"), () =>
        {
            AppSettingsStore.Shared.Data.AiBaseUrl = urlBox.Box.Text.Trim();
            AppSettingsStore.Shared.Data.AiModel = modelBox.Box.Text.Trim();
            AppSettingsStore.Shared.AiApiKey = keyBox.Password.Trim();
            AppSettingsStore.Shared.Save();
            status.Text = L10n.Tr("Saved");
            status.Foreground = p.Success;
        }, compact: true);
        saveBtn.Margin = new Thickness(0, 0, 8, 0);

        var testBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Test Connection"), async () =>
        {
            status.Text = L10n.Tr("Testing connection…");
            try
            {
                var client = new AIVisionClient();
                status.Text = await client.TestConnectionAsync(AppSettingsStore.Shared);
                status.Foreground = p.Success;
            }
            catch (Exception ex)
            {
                status.Text = ex.Message;
                status.Foreground = p.Danger;
            }
        }, compact: true);

        actions.Children.Add(saveBtn);
        actions.Children.Add(testBtn);
        form.Children.Add(actions);
        form.Children.Add(status);

        stack.Children.Add(StudioTheme.Card(p, form));
        return stack;
    }

    private UIElement BuildDrivePane(StudioPalette p)
    {
        var stack = new StackPanel();
        stack.Children.Add(HeaderBlock(p, "Google Drive", L10n.Tr("Auto-detect Google Drive for Desktop on Windows and archive screenshots into monthly folders")));

        var detected = GoogleDriveLocator.DetectRootFolder(AppSettingsStore.Shared.Data.GoogleDriveCustomFolder);
        var card = new StackPanel();
        card.Children.Add(new TextBlock
        {
            Text = detected is not null ? $"✓ {detected}" : L10n.Tr("Google Drive folder not detected yet — select a custom sync folder below."),
            Foreground = detected is not null ? p.Success : p.Warning,
            FontWeight = FontWeights.SemiBold,
            Margin = new Thickness(0, 0, 0, 12)
        });
        var subField = FormField(p, L10n.Tr("Subfolder Name"), AppSettingsStore.Shared.Data.GoogleDriveSubfolderName);
        card.Children.Add(subField.Panel);
        card.Children.Add(StudioTheme.PrimaryButton(p, L10n.Tr("Save"), () =>
        {
            AppSettingsStore.Shared.Data.GoogleDriveSubfolderName = subField.Box.Text.Trim();
            AppSettingsStore.Shared.Save();
        }, compact: true));
        stack.Children.Add(StudioTheme.Card(p, card));
        return stack;
    }

    private UIElement BuildAboutPane(StudioPalette p)
    {
        var stack = new StackPanel();
        stack.Children.Add(HeaderBlock(p, "LucidShot for Windows", L10n.Tr("Ultra-lightweight native screenshot, auto-zoom screen recording, OCR & AI vision studio")));

        var ffmpeg = TTSNarrationClient.ResolveBinary("ffmpeg");
        var body = new StackPanel();
        body.Children.Add(new TextBlock { Text = $"Settings & Credentials: {AppSettingsStore.Shared.SettingsDirectory}", FontFamily = StudioTheme.MonoFont, FontSize = 11.5, Foreground = p.InkSecondary, Margin = new Thickness(0, 0, 0, 8) });
        body.Children.Add(new TextBlock { Text = L10n.Tr("Windows Native OCR (Built-in): Ready — zero external dependencies"), FontSize = 12, Foreground = p.Success, Margin = new Thickness(0, 0, 0, 6) });
        body.Children.Add(new TextBlock { Text = L10n.Tr("Credential Protection: Windows DPAPI (CurrentUser encrypted)"), FontSize = 12, Foreground = p.Success, Margin = new Thickness(0, 0, 0, 6) });
        body.Children.Add(new TextBlock { Text = $"FFmpeg (MP4/GIF Export): {(ffmpeg ?? "Not found — install via winget install Gyan.FFmpeg")}", FontSize = 12, Foreground = ffmpeg is not null ? p.Success : p.Warning, Margin = new Thickness(0, 0, 0, 14) });
        body.Children.Add(StudioTheme.SecondaryButton(p, "GitHub · congxiao9399/LucidShot", () =>
        {
            Process.Start(new ProcessStartInfo("https://github.com/congxiao9399/LucidShot") { UseShellExecute = true });
        }, compact: true));
        stack.Children.Add(StudioTheme.Card(p, body));
        return stack;
    }

    private static StackPanel HeaderBlock(StudioPalette p, string title, string subtitle)
    {
        var s = new StackPanel { Margin = new Thickness(0, 0, 0, 16) };
        s.Children.Add(new TextBlock { Text = title, FontFamily = StudioTheme.UiFont, FontSize = 19, FontWeight = FontWeights.SemiBold, Foreground = p.InkPrimary });
        s.Children.Add(new TextBlock { Text = subtitle, FontFamily = StudioTheme.UiFont, FontSize = 12.5, Foreground = p.InkSecondary, TextWrapping = TextWrapping.Wrap, Margin = new Thickness(0, 4, 0, 0) });
        return s;
    }

    private static Border RowDivider(StudioPalette p) => new() { Height = 1, Background = p.Divider, Margin = new Thickness(16, 0, 16, 0) };

    private static DockPanel ShortcutRow(StudioPalette p, string label, string detail, string keyText)
    {
        var pill = new Border
        {
            Background = p.SurfaceWell,
            BorderBrush = p.BorderSubtle,
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(6),
            Padding = new Thickness(9, 4, 9, 4),
            VerticalAlignment = VerticalAlignment.Center,
            Child = new TextBlock { Text = keyText, FontFamily = StudioTheme.MonoFont, FontSize = 11.5, Foreground = p.InkPrimary }
        };
        return ControlRow(p, label, detail, pill);
    }

    private static DockPanel ControlRow(StudioPalette p, string title, string subtitle, UIElement trailing)
    {
        var row = new DockPanel { Margin = new Thickness(16, 11, 16, 11) };
        DockPanel.SetDock(trailing, Dock.Right);
        row.Children.Add(trailing);
        var txt = new StackPanel { Margin = new Thickness(0, 0, 14, 0) };
        txt.Children.Add(new TextBlock { Text = title, FontFamily = StudioTheme.UiFont, FontSize = 13, FontWeight = FontWeights.Medium, Foreground = p.InkPrimary });
        txt.Children.Add(new TextBlock { Text = subtitle, FontFamily = StudioTheme.UiFont, FontSize = 11.5, Foreground = p.InkSecondary, TextWrapping = TextWrapping.Wrap, Margin = new Thickness(0, 2, 0, 0) });
        row.Children.Add(txt);
        return row;
    }

    private static (StackPanel Panel, System.Windows.Controls.TextBox Box) FormField(StudioPalette p, string label, string val)
    {
        var s = new StackPanel { Margin = new Thickness(0, 0, 0, 10) };
        s.Children.Add(new TextBlock { Text = label, FontSize = 12, FontWeight = FontWeights.SemiBold, Foreground = p.InkSecondary });
        var tb = new System.Windows.Controls.TextBox { Text = val, Padding = new Thickness(8, 6, 8, 6), Margin = new Thickness(0, 4, 0, 0), Background = p.SurfaceWell, Foreground = p.InkPrimary, BorderBrush = p.BorderStrong };
        s.Children.Add(tb);
        return (s, tb);
    }
}
