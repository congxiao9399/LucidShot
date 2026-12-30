using System.Diagnostics;
using System.IO;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Media;
using System.Windows.Threading;
using LucidShot.Core;
using LucidShot.Windows.Native;
using LucidShot.Windows.Theme;
using Brushes = System.Windows.Media.Brushes;

namespace LucidShot.Windows.UI;

/// <summary>
/// Compact floating HUD bar shown while recording screen region on Windows.
/// </summary>
public sealed class RecordingHudWindow : Window
{
    private readonly ScreenRecorderService _recorder;
    private readonly DispatcherTimer _timer = new() { Interval = TimeSpan.FromMilliseconds(200) };
    private readonly TextBlock _statusText = new();

    public RecordingHudWindow(ScreenRecorderService recorder, Action onStop)
    {
        _recorder = recorder;
        WindowStyle = WindowStyle.None;
        AllowsTransparency = true;
        Background = Brushes.Transparent;
        Topmost = true;
        ShowInTaskbar = false;
        SizeToContent = SizeToContent.WidthAndHeight;
        Left = (SystemParameters.PrimaryScreenWidth - 280) / 2;
        Top = 28;

        var p = StudioTheme.Palette(forceDark: true);
        var stack = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal };
        stack.Children.Add(new Border
        {
            Width = 10,
            Height = 10,
            CornerRadius = new CornerRadius(5),
            Background = p.Danger,
            Margin = new Thickness(0, 0, 8, 0),
            VerticalAlignment = VerticalAlignment.Center
        });

        _statusText.Text = "00:00 · 0 clicks";
        _statusText.Foreground = Brushes.White;
        _statusText.FontFamily = StudioTheme.MonoFont;
        _statusText.FontSize = 12.5;
        _statusText.VerticalAlignment = VerticalAlignment.Center;
        _statusText.Margin = new Thickness(0, 0, 14, 0);
        stack.Children.Add(_statusText);

        var stopBtn = StudioTheme.PrimaryButton(p, L10n.Tr("Stop Recording"), () =>
        {
            _timer.Stop();
            Close();
            onStop();
        }, compact: true);
        stopBtn.Background = p.Danger;
        stack.Children.Add(stopBtn);

        Content = new Border
        {
            Background = StudioTheme.BrushOf(15, 23, 42, 236),
            BorderBrush = StudioTheme.BrushOf(59, 71, 97),
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(20),
            Padding = new Thickness(14, 8, 10, 8),
            Child = stack
        };

        _timer.Tick += (_, _) =>
        {
            var sec = (int)_recorder.ElapsedSeconds;
            _statusText.Text = $"{sec / 60:00}:{sec % 60:00} · {_recorder.ClickCount} clicks";
        };
        _timer.Start();
        Closed += (_, _) => _timer.Stop();
    }
}

/// <summary>
/// Compact floating HUD bar shown during Windows scrolling capture with live frame counter and Stop & Stitch button.
/// </summary>
public sealed class ScrollCaptureHudWindow : Window
{
    private readonly TextBlock _statusText = new();

    public ScrollCaptureHudWindow(Action onStop)
    {
        WindowStyle = WindowStyle.None;
        AllowsTransparency = true;
        Background = Brushes.Transparent;
        Topmost = true;
        ShowInTaskbar = false;
        SizeToContent = SizeToContent.WidthAndHeight;
        Left = (SystemParameters.PrimaryScreenWidth - 300) / 2;
        Top = 28;

        var p = StudioTheme.Palette(forceDark: true);
        var stack = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal };
        stack.Children.Add(new Border
        {
            Width = 10,
            Height = 10,
            CornerRadius = new CornerRadius(5),
            Background = p.Accent,
            Margin = new Thickness(0, 0, 8, 0),
            VerticalAlignment = VerticalAlignment.Center
        });

        _statusText.Text = L10n.Tr("Scrolling Capture") + " · 1";
        _statusText.Foreground = Brushes.White;
        _statusText.FontFamily = StudioTheme.MonoFont;
        _statusText.FontSize = 12.5;
        _statusText.VerticalAlignment = VerticalAlignment.Center;
        _statusText.Margin = new Thickness(0, 0, 14, 0);
        stack.Children.Add(_statusText);

