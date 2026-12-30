using System.IO;
using System.Text;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using LucidShot.Core;
using LucidShot.Windows.Native;
using LucidShot.Windows.Theme;
using Brushes = System.Windows.Media.Brushes;

namespace LucidShot.Windows.UI;

/// <summary>
/// Offline Smart Table Extraction window on Windows powered by built-in Windows 10/11 OCR word boxes
/// and geometric TableExtractor (1-click Copy TSV for Excel, Copy Markdown, Export UTF-8 BOM CSV).
/// </summary>
public sealed class SmartTableWindow : Window
{
    private readonly RgbaImage _image;
    private readonly TextBlock _statusText = new();
    private readonly Border _tableHost = new();
    private ExtractedTable? _table;

    public SmartTableWindow(RgbaImage image, bool? forceDark = null)
    {
        _image = image;
        Title = L10n.Tr("LucidShot · Smart Table Extraction");
        Width = 820;
        Height = 560;
        MinWidth = 640;
        MinHeight = 440;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        Win32Interop.ApplyDarkTitleBar(this, forceDark);

        var p = StudioTheme.Palette(forceDark);
        var root = new Grid { Background = p.CanvasBg };
        StudioTheme.ApplyDirection(root);
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });

        var header = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal, Margin = new Thickness(18, 16, 18, 12) };
        header.Children.Add(new Border
        {
            Width = 96,
            Height = 60,
            CornerRadius = new CornerRadius(8),
            ClipToBounds = true,
            Background = p.SurfaceWell,
            Margin = new Thickness(0, 0, 14, 0),
            Child = new System.Windows.Controls.Image { Source = Win32Interop.RgbaToBitmapSource(image), Stretch = Stretch.Uniform }
        });
        var meta = new StackPanel { VerticalAlignment = VerticalAlignment.Center };
        meta.Children.Add(new TextBlock
        {
            Text = L10n.Tr("Extract Table (Excel / CSV)"),
            FontSize = 16,
            FontWeight = FontWeights.SemiBold,
            Foreground = p.InkPrimary
        });
        _statusText.Text = L10n.Tr("Recognizing table layout offline…");
        _statusText.FontSize = 12;
        _statusText.Foreground = p.InkSecondary;
        meta.Children.Add(_statusText);
        header.Children.Add(meta);
        Grid.SetRow(header, 0);
        root.Children.Add(header);

        _tableHost.Margin = new Thickness(18, 0, 18, 12);
        _tableHost.Background = p.SurfaceElevated;
        _tableHost.BorderBrush = p.BorderSubtle;
        _tableHost.BorderThickness = new Thickness(1);
        _tableHost.CornerRadius = new CornerRadius(10);
        _tableHost.Padding = new Thickness(10);
        Grid.SetRow(_tableHost, 1);
        root.Children.Add(_tableHost);

        var footer = new StackPanel
        {
            Orientation = System.Windows.Controls.Orientation.Horizontal,
            HorizontalAlignment = System.Windows.HorizontalAlignment.Right,
            Margin = new Thickness(18, 0, 18, 14)
        };
        var mdBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Copy Markdown"), () =>
        {
            if (_table is not null) System.Windows.Clipboard.SetText(_table.ToMarkdown());
        }, compact: true);
        mdBtn.Margin = new Thickness(0, 0, 8, 0);

        var csvBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Export CSV"), ExportCsv, compact: true);
        csvBtn.Margin = new Thickness(0, 0, 8, 0);

        var tsvBtn = StudioTheme.PrimaryButton(p, L10n.Tr("Copy for Excel (TSV)"), () =>
        {
            if (_table is not null) System.Windows.Clipboard.SetText(_table.ToTsv());
        }, compact: true);

        footer.Children.Add(mdBtn);
        footer.Children.Add(csvBtn);
        footer.Children.Add(tsvBtn);
        Grid.SetRow(footer, 2);
        root.Children.Add(footer);

        Content = root;
        Loaded += async (_, _) => await RunExtractionAsync(p);
    }

    private async Task RunExtractionAsync(StudioPalette p)
    {
        var ocr = await WindowsOcrService.RecognizeAsync(_image, AppSettingsStore.Shared);
        if (ocr.Boxes.Count > 0)
        {
            _table = TableExtractor.ReconstructFromBoxes(ocr.Boxes, ocr.EngineNote);
        }
        else if (!string.IsNullOrWhiteSpace(ocr.Text))
        {
            var rows = ocr.Text
                .Split(['\r', '\n'], StringSplitOptions.RemoveEmptyEntries)
                .Select(line => (IReadOnlyList<string>)line.Split(['\t', '|'], StringSplitOptions.TrimEntries))
                .ToList();
            _table = new ExtractedTable(rows, ocr.EngineNote);
        }
        else
        {
            _table = new ExtractedTable([], ocr.EngineNote);
        }

        int rCount = _table.Rows.Count;
        int cCount = rCount > 0 ? _table.Rows.Max(r => r.Count) : 0;
        _statusText.Text = rCount > 0
            ? $"{rCount} × {cCount} · {_table.EngineLabel} · {ocr.ElapsedMs} ms"
            : L10n.Tr("No table rows detected");

        RenderTableGrid(p, _table);
    }

    private void RenderTableGrid(StudioPalette p, ExtractedTable table)
    {
        if (table.Rows.Count == 0)
        {
            _tableHost.Child = new TextBlock
            {
                Text = L10n.Tr("No structured table found in this selection."),
                Foreground = p.InkMuted,
                HorizontalAlignment = System.Windows.HorizontalAlignment.Center,
                VerticalAlignment = VerticalAlignment.Center
            };
            return;
        }

        int cols = table.Rows.Max(r => r.Count);
        var grid = new Grid();
        for (int c = 0; c < cols; c++)
        {
            grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        }

        for (int r = 0; r < table.Rows.Count; r++)
        {
            grid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            var row = table.Rows[r];
            for (int c = 0; c < cols; c++)
            {
                string val = c < row.Count ? row[c] : "";
                var cell = new Border
                {
                    Background = r == 0 ? p.SidebarBg : (r % 2 == 1 ? p.SurfaceElevated : p.SurfaceWell),
                    BorderBrush = p.BorderSubtle,
                    BorderThickness = new Thickness(0.5),
                    Padding = new Thickness(8, 6, 8, 6),
                    Child = new TextBlock
                    {
                        Text = val,
                        FontFamily = StudioTheme.UiFont,
                        FontSize = 12,
                        FontWeight = r == 0 ? FontWeights.SemiBold : FontWeights.Normal,
                        Foreground = p.InkPrimary,
                        TextWrapping = TextWrapping.Wrap
                    }
                };
                Grid.SetRow(cell, r);
                Grid.SetColumn(cell, c);
                grid.Children.Add(cell);
            }
        }

        _tableHost.Child = new ScrollViewer
        {
            VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
            HorizontalScrollBarVisibility = ScrollBarVisibility.Auto,
            Content = grid
        };
    }

    private void ExportCsv()
    {
        if (_table is null || _table.Rows.Count == 0) return;
        var dlg = new Microsoft.Win32.SaveFileDialog
        {
            FileName = $"LucidShot_Table_{DateTime.Now:yyyyMMdd_HHmmss}.csv",
            Filter = "CSV Spreadsheet (*.csv)|*.csv"
        };
        if (dlg.ShowDialog() == true)
        {
            // UTF-8 with BOM so Excel on Windows opens CJK / accented headers cleanly
            File.WriteAllText(dlg.FileName, _table.ToCsv(), new UTF8Encoding(encoderShouldEmitUTF8Identifier: true));
        }
    }
}

