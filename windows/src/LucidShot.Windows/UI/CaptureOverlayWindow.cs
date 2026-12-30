using System.Drawing;
using System.IO;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Shapes;
using LucidShot.Core;
using LucidShot.Windows.Native;
using LucidShot.Windows.Theme;
using Brush = System.Windows.Media.Brush;
using Brushes = System.Windows.Media.Brushes;
using Color = System.Windows.Media.Color;
using KeyEventArgs = System.Windows.Input.KeyEventArgs;
using MouseEventArgs = System.Windows.Input.MouseEventArgs;
using Point = System.Windows.Point;
using Rectangle = System.Drawing.Rectangle;

namespace LucidShot.Windows.UI;

public enum WinAnnotationTool { None, Rect, Ellipse, Arrow, Brush, Highlighter, Step, Text, Mosaic }

public sealed record CaptureCompletion(
    string Action, // copy, save, drive, pin, beautify, ocr, translate, ai, record_mp4, record_gif
    RgbaImage Image,
    Rectangle ScreenRegion);

/// <summary>
/// Full virtual-desktop frozen capture overlay with smart Win32 window snapping, 8x pixel magnifier + HEX copy,
/// live vector/mosaic annotations, and a floating frosted action dock.
/// </summary>
public sealed class CaptureOverlayWindow : Window
{
    private readonly Rectangle _virtualBounds;
    private readonly RgbaImage _frozenRgba;
    private readonly BitmapSource _frozenBitmap;
    private readonly List<Win32Rect> _windowRects;
    private readonly Action<CaptureCompletion> _onComplete;

    private readonly Canvas _rootCanvas = new();
    private readonly System.Windows.Shapes.Path _dimMask;
    private readonly System.Windows.Shapes.Rectangle _selBorder;
    private readonly Canvas _annotationLayer = new();
    private readonly Border _dimBadge;
    private readonly TextBlock _dimLabel = new();
    private readonly Border _magnifierBox;
    private readonly System.Windows.Controls.Image _magnifierImage = new();
    private readonly TextBlock _magnifierHex = new();
    private readonly Border _toolbarDock;

    private bool _snapEnabled = AppSettingsStore.Shared.Data.EnableAutoSnap;
    private bool _hasSelection;
    private bool _isDraggingSelection;
    private bool _isDrawingAnnotation;
    private Point _dragStart;
    private Rect _selectionRect = Rect.Empty;
    private WinAnnotationTool _activeTool = WinAnnotationTool.None;
    private Color _strokeColor = Color.FromRgb(0xE1, 0x1D, 0x48);
    private int _stepCounter = 1;
    private readonly Stack<UIElement> _annotations = new();
    private UIElement? _activeElement;
    private Polyline? _activePolyline;
    private Point _annoStart;
    private string _currentHex = "#1D6BF2";

    public static Rect? LastSelectionRect { get; private set; }