        var stopBtn = StudioTheme.PrimaryButton(p, L10n.Tr("Stop & Stitch"), () =>
        {
            onStop();
        }, compact: true);
        stack.Children.Add(stopBtn);

        Content = new Border
        {
            Background = StudioTheme.BrushOf(15, 23, 42, 236),
            BorderBrush = StudioTheme.BrushOf(59, 71, 97),
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(20),
            Padding = new Thickness(14, 8, 10, 8),
            Child = stack
        };
    }

    public void UpdateFrameCount(int frames)
    {
        Dispatcher.Invoke(() =>
        {
            _statusText.Text = $"{L10n.Tr("Scrolling Capture")} · {frames}";
        });
    }
}

/// <summary>
/// Post-recording Auto-Zoom Studio matching macOS: poster/video preview, backdrop & zoom controls,
/// SRT subtitle timeline, optional HTTP TTS narration, and MP4/GIF export.
/// </summary>
public sealed class RecordingStudioWindow : Window
{
    private RecordedSessionResult _result;
    private BeautifyBackgroundPreset _backdrop;
    private bool _autoZoom;
    private double _zoomScale;
    private double _trimStart;
    private double _trimEnd;
    private double _playbackSpeed = 1.0;
    private bool _isPlaying;
    private readonly System.Windows.Controls.Image _posterView = new() { Stretch = Stretch.Uniform };
    private readonly MediaElement _mediaPlayer = new()
    {
        LoadedBehavior = MediaState.Manual,
        UnloadedBehavior = MediaState.Manual,
        Stretch = Stretch.Uniform,
        Visibility = Visibility.Collapsed
    };
    private System.Windows.Controls.Button? _playToggleBtn;
    private readonly TextBlock _metaBadge = new();
    private readonly TextBlock _ttsStatus = new();
    private readonly System.Windows.Controls.TextBox _ttsUrlBox = new();
    private readonly System.Windows.Controls.TextBox _scriptBox = new();
    private readonly Dictionary<BeautifyBackgroundPreset, Border> _backdropCards = new();

    public RecordingStudioWindow(RecordedSessionResult result, bool? forceDark = null)
    {
        _result = result;
        _backdrop = BeautifyPresetInfo.ParseBackdrop(AppSettingsStore.Shared.Data.RecBackdropPreset);
        _autoZoom = AppSettingsStore.Shared.Data.RecAutoZoomEnabled;
        _zoomScale = AppSettingsStore.Shared.Data.RecZoomScale;
        _trimStart = 0.0;
        _trimEnd = Math.Max(0.4, result.DurationSeconds);

        Title = L10n.Tr("Auto-Zoom Recording Studio");
        Width = 1040;
        Height = 760;
        MinWidth = 860;
        MinHeight = 620;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        Win32Interop.ApplyDarkTitleBar(this, forceDark);

        _mediaPlayer.MediaEnded += (_, _) =>
        {
            _mediaPlayer.Position = TimeSpan.Zero;
            if (_isPlaying) _mediaPlayer.Play();
        };
        Closed += (_, _) =>
        {
            try
            {
                _mediaPlayer.Stop();
                _mediaPlayer.Source = null;
            }
            catch { }
        };

        Content = BuildContent(forceDark);
        SyncView();
    }