/// <summary>
/// 100% offline Smart PII Auto-Redact interactive preview window on Windows (API Keys, JWTs, Emails, Phones, IPs, Cards).
/// </summary>
public sealed class PrivacyRedactWindow : Window
{
    private readonly RgbaImage _source;
    private readonly Action<RgbaImage> _onPin;
    private readonly Action<RgbaImage> _onBeautify;
    private readonly Action<RgbaImage> _onSaveDrive;
    private readonly Action<RgbaImage> _onSaveLocal;

    private IReadOnlyList<SensitiveFinding> _allFindings = [];
    private readonly HashSet<SensitiveInfoKind> _enabledKinds = new(Enum.GetValues<SensitiveInfoKind>());
    private RedactionStyle _style = RedactionStyle.Mosaic;
    private bool _showOriginal;
    private RgbaImage _redacted;

    private readonly System.Windows.Controls.Image _previewImage = new() { Stretch = Stretch.Uniform };
    private readonly TextBlock _badgeText = new();
    private readonly TextBlock _engineFooter = new();
    private readonly StackPanel _categoriesPanel = new();
    private readonly Dictionary<RedactionStyle, System.Windows.Controls.Button> _styleButtons = new();
    private readonly StudioPalette _palette;

    public PrivacyRedactWindow(
        RgbaImage source,
        Action<RgbaImage> onPin,
        Action<RgbaImage> onBeautify,
        Action<RgbaImage> onSaveDrive,
        Action<RgbaImage> onSaveLocal,
        bool? forceDark = null)
    {
        _source = source;
        _redacted = source;
        _onPin = onPin;
        _onBeautify = onBeautify;
        _onSaveDrive = onSaveDrive;
        _onSaveLocal = onSaveLocal;
        _palette = StudioTheme.Palette(forceDark);

        Title = L10n.Tr("LucidShot · Smart PII Auto-Redact");
        Width = 940;
        Height = 640;
        MinWidth = 780;
        MinHeight = 520;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        Win32Interop.ApplyDarkTitleBar(this, forceDark);

        Content = BuildLayout(_palette);
        _previewImage.Source = Win32Interop.RgbaToBitmapSource(_source);

        Loaded += async (_, _) => await RunScanAsync();
    }

