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

    private IReadOnlyList<OcrWordBox> _ocrBoxes = [];
    private IReadOnlyList<SensitiveFinding> _allFindings = [];
    private readonly List<SensitiveFinding> _manualFindings = [];
    private readonly HashSet<string> _excludedIds = [];
    private readonly HashSet<SensitiveInfoKind> _enabledKinds = new(Enum.GetValues<SensitiveInfoKind>());
    private RedactionStyle _style = RedactionStyle.Mosaic;
    private bool _showOriginal;
    private RgbaImage _redacted;

    private readonly System.Windows.Controls.Image _previewImage = new()
    {
        Stretch = Stretch.Uniform,
        HorizontalAlignment = System.Windows.HorizontalAlignment.Center,
        VerticalAlignment = VerticalAlignment.Center
    };
    private readonly Canvas _dragOverlay = new() { Background = Brushes.Transparent, Cursor = System.Windows.Input.Cursors.Cross };
    private readonly System.Windows.Shapes.Rectangle _dragRubberBand = new()
    {
        Fill = new SolidColorBrush(System.Windows.Media.Color.FromArgb(56, 0xDC, 0x26, 0x26)),
        Stroke = new SolidColorBrush(System.Windows.Media.Color.FromRgb(0xDC, 0x26, 0x26)),
        StrokeThickness = 1.5,
        StrokeDashArray = [4, 2],
        Visibility = Visibility.Collapsed,
        IsHitTestVisible = false
    };
    private bool _isDraggingManual;
    private System.Windows.Point _dragStart;

    private readonly TextBlock _badgeText = new();
    private readonly TextBlock _engineFooter = new();
    private readonly TextBlock _itemsHeader = new();
    private readonly StackPanel _categoriesPanel = new();
    private readonly StackPanel _itemsPanel = new();
    private readonly System.Windows.Controls.TextBox _customKeywordsBox = new();
    private System.Windows.Controls.Button? _undoManualBtn;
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
        Width = 960;
        Height = 660;
        MinWidth = 800;
        MinHeight = 540;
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
        root.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(300) });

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

        // Interactive preview host with drag-to-redact manual boxes
        var imageHost = new Grid
        {
            HorizontalAlignment = System.Windows.HorizontalAlignment.Center,
            VerticalAlignment = VerticalAlignment.Center
        };
        imageHost.Children.Add(_previewImage);
        _dragOverlay.Children.Add(_dragRubberBand);
        _dragOverlay.MouseLeftButtonDown += OnManualDragDown;
        _dragOverlay.MouseMove += OnManualDragMove;
        _dragOverlay.MouseLeftButtonUp += OnManualDragUp;
        imageHost.Children.Add(_dragOverlay);

        var stageGrid = new Grid();
        stageGrid.Children.Add(imageHost);
        stageGrid.Children.Add(new Border
        {
            Background = p.SurfaceElevated,
            BorderBrush = p.BorderSubtle,
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(12),
            Padding = new Thickness(10, 3, 10, 3),
            HorizontalAlignment = System.Windows.HorizontalAlignment.Center,
            VerticalAlignment = VerticalAlignment.Bottom,
            Margin = new Thickness(0, 0, 0, 4),
            IsHitTestVisible = false,
            Child = new TextBlock
            {
                Text = L10n.Tr("Drag on preview to manually redact any area"),
                FontSize = 11,
                Foreground = p.InkSecondary
            }
        });

        var stage = new Border
        {
            Background = p.SurfaceWell,
            Margin = new Thickness(18, 0, 18, 12),
            CornerRadius = new CornerRadius(12),
            BorderBrush = p.BorderSubtle,
            BorderThickness = new Thickness(1),
            Padding = new Thickness(16),
            Child = stageGrid
        };
        Grid.SetRow(stage, 1);
        left.Children.Add(stage);

        var footer = new DockPanel { Margin = new Thickness(18, 0, 18, 14) };
        _undoManualBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Undo Box"), () =>
        {
            if (_manualFindings.Count > 0)
            {
                var last = _manualFindings[^1];
                _manualFindings.RemoveAt(_manualFindings.Count - 1);
                _excludedIds.Remove(last.StableId);
                RebuildCategoryControls();
                RebuildItemsList();
                ReapplyRedaction();
            }
        }, compact: true);
        _undoManualBtn.Visibility = Visibility.Collapsed;
        DockPanel.SetDock(_undoManualBtn, Dock.Left);
        footer.Children.Add(_undoManualBtn);

        var actionRow = new StackPanel
        {
            Orientation = System.Windows.Controls.Orientation.Horizontal,
            HorizontalAlignment = System.Windows.HorizontalAlignment.Right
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

        actionRow.Children.Add(pinBtn);
        actionRow.Children.Add(btyBtn);
        actionRow.Children.Add(drvBtn);
        actionRow.Children.Add(savBtn);
        actionRow.Children.Add(copyBtn);
        footer.Children.Add(actionRow);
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

        // Custom Keywords / Regex
        sideStack.Children.Add(new TextBlock
        {
            Text = L10n.Tr("Custom Keywords / Regex"),
            FontSize = 12,
            FontWeight = FontWeights.SemiBold,
            Foreground = p.InkSecondary,
            Margin = new Thickness(0, 12, 0, 4)
        });
        var kwRow = new DockPanel { Margin = new Thickness(0, 0, 0, 8) };
        var applyKwBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Apply"), ApplyCustomKeywords, compact: true);
        DockPanel.SetDock(applyKwBtn, Dock.Right);
        kwRow.Children.Add(applyKwBtn);
        _customKeywordsBox.FontFamily = StudioTheme.MonoFont;
        _customKeywordsBox.FontSize = 11.5;
        _customKeywordsBox.Padding = new Thickness(6, 4, 6, 4);
        _customKeywordsBox.Margin = new Thickness(0, 0, 6, 0);
        _customKeywordsBox.ToolTip = "acme-corp, /EMP-\\d{4}/";
        _customKeywordsBox.KeyDown += (_, ke) =>
        {
            if (ke.Key == System.Windows.Input.Key.Enter)
            {
                ApplyCustomKeywords();
                ke.Handled = true;
            }
        };
        kwRow.Children.Add(_customKeywordsBox);
        sideStack.Children.Add(kwRow);

        sideStack.Children.Add(new TextBlock
        {
            Text = L10n.Tr("Sensitive Categories"),
            FontSize = 14,
            FontWeight = FontWeights.SemiBold,
            Foreground = p.InkPrimary,
            Margin = new Thickness(0, 10, 0, 6)
        });
        sideStack.Children.Add(_categoriesPanel);
        RebuildCategoryControls();

        _itemsHeader.FontSize = 12.5;
        _itemsHeader.FontWeight = FontWeights.SemiBold;
        _itemsHeader.Foreground = p.InkSecondary;
        _itemsHeader.Margin = new Thickness(0, 12, 0, 6);
        _itemsHeader.Visibility = Visibility.Collapsed;
        sideStack.Children.Add(_itemsHeader);
        sideStack.Children.Add(_itemsPanel);

        right.Children.Add(new ScrollViewer { VerticalScrollBarVisibility = ScrollBarVisibility.Auto, Content = sideStack });
        Grid.SetColumn(right, 2);
        root.Children.Add(right);
        return root;
    }

    private void OnManualDragDown(object sender, System.Windows.Input.MouseButtonEventArgs e)
    {
        if (_previewImage.ActualWidth < 8 || _previewImage.ActualHeight < 8) return;
        _isDraggingManual = true;
        _dragStart = e.GetPosition(_dragOverlay);
        Canvas.SetLeft(_dragRubberBand, _dragStart.X);
        Canvas.SetTop(_dragRubberBand, _dragStart.Y);
        _dragRubberBand.Width = 0;
        _dragRubberBand.Height = 0;
        _dragRubberBand.Visibility = Visibility.Visible;
        _dragOverlay.CaptureMouse();
    }

    private void OnManualDragMove(object sender, System.Windows.Input.MouseEventArgs e)
    {
        if (!_isDraggingManual) return;
        var cur = e.GetPosition(_dragOverlay);
        double x = Math.Clamp(Math.Min(_dragStart.X, cur.X), 0, _dragOverlay.ActualWidth);
        double y = Math.Clamp(Math.Min(_dragStart.Y, cur.Y), 0, _dragOverlay.ActualHeight);
        double x2 = Math.Clamp(Math.Max(_dragStart.X, cur.X), 0, _dragOverlay.ActualWidth);
        double y2 = Math.Clamp(Math.Max(_dragStart.Y, cur.Y), 0, _dragOverlay.ActualHeight);
        Canvas.SetLeft(_dragRubberBand, x);
        Canvas.SetTop(_dragRubberBand, y);
        _dragRubberBand.Width = Math.Max(0, x2 - x);
        _dragRubberBand.Height = Math.Max(0, y2 - y);
    }

    private void OnManualDragUp(object sender, System.Windows.Input.MouseButtonEventArgs e)
    {
        if (!_isDraggingManual) return;
        _isDraggingManual = false;
        _dragOverlay.ReleaseMouseCapture();
        _dragRubberBand.Visibility = Visibility.Collapsed;

        double w = _dragRubberBand.Width;
        double h = _dragRubberBand.Height;
        if (w < 6 || h < 6 || _dragOverlay.ActualWidth < 8 || _dragOverlay.ActualHeight < 8) return;

        double nx = Math.Clamp(Canvas.GetLeft(_dragRubberBand) / _dragOverlay.ActualWidth, 0, 1);
        double ny = Math.Clamp(Canvas.GetTop(_dragRubberBand) / _dragOverlay.ActualHeight, 0, 1);
        double nw = Math.Clamp(w / _dragOverlay.ActualWidth, 0.005, 1.0 - nx);
        double nh = Math.Clamp(h / _dragOverlay.ActualHeight, 0.005, 1.0 - ny);

        string label = L10n.Tr("Manual Box #{n}", new Dictionary<string, string> { ["n"] = (_manualFindings.Count + 1).ToString() });
        _manualFindings.Add(new SensitiveFinding(SensitiveInfoKind.Custom, label, nx, ny, nw, nh));
        _enabledKinds.Add(SensitiveInfoKind.Custom);
        _showOriginal = false;
        RebuildCategoryControls();
        RebuildItemsList();
        ReapplyRedaction();
    }

    private void ApplyCustomKeywords()
    {
        var patterns = SensitiveInfoDetector.ParseCustomPatternList(_customKeywordsBox.Text);
        _allFindings = SensitiveInfoDetector.Detect(_ocrBoxes, patterns);
        _excludedIds.Clear();
        _enabledKinds.Add(SensitiveInfoKind.Custom);
        RebuildCategoryControls();
        RebuildItemsList();
        ReapplyRedaction();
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

    private List<SensitiveFinding> AllCombinedFindings() => [.. _allFindings, .. _manualFindings];

    private static string KindDisplayName(SensitiveInfoKind kind) => kind switch
    {
        SensitiveInfoKind.ApiKey => L10n.Tr("API Key / Token"),
        SensitiveInfoKind.JwtToken => L10n.Tr("JWT / Bearer Token"),
        SensitiveInfoKind.Email => L10n.Tr("Email Address"),
        SensitiveInfoKind.Phone => L10n.Tr("Phone Number"),
        SensitiveInfoKind.IpAddress => L10n.Tr("IP Address"),
        SensitiveInfoKind.BankCard => L10n.Tr("Card Number"),
        SensitiveInfoKind.IdNumber => L10n.Tr("ID / SSN"),
        _ => L10n.Tr("Custom / Manual")
    };

    private void RebuildCategoryControls()
    {
        _categoriesPanel.Children.Clear();
        var combined = AllCombinedFindings();
        foreach (var kind in Enum.GetValues<SensitiveInfoKind>())
        {
            int count = combined.Count(f => f.Kind == kind);
            var captured = kind;
            var cb = new System.Windows.Controls.CheckBox
            {
                Content = $"{KindDisplayName(kind)}  ({count})",
                IsChecked = _enabledKinds.Contains(kind),
                Foreground = _palette.InkPrimary,
                FontFamily = StudioTheme.UiFont,
                FontSize = 12,
                Margin = new Thickness(0, 3, 0, 3)
            };
            cb.Checked += (_, _) => { _enabledKinds.Add(captured); RebuildItemsList(); ReapplyRedaction(); };
            cb.Unchecked += (_, _) => { _enabledKinds.Remove(captured); RebuildItemsList(); ReapplyRedaction(); };
            _categoriesPanel.Children.Add(cb);
        }
    }

    private void RebuildItemsList()
    {
        _itemsPanel.Children.Clear();
        var visible = AllCombinedFindings().Where(f => _enabledKinds.Contains(f.Kind)).ToList();
        if (_undoManualBtn is not null)
        {
            _undoManualBtn.Visibility = _manualFindings.Count > 0 ? Visibility.Visible : Visibility.Collapsed;
        }
        if (visible.Count == 0)
        {
            _itemsHeader.Visibility = Visibility.Collapsed;
            return;
        }
        int activeCount = visible.Count(f => !_excludedIds.Contains(f.StableId));
        _itemsHeader.Text = L10n.Tr("Detected Items ({count})", new Dictionary<string, string> { ["count"] = $"{activeCount}/{visible.Count}" });
        _itemsHeader.Visibility = Visibility.Visible;

        foreach (var f in visible.Take(16))
        {
            var id = f.StableId;
            string preview = f.Kind == SensitiveInfoKind.Custom ? f.MatchedText : MaskText(f.MatchedText);
            var cb = new System.Windows.Controls.CheckBox
            {
                Content = $"{KindDisplayName(f.Kind)} · {preview}",
                IsChecked = !_excludedIds.Contains(id),
                Foreground = _palette.InkPrimary,
                FontFamily = StudioTheme.MonoFont,
                FontSize = 11,
                Margin = new Thickness(0, 2, 0, 2)
            };
            cb.Checked += (_, _) => { _excludedIds.Remove(id); ReapplyRedaction(); };
            cb.Unchecked += (_, _) => { _excludedIds.Add(id); ReapplyRedaction(); };
            _itemsPanel.Children.Add(cb);
        }
    }

    private static string MaskText(string text)
    {
        var t = text.Trim();
        if (t.Length <= 6) return new string('•', Math.Max(4, t.Length));
        return $"{t[..4]}••••{t[^2..]}";
    }

    private async Task RunScanAsync()
    {
        var ocr = await WindowsOcrService.RecognizeAsync(_source, AppSettingsStore.Shared);
        _ocrBoxes = ocr.Boxes;
        var patterns = SensitiveInfoDetector.ParseCustomPatternList(_customKeywordsBox.Text);
        _allFindings = SensitiveInfoDetector.Detect(_ocrBoxes, patterns);
        _excludedIds.Clear();
        _engineFooter.Text = $"{ocr.EngineNote} · {ocr.ElapsedMs} ms";
        RebuildCategoryControls();
        RebuildItemsList();
        ReapplyRedaction();
    }

    private void ReapplyRedaction()
    {
        var active = AllCombinedFindings()
            .Where(f => _enabledKinds.Contains(f.Kind) && !_excludedIds.Contains(f.StableId))
            .ToList();
        _redacted = SensitiveInfoDetector.RedactImage(_source, active, _style);
        _previewImage.Source = Win32Interop.RgbaToBitmapSource(_showOriginal ? _source : _redacted);
        _badgeText.Text = active.Count == 0
            ? L10n.Tr("No sensitive data detected")
            : L10n.Tr("{count} sensitive items redacted", new Dictionary<string, string> { ["count"] = active.Count.ToString() });
        _badgeText.Foreground = active.Count == 0 ? _palette.Success : _palette.Danger;
        var visibleCount = AllCombinedFindings().Count(f => _enabledKinds.Contains(f.Kind));
        if (visibleCount > 0)
        {
            _itemsHeader.Text = L10n.Tr("Detected Items ({count})", new Dictionary<string, string> { ["count"] = $"{active.Count}/{visibleCount}" });
        }
    }
}
