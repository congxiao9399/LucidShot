using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Media;
using LucidShot.Core;
using LucidShot.Windows.Native;
using LucidShot.Windows.Theme;
using Brushes = System.Windows.Media.Brushes;

namespace LucidShot.Windows.UI;

/// <summary>
/// Two-pane Beautify Studio matching macOS: 6 studio gradient backdrops, 5 aspect presets,
/// padding/corner-radius/shadow sliders, optional window chrome, and one-click export actions.
/// </summary>
public sealed class BeautifyWindow : Window
{
    private readonly RgbaImage _source;
    private readonly Action<RgbaImage> _onPin;
    private readonly Action<RgbaImage> _onDrive;
    private readonly Action<RgbaImage> _onSaveLocal;

    private BeautifyBackgroundPreset _backdrop = BeautifyBackgroundPreset.CobaltAurora;
    private BeautifyAspectPreset _aspect = BeautifyAspectPreset.Auto;
    private double _padding = 56;
    private double _cornerRadius = 16;
    private double _shadow = 0.70;
    private bool _showWindowBar = false;
    private string _watermarkText = "";
    private RgbaImage _rendered;
    private readonly System.Windows.Controls.Image _previewImage = new() { Stretch = Stretch.Uniform };
    private readonly Dictionary<BeautifyBackgroundPreset, Border> _backdropCards = new();
    private readonly Dictionary<BeautifyAspectPreset, System.Windows.Controls.Button> _aspectButtons = new();
    private readonly System.Windows.Controls.TextBox _watermarkBox = new();
    private TextBlock? _padVal, _radVal, _shdVal;

    public BeautifyWindow(
        RgbaImage source,
        Action<RgbaImage> onPin,
        Action<RgbaImage> onDrive,
        Action<RgbaImage> onSaveLocal,
        bool? forceDark = null,
        string initialWatermark = "")
    {
        _source = source;
        _onPin = onPin;
        _onDrive = onDrive;
        _onSaveLocal = onSaveLocal;
        _watermarkText = initialWatermark;
        _rendered = source;

        Title = L10n.Tr("LucidShot · Beautify Studio");
        Width = 960;
        Height = 660;
        MinWidth = 780;
        MinHeight = 560;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        Win32Interop.ApplyDarkTitleBar(this, forceDark);

        Content = BuildContent(forceDark);
        RefreshRender();
    }