    private UIElement BuildLayout(StudioPalette p)
    {
        var root = new Grid { Background = p.CanvasBg };
        StudioTheme.ApplyDirection(root);
        root.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        root.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1) });
        root.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(286) });

        // Left stage
        var left = new Grid();
        left.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        left.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
        left.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });

        var header = new DockPanel { Margin = new Thickness(18, 14, 18, 10) };
        var compareBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Compare Original"), () =>
        {
            _showOriginal = !_showOriginal;
            _previewImage.Source = Win32Interop.RgbaToBitmapSource(_showOriginal ? _source : _redacted);
        }, compact: true);
        DockPanel.SetDock(compareBtn, Dock.Right);
        header.Children.Add(compareBtn);

        var titleStack = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal, VerticalAlignment = VerticalAlignment.Center };
        titleStack.Children.Add(new TextBlock
        {
            Text = L10n.Tr("Smart PII Auto-Redact"),
            FontSize = 15,
            FontWeight = FontWeights.SemiBold,
            Foreground = p.InkPrimary,
            Margin = new Thickness(0, 0, 10, 0)
        });
        _badgeText.Text = L10n.Tr("Scanning offline for API keys, emails, phones & IPs…");
        _badgeText.FontSize = 12;
        _badgeText.Foreground = p.Danger;
        _badgeText.VerticalAlignment = VerticalAlignment.Center;
        titleStack.Children.Add(_badgeText);
        header.Children.Add(titleStack);
        Grid.SetRow(header, 0);
        left.Children.Add(header);

        var stage = new Border
        {
            Background = p.SurfaceWell,
            Margin = new Thickness(18, 0, 18, 12),
            CornerRadius = new CornerRadius(12),
            BorderBrush = p.BorderSubtle,
            BorderThickness = new Thickness(1),
            Padding = new Thickness(16),
            Child = _previewImage
        };
        Grid.SetRow(stage, 1);
        left.Children.Add(stage);

        var footer = new StackPanel
        {
            Orientation = System.Windows.Controls.Orientation.Horizontal,
            HorizontalAlignment = System.Windows.HorizontalAlignment.Right,
            Margin = new Thickness(18, 0, 18, 14)
        };
        var pinBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Pin"), () => _onPin(_redacted), compact: true);
        pinBtn.Margin = new Thickness(0, 0, 8, 0);
        var btyBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Beautify"), () => _onBeautify(_redacted), compact: true);
        btyBtn.Margin = new Thickness(0, 0, 8, 0);
        var drvBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Save to Drive"), () => _onSaveDrive(_redacted), compact: true);
        drvBtn.Margin = new Thickness(0, 0, 8, 0);
        var savBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Save Locally"), () => _onSaveLocal(_redacted), compact: true);
        savBtn.Margin = new Thickness(0, 0, 8, 0);
        var copyBtn = StudioTheme.PrimaryButton(p, L10n.Tr("Copy Redacted"), () => Win32Interop.CopyRgbaToClipboard(_redacted), compact: true);

        footer.Children.Add(pinBtn);
        footer.Children.Add(btyBtn);
        footer.Children.Add(drvBtn);
        footer.Children.Add(savBtn);
        footer.Children.Add(copyBtn);
        Grid.SetRow(footer, 2);
        left.Children.Add(footer);

        Grid.SetColumn(left, 0);
        root.Children.Add(left);

        var vdiv = new Border { Background = p.Divider };
        Grid.SetColumn(vdiv, 1);
        root.Children.Add(vdiv);

        // Right inspector sidebar
        var right = new DockPanel { Background = p.SidebarBg };
        _engineFooter.Text = L10n.Tr("100% offline detection — zero images leave your device");
        _engineFooter.FontSize = 11;
        _engineFooter.Foreground = p.InkMuted;
        _engineFooter.TextWrapping = TextWrapping.Wrap;
        _engineFooter.Margin = new Thickness(16, 10, 16, 12);
        DockPanel.SetDock(_engineFooter, Dock.Bottom);
        right.Children.Add(_engineFooter);

        var sideStack = new StackPanel { Margin = new Thickness(16, 18, 16, 12) };
        sideStack.Children.Add(new TextBlock
        {
            Text = L10n.Tr("Redaction Style"),
            FontSize = 14,
            FontWeight = FontWeights.SemiBold,
            Foreground = p.InkPrimary,
            Margin = new Thickness(0, 0, 0, 8)
        });

        foreach (var st in new[] { RedactionStyle.Mosaic, RedactionStyle.Blur, RedactionStyle.SolidBar })
        {
            string label = st switch
            {
                RedactionStyle.Mosaic => L10n.Tr("Pixel Mosaic"),
                RedactionStyle.Blur => L10n.Tr("Gaussian Blur"),
                _ => L10n.Tr("Solid Privacy Bar")
            };
            var captured = st;
            var btn = StudioTheme.SecondaryButton(p, label, () =>
            {
                _style = captured;
                UpdateStyleButtons();
                ReapplyRedaction();
            }, compact: true);
            btn.HorizontalContentAlignment = System.Windows.HorizontalAlignment.Left;
            btn.Margin = new Thickness(0, 0, 0, 6);
            _styleButtons[st] = btn;
            sideStack.Children.Add(btn);
        }
        UpdateStyleButtons();

        sideStack.Children.Add(new TextBlock
        {
            Text = L10n.Tr("Sensitive Categories"),
            FontSize = 14,
            FontWeight = FontWeights.SemiBold,
            Foreground = p.InkPrimary,
            Margin = new Thickness(0, 12, 0, 8)
        });
        sideStack.Children.Add(_categoriesPanel);
        RebuildCategoryControls();

        right.Children.Add(new ScrollViewer { VerticalScrollBarVisibility = ScrollBarVisibility.Auto, Content = sideStack });
        Grid.SetColumn(right, 2);
        root.Children.Add(right);
        return root;
    }

    private void UpdateStyleButtons()
    {
        foreach (var (st, btn) in _styleButtons)
        {
            bool sel = st == _style;
            btn.BorderBrush = sel ? _palette.Accent : _palette.BorderStrong;
            btn.Background = sel ? _palette.AccentSoft : _palette.SurfaceElevated;
        }
    }

    private void RebuildCategoryControls()
    {
        _categoriesPanel.Children.Clear();
        foreach (var kind in Enum.GetValues<SensitiveInfoKind>())
        {
            int count = _allFindings.Count(f => f.Kind == kind);
            string label = kind switch
            {
                SensitiveInfoKind.ApiKey => L10n.Tr("API Key / Token"),
                SensitiveInfoKind.JwtToken => L10n.Tr("JWT / Bearer Token"),
                SensitiveInfoKind.Email => L10n.Tr("Email Address"),
                SensitiveInfoKind.Phone => L10n.Tr("Phone Number"),
                SensitiveInfoKind.IpAddress => L10n.Tr("IP Address"),
                _ => L10n.Tr("Card Number")
            };
            var captured = kind;
            var cb = new System.Windows.Controls.CheckBox
            {
                Content = $"{label}  ({count})",
                IsChecked = _enabledKinds.Contains(kind),
                Foreground = _palette.InkPrimary,
                FontFamily = StudioTheme.UiFont,
                FontSize = 12,
                Margin = new Thickness(0, 3, 0, 3)
            };
            cb.Checked += (_, _) => { _enabledKinds.Add(captured); ReapplyRedaction(); };
            cb.Unchecked += (_, _) => { _enabledKinds.Remove(captured); ReapplyRedaction(); };
            _categoriesPanel.Children.Add(cb);
        }
    }

    private async Task RunScanAsync()
    {
        var ocr = await WindowsOcrService.RecognizeAsync(_source, AppSettingsStore.Shared);
        _allFindings = SensitiveInfoDetector.Detect(ocr.Boxes);
        _engineFooter.Text = $"{ocr.EngineNote} · {ocr.ElapsedMs} ms";
        RebuildCategoryControls();
        ReapplyRedaction();
    }

    private void ReapplyRedaction()
    {
        var active = _allFindings.Where(f => _enabledKinds.Contains(f.Kind)).ToList();
        _redacted = SensitiveInfoDetector.RedactImage(_source, active, _style);
        _previewImage.Source = Win32Interop.RgbaToBitmapSource(_showOriginal ? _source : _redacted);
        _badgeText.Text = active.Count == 0
            ? L10n.Tr("No sensitive data detected")
            : L10n.Tr("{count} sensitive items redacted", new Dictionary<string, string> { ["count"] = active.Count.ToString() });
        _badgeText.Foreground = active.Count == 0 ? _palette.Success : _palette.Danger;
    }
}
