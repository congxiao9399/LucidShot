using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using LucidShot.Core;
using LucidShot.Windows.Native;
using LucidShot.Windows.Theme;
using Brushes = System.Windows.Media.Brushes;
using KeyEventArgs = System.Windows.Input.KeyEventArgs;

namespace LucidShot.Windows.UI;

/// <summary>
/// Always-on-top floating pinned screenshot window with mouse-wheel zoom, Alt+wheel opacity,
/// click-through Ghost mode (X / global Alt+Shift+X), and quick context actions.
/// </summary>
public sealed class PinWindow : Window
{
    public static readonly List<PinWindow> ActivePins = [];

    private readonly RgbaImage _image;
    private bool _ghostMode;

    public PinWindow(
        RgbaImage image,
        Action<RgbaImage> onBeautify,
        Action<RgbaImage> onOcr,
        Action<RgbaImage> onTranslate,
        Action<RgbaImage> onAi,
        Action<RgbaImage> onSaveDrive,
        Action<RgbaImage> onSaveLocal,
        Action<RgbaImage>? onRedact = null,
        Action<RgbaImage>? onTable = null)
    {
        _image = image;
        WindowStyle = WindowStyle.None;
        AllowsTransparency = true;
        Background = Brushes.Transparent;
        Topmost = true;
        ShowInTaskbar = false;
        ResizeMode = ResizeMode.NoResize;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;

        double maxW = SystemParameters.PrimaryScreenWidth * 0.7;
        double maxH = SystemParameters.PrimaryScreenHeight * 0.7;
        double scale = Math.Min(1.0, Math.Min(maxW / Math.Max(1, image.Width), maxH / Math.Max(1, image.Height)));
        Width = Math.Max(120, image.Width * scale + 16);
        Height = Math.Max(90, image.Height * scale + 16);

        var imgView = new System.Windows.Controls.Image
        {
            Source = Win32Interop.RgbaToBitmapSource(image),
            Stretch = Stretch.Uniform
        };
        var frame = new Border
        {
            Margin = new Thickness(8),
            CornerRadius = new CornerRadius(10),
            ClipToBounds = true,
            BorderBrush = StudioTheme.BrushOf(37, 99, 235, 180),
            BorderThickness = new Thickness(1.5),
            Child = imgView
        };

        var menu = new ContextMenu();
        menu.Items.Add(MenuItemOf(L10n.Tr("Copy"), () => Win32Interop.CopyRgbaToClipboard(_image)));
        menu.Items.Add(MenuItemOf(L10n.Tr("Beautify"), () => onBeautify(_image)));
        if (onRedact is not null)
        {
            menu.Items.Add(MenuItemOf(L10n.Tr("Auto-Redact Sensitive Info"), () => onRedact(_image)));
        }
        menu.Items.Add(MenuItemOf("OCR", () => onOcr(_image)));
        if (onTable is not null)
        {
            menu.Items.Add(MenuItemOf(L10n.Tr("Extract Table (Excel / CSV)"), () => onTable(_image)));
        }
        menu.Items.Add(MenuItemOf(L10n.Tr("Translate"), () => onTranslate(_image)));
        menu.Items.Add(MenuItemOf(L10n.Tr("AI Vision Chat"), () => onAi(_image)));
        menu.Items.Add(new Separator());
        menu.Items.Add(MenuItemOf(L10n.Tr("Save to Drive"), () => onSaveDrive(_image)));
        menu.Items.Add(MenuItemOf(L10n.Tr("Save Local"), () => onSaveLocal(_image)));
        menu.Items.Add(MenuItemOf(L10n.Tr("Click-Through Ghost Mode (X)"), () => SetGhostMode(true)));
        menu.Items.Add(new Separator());
        menu.Items.Add(MenuItemOf(L10n.Tr("Close"), Close));
        frame.ContextMenu = menu;

        Content = frame;
        ActivePins.Add(this);
        Closed += (_, _) => ActivePins.Remove(this);

        MouseLeftButtonDown += (_, e) =>
        {
            if (e.ClickCount == 2) Close();
            else DragMove();
        };

        MouseWheel += (_, e) =>
        {
            if ((Keyboard.Modifiers & ModifierKeys.Alt) != 0)
            {
                Opacity = Math.Clamp(Opacity + (e.Delta > 0 ? 0.08 : -0.08), 0.2, 1.0);
            }
            else
            {
                double factor = e.Delta > 0 ? 1.08 : 0.92;
                Width = Math.Clamp(Width * factor, 100, SystemParameters.PrimaryScreenWidth * 0.95);
                Height = Math.Clamp(Height * factor, 80, SystemParameters.PrimaryScreenHeight * 0.95);
            }
        };

        KeyDown += (_, e) =>
        {
            if (e.Key == Key.Escape) Close();
            else if (e.Key == Key.X) SetGhostMode(!_ghostMode);
            else if (e.Key == Key.C && (Keyboard.Modifiers & ModifierKeys.Control) != 0) Win32Interop.CopyRgbaToClipboard(_image);
        };
    }

    public void SetGhostMode(bool enabled)
    {
        _ghostMode = enabled;
        Opacity = enabled ? 0.52 : 1.0;
        Win32Interop.SetClickThrough(this, enabled);
    }

    public static void ExitAllGhostModes()
    {
        foreach (var pin in ActivePins.ToList())
        {
            if (pin._ghostMode) pin.SetGhostMode(false);
        }
    }

    private static MenuItem MenuItemOf(string header, Action click)
    {
        var item = new MenuItem { Header = header };
        item.Click += (_, _) => click();
        return item;
    }
}