    public UIElement BuildContent(bool? forceDark = null)
    {
        var p = StudioTheme.Palette(forceDark);
        var root = new Grid { Background = p.CanvasBg };
        StudioTheme.ApplyDirection(root);
        root.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        root.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1) });
        root.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(316) });

        // Left preview stage
        var stage = new Border
        {
            Background = p.SurfaceWell,
            Padding = new Thickness(28),
            Child = _previewImage
        };
        Grid.SetColumn(stage, 0);
        root.Children.Add(stage);

        var div = new Border { Background = p.Divider };
        Grid.SetColumn(div, 1);
        root.Children.Add(div);

        // Right controls dock
        var rightGrid = new Grid { Background = p.SidebarBg };
        rightGrid.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
        rightGrid.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1) });
        rightGrid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });

        var scrollStack = new StackPanel { Margin = new Thickness(18, 20, 18, 16) };
        scrollStack.Children.Add(new TextBlock
        {
            Text = L10n.Tr("Beautify Screenshot"),
            FontFamily = StudioTheme.UiFont,
            FontSize = 17,
            FontWeight = FontWeights.SemiBold,
            Foreground = p.InkPrimary
        });
        scrollStack.Children.Add(new TextBlock
        {
            Text = L10n.Tr("Rounded corners, drop shadow & studio backdrops"),
            FontFamily = StudioTheme.UiFont,
            FontSize = 12,
            Foreground = p.InkSecondary,
            TextWrapping = TextWrapping.Wrap,
            Margin = new Thickness(0, 3, 0, 16)
        });

        scrollStack.Children.Add(SectionLabel(p, L10n.Tr("Backdrop")));
        var swatchGrid = new UniformGrid { Columns = 2, Margin = new Thickness(0, 6, 0, 16) };
        _backdropCards.Clear();
        foreach (var preset in BeautifyPresetInfo.AllBackdrops)
        {
            var inner = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal };
            inner.Children.Add(new Border
            {
                Width = 22,
                Height = 22,
                CornerRadius = new CornerRadius(5),
                Background = StudioTheme.BackdropBrush(preset),
                BorderBrush = p.BorderStrong,
                BorderThickness = new Thickness(0.8),
                Margin = new Thickness(0, 0, 8, 0)
            });
            inner.Children.Add(new TextBlock
            {
                Text = preset.DisplayName(),
                FontFamily = StudioTheme.UiFont,
                FontSize = 11.5,
                FontWeight = FontWeights.Medium,
                Foreground = p.InkPrimary,
                VerticalAlignment = VerticalAlignment.Center
            });
            var card = new Border
            {
                Background = p.SurfaceElevated,
                BorderBrush = p.BorderSubtle,
                BorderThickness = new Thickness(1),
                CornerRadius = new CornerRadius(8),
                Padding = new Thickness(8, 6, 8, 6),
                Margin = new Thickness(0, 0, 6, 6),
                Cursor = System.Windows.Input.Cursors.Hand,
                Child = inner
            };
            var captured = preset;
            card.MouseLeftButtonDown += (_, _) => { _backdrop = captured; RefreshRender(); };
            _backdropCards[preset] = card;
            swatchGrid.Children.Add(card);
        }
        scrollStack.Children.Add(swatchGrid);

        scrollStack.Children.Add(SectionLabel(p, L10n.Tr("Aspect Ratio")));
        var aspectRow = new UniformGrid { Columns = 5, Margin = new Thickness(0, 6, 0, 16) };
        _aspectButtons.Clear();
        foreach (var a in BeautifyPresetInfo.AllAspects)
        {
            var captured = a;
            var b = StudioTheme.SecondaryButton(p, a.DisplayName(), () => { _aspect = captured; RefreshRender(); }, compact: true);
            b.Padding = new Thickness(4, 5, 4, 5);
            b.Margin = new Thickness(0, 0, 4, 0);
            _aspectButtons[a] = b;
            aspectRow.Children.Add(b);
        }
        scrollStack.Children.Add(aspectRow);

        scrollStack.Children.Add(SliderControl(p, L10n.Tr("Padding"), $"{(int)_padding} px", 0, 140, _padding, v =>
        {
            _padding = v;
            if (_padVal is not null) _padVal.Text = $"{(int)v} px";
            RefreshRender();
        }, out _padVal));

        scrollStack.Children.Add(SliderControl(p, L10n.Tr("Corner Radius"), $"{(int)_cornerRadius} px", 0, 36, _cornerRadius, v =>
        {
            _cornerRadius = v;
            if (_radVal is not null) _radVal.Text = $"{(int)v} px";
            RefreshRender();
        }, out _radVal));

        scrollStack.Children.Add(SliderControl(p, L10n.Tr("Shadow"), $"{(int)(_shadow * 100)}%", 0, 1.0, _shadow, v =>
        {
            _shadow = v;
            if (_shdVal is not null) _shdVal.Text = $"{(int)(v * 100)}%";
            RefreshRender();
        }, out _shdVal));

        var barCheck = new System.Windows.Controls.CheckBox
        {
            Content = L10n.Tr("macOS Window Titlebar"),
            IsChecked = _showWindowBar,
            Foreground = p.InkPrimary,
            FontFamily = StudioTheme.UiFont,
            FontSize = 12.5,
            Margin = new Thickness(0, 10, 0, 12)
        };
        barCheck.Checked += (_, _) => { _showWindowBar = true; RefreshRender(); };
        barCheck.Unchecked += (_, _) => { _showWindowBar = false; RefreshRender(); };
        scrollStack.Children.Add(barCheck);

        scrollStack.Children.Add(SectionLabel(p, L10n.Tr("Corner Watermark")));
        _watermarkBox.Text = _watermarkText;
        _watermarkBox.FontFamily = StudioTheme.UiFont;
        _watermarkBox.FontSize = 12;
        _watermarkBox.Padding = new Thickness(7, 5, 7, 5);
        _watermarkBox.Margin = new Thickness(0, 5, 0, 4);
        _watermarkBox.ToolTip = L10n.Tr("Optional signature (e.g. @yourhandle)");
        _watermarkBox.TextChanged += (_, _) =>
        {
            _watermarkText = _watermarkBox.Text;
            RefreshRender();
        };
        scrollStack.Children.Add(_watermarkBox);

        var scroller = new ScrollViewer { VerticalScrollBarVisibility = ScrollBarVisibility.Auto, Content = scrollStack };
        Grid.SetRow(scroller, 0);
        rightGrid.Children.Add(scroller);

        var hdiv = new Border { Background = p.Divider };
        Grid.SetRow(hdiv, 1);
        rightGrid.Children.Add(hdiv);

        // Fixed bottom export actions
        var bottom = new StackPanel { Margin = new Thickness(18, 12, 18, 14) };
        var copyBtn = StudioTheme.PrimaryButton(p, L10n.Tr("Copy Beautified Image"), () =>
        {
            Win32Interop.CopyRgbaToClipboard(_rendered);
            HistoryStore.Shared.AddCapture(_rendered.ToPngBytes(), _rendered.Width, _rendered.Height, L10n.Tr("Beautify"));
        });
        bottom.Children.Add(copyBtn);

        var secRow = new UniformGrid { Columns = 3, Margin = new Thickness(0, 8, 0, 0) };
        var pinBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Pin"), () => _onPin(_rendered), compact: true);
        pinBtn.Padding = new Thickness(4, 6, 4, 6);
        pinBtn.FontSize = 11.5;
        pinBtn.Margin = new Thickness(0, 0, 5, 0);
        var driveBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Save to Drive"), () => _onDrive(_rendered), compact: true);
        driveBtn.Padding = new Thickness(4, 6, 4, 6);
        driveBtn.FontSize = 11.5;
        driveBtn.Margin = new Thickness(0, 0, 5, 0);
        var localBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Save Local"), () => _onSaveLocal(_rendered), compact: true);
        localBtn.Padding = new Thickness(4, 6, 4, 6);
        localBtn.FontSize = 11.5;
        secRow.Children.Add(pinBtn);
        secRow.Children.Add(driveBtn);
        secRow.Children.Add(localBtn);
        bottom.Children.Add(secRow);

        Grid.SetRow(bottom, 2);
        rightGrid.Children.Add(bottom);

        Grid.SetColumn(rightGrid, 2);
        root.Children.Add(rightGrid);
        return root;
    }

    public void RefreshRender()
    {
        var p = StudioTheme.Palette();
        var baseImg = BeautifyEngine.Render(_source, new BeautifyOptions(
            Background: _backdrop,
            Padding: _padding,
            CornerRadius: _cornerRadius,
            ShadowStrength: _shadow,
            Aspect: _aspect,
            ShowWindowBar: _showWindowBar,
            WatermarkText: _watermarkText));
        _rendered = ApplyCornerWatermark(baseImg, _watermarkText, _backdrop);
        _previewImage.Source = Win32Interop.RgbaToBitmapSource(_rendered);

        foreach (var (preset, card) in _backdropCards)
        {
            bool sel = preset == _backdrop;
            card.BorderBrush = sel ? p.Accent : p.BorderSubtle;
            card.Background = sel ? p.AccentSoft : p.SurfaceElevated;
        }
        foreach (var (a, btn) in _aspectButtons)
        {
            bool sel = a == _aspect;
            btn.BorderBrush = sel ? p.Accent : p.BorderStrong;
            btn.Background = sel ? p.AccentSoft : p.SurfaceElevated;
        }
    }

    private static RgbaImage ApplyCornerWatermark(RgbaImage img, string watermark, BeautifyBackgroundPreset backdrop)
    {
        var trimmed = watermark?.Trim() ?? "";
        if (string.IsNullOrEmpty(trimmed)) return img;

        try
        {
            var bmpSrc = Win32Interop.RgbaToBitmapSource(img);
            bool darkBg = backdrop is BeautifyBackgroundPreset.ObsidianDark or BeautifyBackgroundPreset.CobaltAurora;
            double fontSize = Math.Clamp(img.Height * 0.024, 12.0, 20.0);
            var typeface = new Typeface(StudioTheme.UiFont, FontStyles.Normal, FontWeights.SemiBold, FontStretches.Normal);
            var ink = darkBg
                ? new SolidColorBrush(System.Windows.Media.Color.FromArgb(204, 255, 255, 255))
                : new SolidColorBrush(System.Windows.Media.Color.FromArgb(165, 15, 23, 42));
            var shadow = darkBg
                ? new SolidColorBrush(System.Windows.Media.Color.FromArgb(95, 0, 0, 0))
                : new SolidColorBrush(System.Windows.Media.Color.FromArgb(140, 255, 255, 255));

            var ftMain = new FormattedText(
                trimmed,
                System.Globalization.CultureInfo.CurrentUICulture,
                System.Windows.FlowDirection.LeftToRight,
                typeface,
                fontSize,
                ink,
                1.0);
            var ftShadow = new FormattedText(
                trimmed,
                System.Globalization.CultureInfo.CurrentUICulture,
                System.Windows.FlowDirection.LeftToRight,
                typeface,
                fontSize,
                shadow,
                1.0);

            double marginX = Math.Clamp(img.Width * 0.028, 16.0, 34.0);
            double marginY = Math.Clamp(img.Height * 0.024, 12.0, 24.0);
            double x = Math.Max(marginX, img.Width - marginX - ftMain.Width);
            double y = Math.Max(marginY, img.Height - marginY - ftMain.Height);

            var visual = new DrawingVisual();
            using (var dc = visual.RenderOpen())
            {
                dc.DrawImage(bmpSrc, new Rect(0, 0, img.Width, img.Height));
                dc.DrawText(ftShadow, new System.Windows.Point(x, y + 1));
                dc.DrawText(ftMain, new System.Windows.Point(x, y));
            }
            var rtb = new System.Windows.Media.Imaging.RenderTargetBitmap(img.Width, img.Height, 96, 96, PixelFormats.Pbgra32);
            rtb.Render(visual);
            return Win32Interop.BitmapSourceToRgba(rtb);
        }
        catch
        {
            return img;
        }
    }

    private static TextBlock SectionLabel(StudioPalette p, string text) => new()
    {
        Text = text,
        FontFamily = StudioTheme.UiFont,
        FontSize = 12,
        FontWeight = FontWeights.SemiBold,
        Foreground = p.InkSecondary
    };

    private static StackPanel SliderControl(
        StudioPalette p,
        string label,
        string initialText,
        double min,
        double max,
        double val,
        Action<double> onChanged,
        out TextBlock valueLabel)
    {
        var panel = new StackPanel { Margin = new Thickness(0, 0, 0, 12) };
        var row = new DockPanel();
        valueLabel = new TextBlock
        {
            Text = initialText,
            FontFamily = StudioTheme.MonoFont,
            FontSize = 11.5,
            Foreground = p.InkPrimary
        };
        DockPanel.SetDock(valueLabel, Dock.Right);
        row.Children.Add(valueLabel);
        row.Children.Add(new TextBlock
        {
            Text = label,
            FontFamily = StudioTheme.UiFont,
            FontSize = 12,
            Foreground = p.InkSecondary
        });
        var slider = new Slider { Minimum = min, Maximum = max, Value = val, Margin = new Thickness(0, 4, 0, 0) };
        slider.ValueChanged += (_, e) => onChanged(e.NewValue);
        panel.Children.Add(row);
        panel.Children.Add(slider);
        return panel;
    }
}