    public CaptureOverlayWindow(Action<CaptureCompletion> onComplete)
    {
        _onComplete = onComplete;
        _virtualBounds = Win32Interop.GetVirtualScreenBounds();
        _frozenRgba = Win32Interop.CaptureScreenRegion(_virtualBounds);
        _frozenBitmap = Win32Interop.RgbaToBitmapSource(_frozenRgba);
        _windowRects = Win32Interop.EnumerateVisibleWindows(IntPtr.Zero);

        WindowStyle = WindowStyle.None;
        ResizeMode = ResizeMode.NoResize;
        AllowsTransparency = false;
        Topmost = true;
        ShowInTaskbar = false;
        Left = _virtualBounds.Left;
        Top = _virtualBounds.Top;
        Width = _virtualBounds.Width;
        Height = _virtualBounds.Height;
        Cursor = System.Windows.Input.Cursors.Cross;

        var bgImage = new System.Windows.Controls.Image
        {
            Source = _frozenBitmap,
            Width = _virtualBounds.Width,
            Height = _virtualBounds.Height,
            Stretch = Stretch.Fill
        };
        _rootCanvas.Children.Add(bgImage);

        _dimMask = new System.Windows.Shapes.Path
        {
            Fill = new SolidColorBrush(Color.FromArgb(110, 0, 0, 0)),
            IsHitTestVisible = false
        };
        _rootCanvas.Children.Add(_dimMask);

        _annotationLayer.IsHitTestVisible = false;
        _rootCanvas.Children.Add(_annotationLayer);

        _selBorder = new System.Windows.Shapes.Rectangle
        {
            Stroke = StudioTheme.BrushOf(0x25, 0x63, 0xEB),
            StrokeThickness = 2,
            Visibility = Visibility.Collapsed,
            IsHitTestVisible = false
        };
        _rootCanvas.Children.Add(_selBorder);

        _dimLabel.Foreground = Brushes.White;
        _dimLabel.FontFamily = StudioTheme.MonoFont;
        _dimLabel.FontSize = 11.5;
        _dimLabel.FontWeight = FontWeights.SemiBold;
        _dimBadge = new Border
        {
            Background = StudioTheme.BrushOf(15, 23, 42, 224),
            CornerRadius = new CornerRadius(10),
            Padding = new Thickness(9, 3, 9, 3),
            Child = _dimLabel,
            Visibility = Visibility.Collapsed,
            IsHitTestVisible = false
        };
        _rootCanvas.Children.Add(_dimBadge);

        _magnifierImage.Width = 96;
        _magnifierImage.Height = 64;
        RenderOptions.SetBitmapScalingMode(_magnifierImage, BitmapScalingMode.NearestNeighbor);
        _magnifierHex.Foreground = Brushes.White;
        _magnifierHex.FontFamily = StudioTheme.MonoFont;
        _magnifierHex.FontSize = 11;
        _magnifierHex.HorizontalAlignment = System.Windows.HorizontalAlignment.Center;
        _magnifierHex.Margin = new Thickness(0, 4, 0, 0);

        var magStack = new StackPanel();
        magStack.Children.Add(new Border
        {
            BorderBrush = Brushes.White,
            BorderThickness = new Thickness(1.5),
            CornerRadius = new CornerRadius(6),
            ClipToBounds = true,
            Child = _magnifierImage
        });
        magStack.Children.Add(_magnifierHex);
        _magnifierBox = new Border
        {
            Background = StudioTheme.BrushOf(15, 23, 42, 232),
            CornerRadius = new CornerRadius(10),
            Padding = new Thickness(6),
            Child = magStack,
            Visibility = AppSettingsStore.Shared.Data.ShowMagnifier ? Visibility.Visible : Visibility.Collapsed,
            IsHitTestVisible = false
        };
        _rootCanvas.Children.Add(_magnifierBox);

        _toolbarDock = BuildToolbarDock();
        _toolbarDock.Visibility = Visibility.Collapsed;
        _rootCanvas.Children.Add(_toolbarDock);

        Content = _rootCanvas;
        UpdateDimMask(Rect.Empty);

        MouseLeftButtonDown += OnMouseDown;
        MouseMove += OnMouseMove;
        MouseLeftButtonUp += OnMouseUp;
        MouseRightButtonDown += (_, _) => Close();
        KeyDown += OnOverlayKeyDown;
    }

