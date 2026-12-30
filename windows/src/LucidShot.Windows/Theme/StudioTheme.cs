using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using LucidShot.Core;
using LucidShot.Windows.Native;
using Brush = System.Windows.Media.Brush;
using Brushes = System.Windows.Media.Brushes;
using Color = System.Windows.Media.Color;
using FontFamily = System.Windows.Media.FontFamily;

namespace LucidShot.Windows.Theme;

public sealed record StudioPalette(
    bool IsDark,
    SolidColorBrush CanvasBg,
    SolidColorBrush SidebarBg,
    SolidColorBrush SurfaceElevated,
    SolidColorBrush SurfaceWell,
    SolidColorBrush Divider,
    SolidColorBrush BorderSubtle,
    SolidColorBrush BorderStrong,
    SolidColorBrush InkPrimary,
    SolidColorBrush InkSecondary,
    SolidColorBrush InkMuted,
    SolidColorBrush Accent,
    SolidColorBrush AccentSoft,
    SolidColorBrush Success,
    SolidColorBrush Warning,
    SolidColorBrush Danger);

public static class StudioTheme
{
    public static readonly FontFamily UiFont = new("Segoe UI Variable Text, Segoe UI, Microsoft YaHei UI, Meiryo UI, Malgun Gothic");
    public static readonly FontFamily MonoFont = new("Cascadia Mono, Consolas, Courier New");

    public static bool ResolveDark(AppAppearanceMode mode) => mode switch
    {
        AppAppearanceMode.Dark => true,
        AppAppearanceMode.Light => false,
        _ => Win32Interop.IsSystemDarkTheme()
    };

    public static StudioPalette Palette(bool? forceDark = null)
    {
        bool dark = forceDark ?? ResolveDark(AppSettingsStore.Shared.AppearanceMode);
        if (dark)
        {
            return new StudioPalette(
                IsDark: true,
                CanvasBg: BrushOf(0x0E, 0x11, 0x17),
                SidebarBg: BrushOf(0x14, 0x18, 0x22),
                SurfaceElevated: BrushOf(0x1A, 0x1F, 0x2C),
                SurfaceWell: BrushOf(0x11, 0x15, 0x1E),
                Divider: BrushOf(0x28, 0x30, 0x42),
                BorderSubtle: BrushOf(0x2B, 0x34, 0x47),
                BorderStrong: BrushOf(0x3B, 0x47, 0x61),
                InkPrimary: BrushOf(0xF1, 0xF5, 0xF9),
                InkSecondary: BrushOf(0x94, 0xA3, 0xB8),
                InkMuted: BrushOf(0x64, 0x74, 0x8B),
                Accent: BrushOf(0x25, 0x63, 0xEB),
                AccentSoft: new SolidColorBrush(Color.FromArgb(46, 37, 99, 235)),
                Success: BrushOf(0x10, 0xB9, 0x81),
                Warning: BrushOf(0xF5, 0x9E, 0x0B),
                Danger: BrushOf(0xEF, 0x44, 0x44));
        }

        return new StudioPalette(
            IsDark: false,
            CanvasBg: BrushOf(0xF5, 0xF7, 0xFB),
            SidebarBg: BrushOf(0xEE, 0xF2, 0xF8),
            SurfaceElevated: BrushOf(0xFF, 0xFF, 0xFF),
            SurfaceWell: BrushOf(0xF1, 0xF5, 0xF9),
            Divider: BrushOf(0xE2, 0xE8, 0xF0),
            BorderSubtle: BrushOf(0xE2, 0xE8, 0xF0),
            BorderStrong: BrushOf(0xCB, 0xD5, 0xE1),
            InkPrimary: BrushOf(0x0F, 0x17, 0x2A),
            InkSecondary: BrushOf(0x47, 0x55, 0x69),
            InkMuted: BrushOf(0x64, 0x74, 0x8B),
            Accent: BrushOf(0x1D, 0x6B, 0xF2),
            AccentSoft: new SolidColorBrush(Color.FromArgb(30, 29, 107, 242)),
            Success: BrushOf(0x05, 0x96, 0x69),
            Warning: BrushOf(0xD9, 0x77, 0x06),
            Danger: BrushOf(0xDC, 0x26, 0x26));
    }

    public static void ApplyDirection(FrameworkElement el)
    {
        el.FlowDirection = L10n.CurrentLanguage.IsRightToLeft()
            ? System.Windows.FlowDirection.RightToLeft
            : System.Windows.FlowDirection.LeftToRight;
    }

    public static SolidColorBrush BrushOf(byte r, byte g, byte b, byte a = 255)
    {
        var br = new SolidColorBrush(Color.FromArgb(a, r, g, b));
        br.Freeze();
        return br;
    }

    public static Border Card(StudioPalette p, UIElement child, Thickness? padding = null) => new()
    {
        Background = p.SurfaceElevated,
        BorderBrush = p.BorderSubtle,
        BorderThickness = new Thickness(1),
        CornerRadius = new CornerRadius(12),
        Padding = padding ?? new Thickness(16),
        Child = child
    };

    public static System.Windows.Controls.Button PrimaryButton(StudioPalette p, string text, Action onClick, bool compact = false)
    {
        var btn = new System.Windows.Controls.Button
        {
            Content = text,
            Foreground = Brushes.White,
            Background = p.Accent,
            BorderThickness = new Thickness(0),
            FontFamily = UiFont,
            FontWeight = FontWeights.SemiBold,
            FontSize = compact ? 12 : 13,
            Padding = compact ? new Thickness(12, 6, 12, 6) : new Thickness(16, 9, 16, 9),
            Cursor = System.Windows.Input.Cursors.Hand
        };
        btn.Resources.Add(typeof(Border), RoundedBorderStyle(8));
        btn.Click += (_, _) => onClick();
        return btn;
    }

    public static System.Windows.Controls.Button SecondaryButton(StudioPalette p, string text, Action onClick, bool compact = false)
    {
        var btn = new System.Windows.Controls.Button
        {
            Content = text,
            Foreground = p.InkPrimary,
            Background = p.SurfaceElevated,
            BorderBrush = p.BorderStrong,
            BorderThickness = new Thickness(1),
            FontFamily = UiFont,
            FontWeight = FontWeights.Medium,
            FontSize = compact ? 11.5 : 12.5,
            Padding = compact ? new Thickness(10, 5, 10, 5) : new Thickness(14, 7, 14, 7),
            Cursor = System.Windows.Input.Cursors.Hand
        };
        btn.Resources.Add(typeof(Border), RoundedBorderStyle(7));
        btn.Click += (_, _) => onClick();
        return btn;
    }

    public static LinearGradientBrush BackdropBrush(BeautifyBackgroundPreset preset)
    {
        var (s, e) = preset.GradientStops();
        var g = new LinearGradientBrush(Color.FromRgb(s.R, s.G, s.B), Color.FromRgb(e.R, e.G, e.B), 45);
        g.Freeze();
        return g;
    }

    public static Style RoundedBorderStyle(double radius)
    {
        var style = new Style(typeof(Border));
        style.Setters.Add(new Setter(Border.CornerRadiusProperty, new CornerRadius(radius)));
        return style;
    }
}