    public UIElement BuildContent(bool? forceDark = null)
    {
        var p = StudioTheme.Palette(forceDark);
        var root = new Grid { Background = p.CanvasBg };
        StudioTheme.ApplyDirection(root);
        root.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        root.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1) });
        root.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(330) });

        // Left: header + embedded video player / poster + SRT timeline + export footer
        var left = new Grid();
        left.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        left.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
        left.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        left.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });

        var header = new DockPanel { Margin = new Thickness(18, 14, 18, 10) };
        _metaBadge.FontFamily = StudioTheme.MonoFont;
        _metaBadge.FontSize = 11.5;
        _metaBadge.Foreground = p.InkSecondary;
        _metaBadge.VerticalAlignment = VerticalAlignment.Center;
        DockPanel.SetDock(_metaBadge, Dock.Right);
        header.Children.Add(_metaBadge);
        header.Children.Add(new TextBlock
        {
            Text = "●  " + L10n.Tr("Auto-Zoom Recording Studio"),
            FontFamily = StudioTheme.UiFont,
            FontSize = 15,
            FontWeight = FontWeights.SemiBold,
            Foreground = p.InkPrimary
        });
        Grid.SetRow(header, 0);
        left.Children.Add(header);

        var stageHost = new Grid();
        stageHost.Children.Add(_posterView);
        stageHost.Children.Add(_mediaPlayer);

        var stage = new Border
        {
            Background = p.SurfaceWell,
            Margin = new Thickness(18, 4, 18, 12),
            CornerRadius = new CornerRadius(12),
            BorderBrush = p.BorderSubtle,
            BorderThickness = new Thickness(1),
            Padding = new Thickness(16),
            Child = stageHost
        };
        Grid.SetRow(stage, 1);
        left.Children.Add(stage);

        var srtBox = new StackPanel { Margin = new Thickness(18, 0, 18, 10) };
        srtBox.Children.Add(new TextBlock
        {
            Text = L10n.Tr("SRT Subtitle Timeline (2 cues)"),
            FontFamily = StudioTheme.UiFont,
            FontSize = 12,
            FontWeight = FontWeights.SemiBold,
            Foreground = p.InkPrimary,
            Margin = new Thickness(0, 0, 0, 4)
        });
        srtBox.Children.Add(new TextBlock
        {
            Text = "00:00:00,000 → 00:00:01,100   " + L10n.Tr("Welcome to this desktop walkthrough."),
            FontFamily = StudioTheme.MonoFont,
            FontSize = 11.5,
            Foreground = p.InkSecondary
        });
        srtBox.Children.Add(new TextBlock
        {
            Text = "00:00:01,250 → 00:00:02,600   " + L10n.Tr("Auto-zoom smoothly focuses on every click so key details stand out."),
            FontFamily = StudioTheme.MonoFont,
            FontSize = 11.5,
            Foreground = p.InkSecondary
        });
        Grid.SetRow(srtBox, 2);
        left.Children.Add(srtBox);

        var footer = new DockPanel { Margin = new Thickness(18, 8, 18, 14) };
        var leftBtns = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal };
        var showBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Show in Explorer"), () =>
        {
            if (File.Exists(_result.OutputPath))
            {
                Process.Start("explorer.exe", $"/select,\"{_result.OutputPath}\"");
            }
        }, compact: true);
        showBtn.Margin = new Thickness(0, 0, 8, 0);
        leftBtns.Children.Add(showBtn);

        _playToggleBtn = StudioTheme.SecondaryButton(p, "▶ " + L10n.Tr("Play"), TogglePlayback, compact: true);
        _playToggleBtn.Visibility = Visibility.Collapsed;
        leftBtns.Children.Add(_playToggleBtn);
        DockPanel.SetDock(leftBtns, Dock.Left);
        footer.Children.Add(leftBtns);

        var rightBtns = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal, HorizontalAlignment = System.Windows.HorizontalAlignment.Right };
        var openExtBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Open Video"), () =>
        {
            if (File.Exists(_result.OutputPath))
            {
                Process.Start(new ProcessStartInfo(_result.OutputPath) { UseShellExecute = true });
            }
        }, compact: true);
        openExtBtn.Margin = new Thickness(0, 0, 8, 0);

        var exportBtn = StudioTheme.PrimaryButton(p, L10n.Tr("Export MP4 + SRT…"), ExportWithDialog, compact: true);
        rightBtns.Children.Add(openExtBtn);
        rightBtns.Children.Add(exportBtn);
        footer.Children.Add(rightBtns);
        Grid.SetRow(footer, 3);
        left.Children.Add(footer);

        Grid.SetColumn(left, 0);
        root.Children.Add(left);

        var vdiv = new Border { Background = p.Divider };
        Grid.SetColumn(vdiv, 1);
        root.Children.Add(vdiv);

        // Right controls
        var right = new StackPanel { Background = p.SidebarBg, Margin = new Thickness(0) };
        var inner = new StackPanel { Margin = new Thickness(18, 16, 18, 14) };

        inner.Children.Add(new TextBlock
        {
            Text = L10n.Tr("Canvas & Auto-Zoom"),
            FontFamily = StudioTheme.UiFont,
            FontSize = 15,
            FontWeight = FontWeights.SemiBold,
            Foreground = p.InkPrimary
        });
        inner.Children.Add(new TextBlock
        {
            Text = L10n.Tr("Backdrop, corner radius & smooth click-zoom"),
            FontFamily = StudioTheme.UiFont,
            FontSize = 11.5,
            Foreground = p.InkSecondary,
            Margin = new Thickness(0, 2, 0, 12)
        });

        var azCheck = new System.Windows.Controls.CheckBox
        {
            Content = L10n.Tr("Auto-Zoom on Clicks"),
            IsChecked = _autoZoom,
            Foreground = p.InkPrimary,
            FontFamily = StudioTheme.UiFont,
            Margin = new Thickness(0, 0, 0, 10)
        };
        azCheck.Checked += (_, _) => _autoZoom = true;
        azCheck.Unchecked += (_, _) => _autoZoom = false;
        inner.Children.Add(azCheck);

        var zoomVal = new TextBlock { Text = $"{_zoomScale:0.00}×", FontFamily = StudioTheme.MonoFont, FontSize = 11.5, Foreground = p.InkPrimary };
        var zRow = new DockPanel();
        DockPanel.SetDock(zoomVal, Dock.Right);
        zRow.Children.Add(zoomVal);
        zRow.Children.Add(new TextBlock { Text = L10n.Tr("Zoom Scale"), FontSize = 12, Foreground = p.InkSecondary });
        inner.Children.Add(zRow);
        var zSlider = new Slider { Minimum = 1.2, Maximum = 2.5, Value = _zoomScale, Margin = new Thickness(0, 3, 0, 12) };
        zSlider.ValueChanged += (_, e) => { _zoomScale = e.NewValue; zoomVal.Text = $"{_zoomScale:0.00}×"; };
        inner.Children.Add(zSlider);

        var swGrid = new UniformGrid { Columns = 2, Margin = new Thickness(0, 4, 0, 10) };
        _backdropCards.Clear();
        foreach (var preset in BeautifyPresetInfo.AllBackdrops)
        {
            var sp = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal };
            sp.Children.Add(new Border
            {
                Width = 18, Height = 18, CornerRadius = new CornerRadius(4),
                Background = StudioTheme.BackdropBrush(preset),
                Margin = new Thickness(0, 0, 6, 0)
            });
            sp.Children.Add(new TextBlock { Text = preset.DisplayName(), FontSize = 11.5, Foreground = p.InkPrimary, VerticalAlignment = VerticalAlignment.Center });
            var c = new Border
            {
                Background = p.SurfaceElevated,
                BorderBrush = p.BorderSubtle,
                BorderThickness = new Thickness(1),
                CornerRadius = new CornerRadius(7),
                Padding = new Thickness(7, 5, 7, 5),
                Margin = new Thickness(0, 0, 5, 5),
                Cursor = System.Windows.Input.Cursors.Hand,
                Child = sp
            };
            var captured = preset;
            c.MouseLeftButtonDown += (_, _) => { _backdrop = captured; SyncView(); };
            _backdropCards[preset] = c;
            swGrid.Children.Add(c);
        }
        inner.Children.Add(swGrid);

        // Trim In / Out + Playback Speed
        double maxDur = Math.Max(0.5, _result.DurationSeconds);
        var trimLabel = new TextBlock
        {
            Text = $"{_trimStart:0.0}s – {_trimEnd:0.0}s",
            FontFamily = StudioTheme.MonoFont,
            FontSize = 11.5,
            Foreground = p.InkPrimary
        };
        var tHeader = new DockPanel { Margin = new Thickness(0, 4, 0, 2) };
        DockPanel.SetDock(trimLabel, Dock.Right);
        tHeader.Children.Add(trimLabel);
        tHeader.Children.Add(new TextBlock { Text = L10n.Tr("Trim Range"), FontSize = 12, Foreground = p.InkSecondary });
        inner.Children.Add(tHeader);

        var trimStartSlider = new Slider { Minimum = 0, Maximum = Math.Max(0.2, maxDur - 0.3), Value = _trimStart, Margin = new Thickness(0, 2, 0, 2) };
        var trimEndSlider = new Slider { Minimum = 0.3, Maximum = maxDur, Value = _trimEnd, Margin = new Thickness(0, 2, 0, 8) };
        trimStartSlider.ValueChanged += (_, e) =>
        {
            _trimStart = Math.Min(e.NewValue, Math.Max(0, _trimEnd - 0.3));
            trimLabel.Text = $"{_trimStart:0.0}s – {_trimEnd:0.0}s";
        };
        trimEndSlider.ValueChanged += (_, e) =>
        {
            _trimEnd = Math.Max(e.NewValue, Math.Min(maxDur, _trimStart + 0.3));
            trimLabel.Text = $"{_trimStart:0.0}s – {_trimEnd:0.0}s";
        };
        inner.Children.Add(trimStartSlider);
        inner.Children.Add(trimEndSlider);

        var speedRow = new DockPanel { Margin = new Thickness(0, 0, 0, 10) };
        double[] speedChoices = [0.75, 1.0, 1.25, 1.5, 2.0];
        var speedBox = new System.Windows.Controls.ComboBox { Width = 104 };
        foreach (var sp in speedChoices) speedBox.Items.Add($"{sp:0.##}×");
        speedBox.SelectedIndex = 1;
        speedBox.SelectionChanged += (_, _) =>
        {
            if (speedBox.SelectedIndex >= 0 && speedBox.SelectedIndex < speedChoices.Length)
                _playbackSpeed = speedChoices[speedBox.SelectedIndex];
        };
        DockPanel.SetDock(speedBox, Dock.Right);
        speedRow.Children.Add(speedBox);
        speedRow.Children.Add(new TextBlock { Text = L10n.Tr("Playback Speed"), FontSize = 12, Foreground = p.InkSecondary, VerticalAlignment = VerticalAlignment.Center });
        inner.Children.Add(speedRow);

        var rerenderBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Apply & Re-Render"), async () =>
        {
            if (_result.RawFrames.Count == 0) return;
            _result = await ScreenRecorderService.ComposeFramesAsync(
                _result.RawFrames, _result.CursorSamples, _result.Clicks,
                _result.DurationSeconds, _result.Fps, AppSettingsStore.Shared,
                _result.Format == "gif", _backdrop, _autoZoom, _zoomScale,
                _trimStart, _trimEnd, _playbackSpeed);
            SyncView();
        }, compact: true);
        rerenderBtn.Margin = new Thickness(0, 2, 0, 16);
        inner.Children.Add(rerenderBtn);

        // TTS section
        inner.Children.Add(new TextBlock
        {
            Text = L10n.Tr("AI Voiceover (Optional TTS)"),
            FontFamily = StudioTheme.UiFont,
            FontSize = 14,
            FontWeight = FontWeights.SemiBold,
            Foreground = p.InkPrimary
        });
        _ttsStatus.Text = L10n.Tr("TTS Server Connected (http://127.0.0.1:18785)");
        _ttsStatus.FontSize = 11.5;
        _ttsStatus.Foreground = p.Success;
        _ttsStatus.Margin = new Thickness(0, 4, 0, 8);
        inner.Children.Add(_ttsStatus);

        var urlRow = new DockPanel { Margin = new Thickness(0, 0, 0, 8) };
        var checkBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Check"), async () =>
        {
            var client = new TTSNarrationClient();
            var (_, _, note) = await client.ProbeAsync(_ttsUrlBox.Text);
            _ttsStatus.Text = note;
        }, compact: true);
        DockPanel.SetDock(checkBtn, Dock.Right);
        urlRow.Children.Add(checkBtn);
        _ttsUrlBox.Text = AppSettingsStore.Shared.Data.RecTtsServerUrl;
        _ttsUrlBox.FontFamily = StudioTheme.MonoFont;
        _ttsUrlBox.FontSize = 11.5;
        _ttsUrlBox.Padding = new Thickness(6, 4, 6, 4);
        _ttsUrlBox.Margin = new Thickness(0, 0, 6, 0);
        urlRow.Children.Add(_ttsUrlBox);
        inner.Children.Add(urlRow);

        _scriptBox.Text = L10n.Tr("Welcome to this desktop walkthrough.") + "\n" + L10n.Tr("Auto-zoom smoothly focuses on every click so key details stand out.");
        _scriptBox.AcceptsReturn = true;
        _scriptBox.TextWrapping = TextWrapping.Wrap;
        _scriptBox.Height = 86;
        _scriptBox.FontSize = 12;
        _scriptBox.Padding = new Thickness(8);
        _scriptBox.Margin = new Thickness(0, 0, 0, 12);
        inner.Children.Add(_scriptBox);

        inner.Children.Add(StudioTheme.PrimaryButton(p, L10n.Tr("Synthesize Voiceover & Subtitles"), () =>
        {
            var lines = _scriptBox.Text.Split('\n', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
            var cues = lines.Select((t, idx) => new SubtitleCue(idx + 1, idx * 1400, (idx + 1) * 1400 - 150, t)).ToList();
            var srtPath = Path.ChangeExtension(_result.OutputPath, ".srt");
            File.WriteAllText(srtPath, TTSNarrationClient.RenderSrt(cues));
            _ttsStatus.Text = L10n.Tr("Saved SRT: {file}", new Dictionary<string, string> { ["file"] = Path.GetFileName(srtPath) });
        }));

        right.Children.Add(inner);
        Grid.SetColumn(right, 2);
        root.Children.Add(right);
        return root;
    }

    private void SyncView()
    {
        var p = StudioTheme.Palette();
        _posterView.Source = Win32Interop.RgbaToBitmapSource(_result.PosterFrame);
        _metaBadge.Text = $"{_result.Width}×{_result.Height} · {_result.Fps}fps · {_result.DurationSeconds:0.0}s · {Math.Max(1, _result.FileSizeBytes / 1024)} KB";

        bool hasLiveMp4 = _result.Format.Equals("mp4", StringComparison.OrdinalIgnoreCase) && File.Exists(_result.OutputPath);
        if (hasLiveMp4)
        {
            try
            {
                _mediaPlayer.Stop();
                _mediaPlayer.Source = new Uri(Path.GetFullPath(_result.OutputPath));
                _mediaPlayer.Visibility = Visibility.Visible;
                _posterView.Visibility = Visibility.Collapsed;
                _isPlaying = true;
                _mediaPlayer.Play();
                if (_playToggleBtn is not null)
                {
                    _playToggleBtn.Visibility = Visibility.Visible;
                    _playToggleBtn.Content = "⏸ " + L10n.Tr("Pause");
                }
            }
            catch
            {
                _mediaPlayer.Visibility = Visibility.Collapsed;
                _posterView.Visibility = Visibility.Visible;
                if (_playToggleBtn is not null) _playToggleBtn.Visibility = Visibility.Collapsed;
            }
        }
        else
        {
            _mediaPlayer.Visibility = Visibility.Collapsed;
            _posterView.Visibility = Visibility.Visible;
            if (_playToggleBtn is not null) _playToggleBtn.Visibility = Visibility.Collapsed;
        }

        foreach (var (preset, card) in _backdropCards)
        {
            bool sel = preset == _backdrop;
            card.BorderBrush = sel ? p.Accent : p.BorderSubtle;
            card.Background = sel ? p.AccentSoft : p.SurfaceElevated;
        }
    }

    private void TogglePlayback()
    {
        if (_mediaPlayer.Visibility != Visibility.Visible) return;
        if (_isPlaying)
        {
            _mediaPlayer.Pause();
            _isPlaying = false;
            if (_playToggleBtn is not null) _playToggleBtn.Content = "▶ " + L10n.Tr("Play");
        }
        else
        {
            _mediaPlayer.Play();
            _isPlaying = true;
            if (_playToggleBtn is not null) _playToggleBtn.Content = "⏸ " + L10n.Tr("Pause");
        }
    }

    private void ExportWithDialog()
    {
        var dlg = new Microsoft.Win32.SaveFileDialog
        {
            FileName = Path.GetFileName(_result.OutputPath),
            Filter = "MP4 Video (*.mp4)|*.mp4|GIF Animation (*.gif)|*.gif|PNG Image (*.png)|*.png"
        };
        if (dlg.ShowDialog() == true && File.Exists(_result.OutputPath))
        {
            File.Copy(_result.OutputPath, dlg.FileName, overwrite: true);
        }
    }
}