    private Border BuildToolbarDock()
    {
        var p = StudioTheme.Palette();
        var outer = new StackPanel { Orientation = System.Windows.Controls.Orientation.Vertical };

        // Row 1: Annotation tools + colors + undo
        var row1 = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal };
        row1.Children.Add(ToolBtn(p, "▭ R", L10n.Tr("Rectangle (Hold Shift for Square)  R"), () => _activeTool = WinAnnotationTool.Rect));
        row1.Children.Add(ToolBtn(p, "◯ C", L10n.Tr("Ellipse (Hold Shift for Circle)  C"), () => _activeTool = WinAnnotationTool.Ellipse));
        row1.Children.Add(ToolBtn(p, "↗ V", L10n.Tr("Arrow (5 Styles)  V"), () => _activeTool = WinAnnotationTool.Arrow));
        row1.Children.Add(ToolBtn(p, "✎ B", L10n.Tr("Freehand Brush  B"), () => _activeTool = WinAnnotationTool.Brush));
        row1.Children.Add(ToolBtn(p, "🖍 H", L10n.Tr("Highlighter  H"), () => _activeTool = WinAnnotationTool.Highlighter));
        row1.Children.Add(ToolBtn(p, "① N", L10n.Tr("Step Numbers ①②③  N"), () => _activeTool = WinAnnotationTool.Step));
        row1.Children.Add(ToolBtn(p, "▦ M", L10n.Tr("Pixel Mosaic  M"), () => _activeTool = WinAnnotationTool.Mosaic));
        row1.Children.Add(ToolBtn(p, "↶", L10n.Tr("Undo Annotation  ⌘Z"), UndoAnnotation));

        // Color dots
        Color[] swatches =
        [
            Color.FromRgb(0xE1, 0x1D, 0x48),
            Color.FromRgb(0xFA, 0xCC, 0x15),
            Color.FromRgb(0x05, 0x96, 0x69),
            Color.FromRgb(0x1D, 0x6B, 0xF2),
            Color.FromRgb(0x0F, 0x17, 0x2A)
        ];
        foreach (var col in swatches)
        {
            var dot = new System.Windows.Controls.Button
            {
                Width = 18,
                Height = 18,
                Margin = new Thickness(3, 0, 3, 0),
                Background = new SolidColorBrush(col),
                BorderBrush = Brushes.White,
                BorderThickness = new Thickness(1.5),
                Cursor = System.Windows.Input.Cursors.Hand
            };
            dot.Resources.Add(typeof(Border), StudioTheme.RoundedBorderStyle(9));
            dot.Click += (_, _) => _strokeColor = col;
            row1.Children.Add(dot);
        }

        // Row 2: Action buttons (Pin, Beautify, Record MP4/GIF, OCR, Translate, AI, Drive, Save, Copy)
        var row2 = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal, Margin = new Thickness(0, 6, 0, 0) };
        row2.Children.Add(ActionBtn(p, L10n.Tr("Pin") + " (P)", () => Finish("pin")));
        row2.Children.Add(ActionBtn(p, L10n.Tr("Beautify") + " (U)", () => Finish("beautify")));
        row2.Children.Add(ActionBtn(p, "MP4 (Y)", () => Finish("record_mp4")));
        row2.Children.Add(ActionBtn(p, "GIF (I)", () => Finish("record_gif")));
        row2.Children.Add(ActionBtn(p, "OCR (O)", () => Finish("ocr")));
        row2.Children.Add(ActionBtn(p, L10n.Tr("Translate") + " (L)", () => Finish("translate")));
        row2.Children.Add(ActionBtn(p, "AI (A)", () => Finish("ai")));
        row2.Children.Add(ActionBtn(p, "Drive (G)", () => Finish("drive")));
        row2.Children.Add(ActionBtn(p, L10n.Tr("Save") + " (S)", () => Finish("save")));

        var copyBtn = StudioTheme.PrimaryButton(p, L10n.Tr("Copy") + " ↵", () => Finish("copy"), compact: true);
        copyBtn.Margin = new Thickness(4, 0, 0, 0);
        row2.Children.Add(copyBtn);

        outer.Children.Add(row1);
        outer.Children.Add(row2);

        return new Border
        {
            Background = p.SurfaceElevated,
            BorderBrush = p.BorderStrong,
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(12),
            Padding = new Thickness(10, 8, 10, 8),
            Child = outer
        };
    }

    private static System.Windows.Controls.Button ToolBtn(StudioPalette p, string text, string tip, Action onClick)
    {
        var b = StudioTheme.SecondaryButton(p, text, onClick, compact: true);
        b.ToolTip = tip;
        b.Margin = new Thickness(2, 0, 2, 0);
        b.Padding = new Thickness(7, 4, 7, 4);
        return b;
    }

    private static System.Windows.Controls.Button ActionBtn(StudioPalette p, string text, Action onClick)
    {
        var b = StudioTheme.SecondaryButton(p, text, onClick, compact: true);
        b.Margin = new Thickness(2, 0, 2, 0);
        b.Padding = new Thickness(8, 4, 8, 4);
        return b;
    }

    private void OnMouseDown(object sender, MouseButtonEventArgs e)
    {
        var pt = e.GetPosition(_rootCanvas);
        if (_hasSelection && _activeTool != WinAnnotationTool.None && _selectionRect.Contains(pt))
        {
            StartAnnotation(pt);
            return;
        }
        if (_hasSelection && IsOverToolbar(pt)) return;

        _hasSelection = false;
        _isDraggingSelection = true;
        _dragStart = pt;
        _toolbarDock.Visibility = Visibility.Collapsed;
        _annotationLayer.Children.Clear();
        _annotations.Clear();
        _stepCounter = 1;
        CaptureMouse();
    }

    private void OnMouseMove(object sender, MouseEventArgs e)
    {
        var pt = e.GetPosition(_rootCanvas);

        if (!_hasSelection)
        {
            UpdateMagnifier(pt);
        }

        if (_isDrawingAnnotation)
        {
            UpdateAnnotation(pt);
            return;
        }

        if (_isDraggingSelection)
        {
            var r = MakeNormalizedRect(_dragStart, pt);
            ApplySelectionRect(r, showToolbar: false);
            return;
        }

        if (!_hasSelection && _snapEnabled)
        {
            int sx = _virtualBounds.Left + (int)pt.X;
            int sy = _virtualBounds.Top + (int)pt.Y;
            var hit = _windowRects.FirstOrDefault(w => sx >= w.Left && sx <= w.Right && sy >= w.Top && sy <= w.Bottom);
            if (hit.Width > 0 && hit.Height > 0)
            {
                var local = new Rect(
                    Math.Clamp(hit.Left - _virtualBounds.Left, 0, Width),
                    Math.Clamp(hit.Top - _virtualBounds.Top, 0, Height),
                    Math.Min(hit.Width, Width),
                    Math.Min(hit.Height, Height));
                ApplySelectionRect(local, showToolbar: false);
            }
        }
    }

    private void OnMouseUp(object sender, MouseButtonEventArgs e)
    {
        if (_isDrawingAnnotation)
        {
            _isDrawingAnnotation = false;
            _activeElement = null;
            _activePolyline = null;
            ReleaseMouseCapture();
            return;
        }

        if (_isDraggingSelection)
        {
            _isDraggingSelection = false;
            ReleaseMouseCapture();
            var pt = e.GetPosition(_rootCanvas);
            var r = MakeNormalizedRect(_dragStart, pt);
            if (r.Width < 12 || r.Height < 12)
            {
                // Click-to-select snapped window
                if (_selectionRect.Width >= 16 && _selectionRect.Height >= 16)
                {
                    r = _selectionRect;
                }
                else
                {
                    return;
                }
            }
            _hasSelection = true;
            LastSelectionRect = r;
            _magnifierBox.Visibility = Visibility.Collapsed;
            ApplySelectionRect(r, showToolbar: true);
        }
    }

    private void OnOverlayKeyDown(object sender, KeyEventArgs e)
    {
        if (e.Key == Key.Escape)
        {
            Close();
            return;
        }
        if (e.Key == Key.Tab)
        {
            _snapEnabled = !_snapEnabled;
            e.Handled = true;
            return;
        }
        if (e.Key == Key.Z && (Keyboard.Modifiers & ModifierKeys.Control) != 0)
        {
            UndoAnnotation();
            return;
        }

        if (!_hasSelection)
        {
            if (e.Key == Key.C)
            {
                try { System.Windows.Clipboard.SetText(_currentHex); } catch { }
                Close();
                return;
            }
            if (e.Key == Key.Q && LastSelectionRect is Rect last)
            {
                _hasSelection = true;
                _magnifierBox.Visibility = Visibility.Collapsed;
                ApplySelectionRect(last, showToolbar: true);
                return;
            }
            return;
        }

        switch (e.Key)
        {
            case Key.Enter: Finish("copy"); break;
            case Key.P: Finish("pin"); break;
            case Key.U: Finish("beautify"); break;
            case Key.Y: Finish("record_mp4"); break;
            case Key.I: Finish("record_gif"); break;
            case Key.O: Finish("ocr"); break;
            case Key.L: Finish("translate"); break;
            case Key.A: Finish("ai"); break;
            case Key.G: Finish("drive"); break;
            case Key.S: Finish("save"); break;
            case Key.R: _activeTool = WinAnnotationTool.Rect; break;
            case Key.C: _activeTool = WinAnnotationTool.Ellipse; break;
            case Key.V: _activeTool = WinAnnotationTool.Arrow; break;
            case Key.B: _activeTool = WinAnnotationTool.Brush; break;
            case Key.H: _activeTool = WinAnnotationTool.Highlighter; break;
            case Key.N: _activeTool = WinAnnotationTool.Step; break;
            case Key.M: _activeTool = WinAnnotationTool.Mosaic; break;
        }
    }

    private void StartAnnotation(Point pt)
    {
        _annoStart = pt;
        _isDrawingAnnotation = true;
        CaptureMouse();
        var brush = new SolidColorBrush(_strokeColor);

        switch (_activeTool)
        {
            case WinAnnotationTool.Step:
                var badge = new Border
                {
                    Width = 26,
                    Height = 26,
                    CornerRadius = new CornerRadius(13),
                    Background = brush,
                    BorderBrush = Brushes.White,
                    BorderThickness = new Thickness(2),
                    Child = new TextBlock
                    {
                        Text = (_stepCounter++).ToString(),
                        Foreground = Brushes.White,
                        FontWeight = FontWeights.Bold,
                        HorizontalAlignment = System.Windows.HorizontalAlignment.Center,
                        VerticalAlignment = VerticalAlignment.Center
                    }
                };
                Canvas.SetLeft(badge, pt.X - 13);
                Canvas.SetTop(badge, pt.Y - 13);
                _annotationLayer.Children.Add(badge);
                _annotations.Push(badge);
                _isDrawingAnnotation = false;
                ReleaseMouseCapture();
                break;

            case WinAnnotationTool.Rect:
                var rect = new System.Windows.Shapes.Rectangle { Stroke = brush, StrokeThickness = 3, RadiusX = 4, RadiusY = 4 };
                Canvas.SetLeft(rect, pt.X);
                Canvas.SetTop(rect, pt.Y);
                _annotationLayer.Children.Add(rect);
                _annotations.Push(rect);
                _activeElement = rect;
                break;

            case WinAnnotationTool.Ellipse:
                var ell = new Ellipse { Stroke = brush, StrokeThickness = 3 };
                Canvas.SetLeft(ell, pt.X);
                Canvas.SetTop(ell, pt.Y);
                _annotationLayer.Children.Add(ell);
                _annotations.Push(ell);
                _activeElement = ell;
                break;

            case WinAnnotationTool.Mosaic:
                var mos = new System.Windows.Shapes.Rectangle
                {
                    Fill = new SolidColorBrush(Color.FromArgb(235, 30, 41, 59)),
                    RadiusX = 3,
                    RadiusY = 3
                };
                Canvas.SetLeft(mos, pt.X);
                Canvas.SetTop(mos, pt.Y);
                _annotationLayer.Children.Add(mos);
                _annotations.Push(mos);
                _activeElement = mos;
                break;

            case WinAnnotationTool.Arrow:
                var line = new Line
                {
                    X1 = pt.X, Y1 = pt.Y, X2 = pt.X, Y2 = pt.Y,
                    Stroke = brush,
                    StrokeThickness = 4,
                    StrokeStartLineCap = PenLineCap.Round,
                    StrokeEndLineCap = PenLineCap.Triangle
                };
                _annotationLayer.Children.Add(line);
                _annotations.Push(line);
                _activeElement = line;
                break;

            case WinAnnotationTool.Brush:
            case WinAnnotationTool.Highlighter:
                var poly = new Polyline
                {
                    Stroke = _activeTool == WinAnnotationTool.Highlighter
                        ? new SolidColorBrush(Color.FromArgb(110, _strokeColor.R, _strokeColor.G, _strokeColor.B))
                        : brush,
                    StrokeThickness = _activeTool == WinAnnotationTool.Highlighter ? 16 : 3.5,
                    StrokeLineJoin = PenLineJoin.Round,
                    StrokeStartLineCap = PenLineCap.Round,
                    StrokeEndLineCap = PenLineCap.Round
                };
                poly.Points.Add(pt);
                _annotationLayer.Children.Add(poly);
                _annotations.Push(poly);
                _activePolyline = poly;
                break;
        }
    }

    private void UpdateAnnotation(Point pt)
    {
        if (_activePolyline is not null)
        {
            _activePolyline.Points.Add(pt);
            return;
        }
        if (_activeElement is Line line)
        {
            line.X2 = pt.X;
            line.Y2 = pt.Y;
            return;
        }
        if (_activeElement is FrameworkElement fe)
        {
            var r = MakeNormalizedRect(_annoStart, pt);
            Canvas.SetLeft(fe, r.X);
            Canvas.SetTop(fe, r.Y);
            fe.Width = r.Width;
            fe.Height = r.Height;
        }
    }

    private void UndoAnnotation()
    {
        if (_annotations.Count == 0) return;
        var last = _annotations.Pop();
        _annotationLayer.Children.Remove(last);
    }

    private void ApplySelectionRect(Rect r, bool showToolbar)
    {
        _selectionRect = r;
        UpdateDimMask(r);
        Canvas.SetLeft(_selBorder, r.X);
        Canvas.SetTop(_selBorder, r.Y);
        _selBorder.Width = r.Width;
        _selBorder.Height = r.Height;
        _selBorder.Visibility = Visibility.Visible;

        _dimLabel.Text = $"{(int)r.Width} × {(int)r.Height} px";
        Canvas.SetLeft(_dimBadge, r.X);
        Canvas.SetTop(_dimBadge, Math.Max(6, r.Y - 28));
        _dimBadge.Visibility = Visibility.Visible;

        if (showToolbar)
        {
            _toolbarDock.Measure(new System.Windows.Size(double.PositiveInfinity, double.PositiveInfinity));
            double tw = _toolbarDock.DesiredSize.Width;
            double th = _toolbarDock.DesiredSize.Height;
            double tx = Math.Clamp(r.Right - tw, 12, Math.Max(12, Width - tw - 12));
            double ty = (r.Bottom + th + 16 < Height) ? (r.Bottom + 10) : Math.Max(12, r.Top - th - 10);
            Canvas.SetLeft(_toolbarDock, tx);
            Canvas.SetTop(_toolbarDock, ty);
            _toolbarDock.Visibility = Visibility.Visible;
        }
    }

    private void UpdateDimMask(Rect hole)
    {
        var full = new RectangleGeometry(new Rect(0, 0, Width, Height));
        if (hole.IsEmpty || hole.Width < 2 || hole.Height < 2)
        {
            _dimMask.Data = full;
            return;
        }
        var combined = new CombinedGeometry(GeometryCombineMode.Exclude, full, new RectangleGeometry(hole));
        _dimMask.Data = combined;
    }

    private void UpdateMagnifier(Point pt)
    {
        if (_magnifierBox.Visibility != Visibility.Visible) return;
        int px = Math.Clamp((int)pt.X, 0, _frozenRgba.Width - 1);
        int py = Math.Clamp((int)pt.Y, 0, _frozenRgba.Height - 1);
        int idx = (py * _frozenRgba.Width + px) * 4;
        byte r = _frozenRgba.Pixels[idx];
        byte g = _frozenRgba.Pixels[idx + 1];
        byte b = _frozenRgba.Pixels[idx + 2];
        _currentHex = $"#{r:X2}{g:X2}{b:X2}";
        _magnifierHex.Text = $"{_currentHex} · C";

        int cropW = 16, cropH = 12;
        int cx = Math.Clamp(px - cropW / 2, 0, Math.Max(0, _frozenRgba.Width - cropW));
        int cy = Math.Clamp(py - cropH / 2, 0, Math.Max(0, _frozenRgba.Height - cropH));
        var patch = new RgbaImage(cropW, cropH);
        for (int y = 0; y < cropH; y++)
        {
            Buffer.BlockCopy(_frozenRgba.Pixels, ((cy + y) * _frozenRgba.Width + cx) * 4, patch.Pixels, y * cropW * 4, cropW * 4);
        }
        _magnifierImage.Source = Win32Interop.RgbaToBitmapSource(patch);

        double mx = (pt.X + 140 < Width) ? pt.X + 18 : pt.X - 130;
        double my = (pt.Y + 120 < Height) ? pt.Y + 18 : pt.Y - 110;
        Canvas.SetLeft(_magnifierBox, mx);
        Canvas.SetTop(_magnifierBox, my);
    }

    private bool IsOverToolbar(Point pt)
    {
        if (_toolbarDock.Visibility != Visibility.Visible) return false;
        double tx = Canvas.GetLeft(_toolbarDock);
        double ty = Canvas.GetTop(_toolbarDock);
        return new Rect(tx, ty, _toolbarDock.ActualWidth, _toolbarDock.ActualHeight).Contains(pt);
    }

    private static Rect MakeNormalizedRect(Point a, Point b) =>
        new(Math.Min(a.X, b.X), Math.Min(a.Y, b.Y), Math.Abs(b.X - a.X), Math.Abs(b.Y - a.Y));

    private void Finish(string action)
    {
        if (_selectionRect.Width < 2 || _selectionRect.Height < 2)
        {
            Close();
            return;
        }

        // Hide chrome and render composite (background + annotations) cleanly
        _dimMask.Visibility = Visibility.Collapsed;
        _selBorder.Visibility = Visibility.Collapsed;
        _dimBadge.Visibility = Visibility.Collapsed;
        _toolbarDock.Visibility = Visibility.Collapsed;
        _magnifierBox.Visibility = Visibility.Collapsed;
        UpdateLayout();

        var rtb = new RenderTargetBitmap((int)Width, (int)Height, 96, 96, PixelFormats.Pbgra32);
        rtb.Render(_rootCanvas);

        int sx = Math.Clamp((int)Math.Round(_selectionRect.X), 0, Math.Max(0, (int)Width - 2));
        int sy = Math.Clamp((int)Math.Round(_selectionRect.Y), 0, Math.Max(0, (int)Height - 2));
        int sw = Math.Clamp((int)Math.Round(_selectionRect.Width), 2, (int)Width - sx);
        int sh = Math.Clamp((int)Math.Round(_selectionRect.Height), 2, (int)Height - sy);

        var cropped = new CroppedBitmap(rtb, new Int32Rect(sx, sy, sw, sh));
        var finalRgba = Win32Interop.BitmapSourceToRgba(cropped);
        var screenRect = new Rectangle(_virtualBounds.Left + sx, _virtualBounds.Top + sy, sw, sh);

        Close();
        _onComplete(new CaptureCompletion(action, finalRgba, screenRect));
    }
}
