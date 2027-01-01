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

public enum WinAnnotationTool { None, Rect, Ellipse, Arrow, Brush, Highlighter, Step, Text, Mosaic, Blur }

public sealed record CaptureCompletion(
    string Action, // copy, save, drive, pin, beautify, redact, scroll, ocr, table, translate, ai, record_mp4, record_gif
    RgbaImage Image,
    Rectangle ScreenRegion);

/// <summary>
/// Full virtual-desktop frozen capture overlay with smart Win32 window snapping, 8x pixel magnifier + HEX copy,
/// circular/rectangular selection (X), live vector/text/mosaic/Gaussian-blur annotations, and floating frosted action dock.
/// </summary>
public sealed class CaptureOverlayWindow : Window
{
    private readonly Rectangle _virtualBounds;
    private readonly double _dpiScale;
    private readonly RgbaImage _frozenRgba;
    private readonly BitmapSource _frozenBitmap;
    private readonly List<Win32Rect> _windowRects;
    private readonly Action<CaptureCompletion> _onComplete;

    private readonly Canvas _rootCanvas = new();
    private readonly System.Windows.Shapes.Path _dimMask;
    private readonly System.Windows.Shapes.Rectangle _selRectBorder;
    private readonly Ellipse _selEllipseBorder;
    private readonly Canvas _annotationLayer = new();
    private readonly Border _dimBadge;
    private readonly TextBlock _dimLabel = new();
    private readonly Border _magnifierBox;
    private readonly System.Windows.Controls.Image _magnifierImage = new();
    private readonly TextBlock _magnifierHex = new();
    private readonly Border _toolbarDock;

    private bool _snapEnabled = AppSettingsStore.Shared.Data.EnableAutoSnap;
    private bool _isCircleSelection;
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
    private System.Windows.Controls.TextBox? _activeTextEditor;
    private Point _annoStart;
    private string _currentHex = "#1D6BF2";

    public static Rect? LastSelectionRect { get; private set; }

    public CaptureOverlayWindow(Action<CaptureCompletion> onComplete)
    {
        _onComplete = onComplete;
        _virtualBounds = Win32Interop.GetVirtualScreenBounds();
        _dpiScale = Win32Interop.GetDpiScaleForPoint(_virtualBounds.Left + 1, _virtualBounds.Top + 1);
        _frozenRgba = Win32Interop.CaptureScreenRegion(_virtualBounds);
        _frozenBitmap = Win32Interop.RgbaToBitmapSource(_frozenRgba);
        _windowRects = Win32Interop.EnumerateVisibleWindows(IntPtr.Zero);

        double dipLeft = _virtualBounds.Left / _dpiScale;
        double dipTop = _virtualBounds.Top / _dpiScale;
        double dipWidth = Math.Max(1.0, _virtualBounds.Width / _dpiScale);
        double dipHeight = Math.Max(1.0, _virtualBounds.Height / _dpiScale);

        WindowStyle = WindowStyle.None;
        ResizeMode = ResizeMode.NoResize;
        AllowsTransparency = false;
        Topmost = true;
        ShowInTaskbar = false;
        Left = dipLeft;
        Top = dipTop;
        Width = dipWidth;
        Height = dipHeight;
        Cursor = System.Windows.Input.Cursors.Cross;

        var bgImage = new System.Windows.Controls.Image
        {
            Source = _frozenBitmap,
            Width = dipWidth,
            Height = dipHeight,
            Stretch = Stretch.Fill
        };
        _rootCanvas.Children.Add(bgImage);

        SourceInitialized += (_, _) =>
        {
            Win32Interop.PositionOverlayPhysical(this, _virtualBounds);
        };

        _dimMask = new System.Windows.Shapes.Path
        {
            Fill = new SolidColorBrush(Color.FromArgb(110, 0, 0, 0)),
            IsHitTestVisible = false
        };
        _rootCanvas.Children.Add(_dimMask);

        _annotationLayer.IsHitTestVisible = false;
        _rootCanvas.Children.Add(_annotationLayer);

        _selRectBorder = new System.Windows.Shapes.Rectangle
        {
            Stroke = StudioTheme.BrushOf(0x25, 0x63, 0xEB),
            StrokeThickness = 2,
            Visibility = Visibility.Collapsed,
            IsHitTestVisible = false
        };
        _rootCanvas.Children.Add(_selRectBorder);

        _selEllipseBorder = new Ellipse
        {
            Stroke = StudioTheme.BrushOf(0x25, 0x63, 0xEB),
            StrokeThickness = 2,
            Visibility = Visibility.Collapsed,
            IsHitTestVisible = false
        };
        _rootCanvas.Children.Add(_selEllipseBorder);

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

        // Row 1: Shape toggle + all annotation tools + color swatches + undo
        var row1 = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal };
        row1.Children.Add(ToolBtn(p, "◯/▭ X", L10n.Tr("Toggle Circular / Rectangular Selection  X"), ToggleSelectionShape));
        row1.Children.Add(ToolBtn(p, "▭ R", L10n.Tr("Rectangle (Hold Shift for Square)  R"), () => _activeTool = WinAnnotationTool.Rect));
        row1.Children.Add(ToolBtn(p, "◯ C", L10n.Tr("Ellipse (Hold Shift for Circle)  C"), () => _activeTool = WinAnnotationTool.Ellipse));
        row1.Children.Add(ToolBtn(p, "↗ V", L10n.Tr("Arrow (5 Styles)  V"), () => _activeTool = WinAnnotationTool.Arrow));
        row1.Children.Add(ToolBtn(p, "✎ B", L10n.Tr("Freehand Brush  B"), () => _activeTool = WinAnnotationTool.Brush));
        row1.Children.Add(ToolBtn(p, "🖍 H", L10n.Tr("Highlighter  H"), () => _activeTool = WinAnnotationTool.Highlighter));
        row1.Children.Add(ToolBtn(p, "① N", L10n.Tr("Step Numbers ①②③  N"), () => _activeTool = WinAnnotationTool.Step));
        row1.Children.Add(ToolBtn(p, "T", L10n.Tr("Text Annotation  T"), () => _activeTool = WinAnnotationTool.Text));
        row1.Children.Add(ToolBtn(p, "▦ M", L10n.Tr("Pixel Mosaic  M"), () => _activeTool = WinAnnotationTool.Mosaic));
        row1.Children.Add(ToolBtn(p, "💧 F", L10n.Tr("Gaussian Blur  F"), () => _activeTool = WinAnnotationTool.Blur));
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

        // Row 2: Action buttons (Pin, Beautify, Redact, Scroll, MP4, GIF, OCR, Table, Translate, AI, Drive, Save, Copy)
        var row2 = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal, Margin = new Thickness(0, 6, 0, 0) };
        row2.Children.Add(ActionBtn(p, L10n.Tr("Pin") + " (P)", () => Finish("pin")));
        row2.Children.Add(ActionBtn(p, L10n.Tr("Beautify") + " (U)", () => Finish("beautify")));
        row2.Children.Add(ActionBtn(p, L10n.Tr("Redact") + " (Z)", () => Finish("redact")));
        row2.Children.Add(ActionBtn(p, L10n.Tr("Scroll") + " (W)", () => Finish("scroll")));
        row2.Children.Add(ActionBtn(p, "MP4 (Y)", () => Finish("record_mp4")));
        row2.Children.Add(ActionBtn(p, "GIF (I)", () => Finish("record_gif")));
        row2.Children.Add(ActionBtn(p, "OCR (O)", () => Finish("ocr")));
        row2.Children.Add(ActionBtn(p, L10n.Tr("Table") + " (E)", () => Finish("table")));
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

    private void ToggleSelectionShape()
    {
        _isCircleSelection = !_isCircleSelection;
        if (!_selectionRect.IsEmpty && _selectionRect.Width >= 2 && _selectionRect.Height >= 2)
        {
            ApplySelectionRect(_selectionRect, showToolbar: _hasSelection);
        }
    }

    private static System.Windows.Controls.Button ToolBtn(StudioPalette p, string text, string tip, Action onClick)
    {
        var b = StudioTheme.SecondaryButton(p, text, onClick, compact: true);
        b.ToolTip = tip;
        b.Margin = new Thickness(2, 0, 2, 0);
        b.Padding = new Thickness(6, 4, 6, 4);
        return b;
    }

    private static System.Windows.Controls.Button ActionBtn(StudioPalette p, string text, Action onClick)
    {
        var b = StudioTheme.SecondaryButton(p, text, onClick, compact: true);
        b.Margin = new Thickness(2, 0, 2, 0);
        b.Padding = new Thickness(7, 4, 7, 4);
        return b;
    }

    private void OnMouseDown(object sender, MouseButtonEventArgs e)
    {
        CommitPendingTextEditor();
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
            int sx = _virtualBounds.Left + (int)Math.Round(pt.X * _dpiScale);
            int sy = _virtualBounds.Top + (int)Math.Round(pt.Y * _dpiScale);
            var hit = _windowRects.FirstOrDefault(w => sx >= w.Left && sx <= w.Right && sy >= w.Top && sy <= w.Bottom);
            if (hit.Width > 0 && hit.Height > 0)
            {
                double lx = Math.Clamp((hit.Left - _virtualBounds.Left) / _dpiScale, 0, Width);
                double ly = Math.Clamp((hit.Top - _virtualBounds.Top) / _dpiScale, 0, Height);
                double lw = Math.Min(hit.Width / _dpiScale, Width - lx);
                double lh = Math.Min(hit.Height / _dpiScale, Height - ly);
                var local = new Rect(lx, ly, Math.Max(1, lw), Math.Max(1, lh));
                ApplySelectionRect(local, showToolbar: false);
            }
        }
    }

    private void OnMouseUp(object sender, MouseButtonEventArgs e)
    {
        if (_isDrawingAnnotation)
        {
            if ((_activeTool == WinAnnotationTool.Blur || _activeTool == WinAnnotationTool.Mosaic) && _activeElement is FrameworkElement fe)
            {
                var box = new Rect(Canvas.GetLeft(fe), Canvas.GetTop(fe), fe.Width, fe.Height);
                if (box.Width >= 6 && box.Height >= 6)
                {
                    var patch = BuildRedactedPatchImage(box, isBlur: _activeTool == WinAnnotationTool.Blur);
                    if (patch is not null)
                    {
                        _annotationLayer.Children.Remove(fe);
                        if (_annotations.Count > 0 && _annotations.Peek() == fe) _annotations.Pop();
                        Canvas.SetLeft(patch, box.X);
                        Canvas.SetTop(patch, box.Y);
                        _annotationLayer.Children.Add(patch);
                        _annotations.Push(patch);
                    }
                }
            }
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

    private System.Windows.Controls.Image? BuildRedactedPatchImage(Rect box, bool isBlur)
    {
        int x0 = Math.Clamp((int)Math.Round(box.X * _dpiScale), 0, Math.Max(0, _frozenRgba.Width - 2));
        int y0 = Math.Clamp((int)Math.Round(box.Y * _dpiScale), 0, Math.Max(0, _frozenRgba.Height - 2));
        int w = Math.Clamp((int)Math.Round(box.Width * _dpiScale), 2, _frozenRgba.Width - x0);
        int h = Math.Clamp((int)Math.Round(box.Height * _dpiScale), 2, _frozenRgba.Height - y0);
        if (w < 4 || h < 4) return null;

        var patch = new RgbaImage(w, h);
        for (int y = 0; y < h; y++)
        {
            Buffer.BlockCopy(_frozenRgba.Pixels, ((y0 + y) * _frozenRgba.Width + x0) * 4, patch.Pixels, y * w * 4, w * 4);
        }

        if (isBlur)
        {
            SensitiveInfoDetector.ApplyBoxBlur(patch, 0, 0, w, h, radius: (int)Math.Round(9 * _dpiScale));
        }
        else
        {
            int block = Math.Clamp((int)Math.Round(Math.Min(w, h) / 4.0), (int)Math.Round(8 * _dpiScale), (int)Math.Round(18 * _dpiScale));
            for (int by = 0; by < h; by += block)
            {
                int bh = Math.Min(block, h - by);
                for (int bx = 0; bx < w; bx += block)
                {
                    int bw = Math.Min(block, w - bx);
                    long rSum = 0, gSum = 0, bSum = 0;
                    int cnt = bw * bh;
                    for (int y = by; y < by + bh; y++)
                    {
                        for (int x = bx; x < bx + bw; x++)
                        {
                            int i = (y * w + x) * 4;
                            rSum += patch.Pixels[i];
                            gSum += patch.Pixels[i + 1];
                            bSum += patch.Pixels[i + 2];
                        }
                    }
                    byte r = (byte)(rSum / cnt), g = (byte)(gSum / cnt), b = (byte)(bSum / cnt);
                    for (int y = by; y < by + bh; y++)
                    {
                        for (int x = bx; x < bx + bw; x++)
                        {
                            int i = (y * w + x) * 4;
                            patch.Pixels[i] = r;
                            patch.Pixels[i + 1] = g;
                            patch.Pixels[i + 2] = b;
                            patch.Pixels[i + 3] = 255;
                        }
                    }
                }
            }
        }

        return new System.Windows.Controls.Image
        {
            Source = Win32Interop.RgbaToBitmapSource(patch),
            Width = box.Width,
            Height = box.Height,
            Stretch = Stretch.Fill
        };
    }

    private void OnOverlayKeyDown(object sender, KeyEventArgs e)
    {
        if (_activeTextEditor is not null)
        {
            if (e.Key == Key.Escape)
            {
                CancelPendingTextEditor();
                e.Handled = true;
            }
            return;
        }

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
        if (e.Key == Key.X)
        {
            ToggleSelectionShape();
            e.Handled = true;
            return;
        }
        if (e.Key == Key.Z && (Keyboard.Modifiers & ModifierKeys.Control) != 0)
        {
            UndoAnnotation();
            e.Handled = true;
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
            case Key.Z: Finish("redact"); break;
            case Key.W: Finish("scroll"); break;
            case Key.Y: Finish("record_mp4"); break;
            case Key.I: Finish("record_gif"); break;
            case Key.O: Finish("ocr"); break;
            case Key.E: Finish("table"); break;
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
            case Key.T: _activeTool = WinAnnotationTool.Text; break;
            case Key.M: _activeTool = WinAnnotationTool.Mosaic; break;
            case Key.F: _activeTool = WinAnnotationTool.Blur; break;
        }
    }

    private void StartAnnotation(Point pt)
    {
        _annoStart = pt;
        var brush = new SolidColorBrush(_strokeColor);

        if (_activeTool == WinAnnotationTool.Text)
        {
            var tb = new System.Windows.Controls.TextBox
            {
                MinWidth = 110,
                FontFamily = StudioTheme.UiFont,
                FontSize = 16,
                FontWeight = FontWeights.SemiBold,
                Foreground = brush,
                Background = new SolidColorBrush(Color.FromArgb(220, 255, 255, 255)),
                BorderBrush = brush,
                BorderThickness = new Thickness(1.5),
                Padding = new Thickness(5, 2, 5, 2)
            };
            Canvas.SetLeft(tb, pt.X);
            Canvas.SetTop(tb, pt.Y - 12);
            tb.KeyDown += (_, ke) =>
            {
                if (ke.Key == Key.Enter) { CommitPendingTextEditor(); ke.Handled = true; }
                else if (ke.Key == Key.Escape) { CancelPendingTextEditor(); ke.Handled = true; }
            };
            tb.LostFocus += (_, _) => CommitPendingTextEditor();
            _activeTextEditor = tb;
            _rootCanvas.Children.Add(tb);
            tb.Focus();
            return;
        }

        _isDrawingAnnotation = true;
        CaptureMouse();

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
            case WinAnnotationTool.Blur:
                var box = new System.Windows.Shapes.Rectangle
                {
                    Fill = _activeTool == WinAnnotationTool.Blur
                        ? new SolidColorBrush(Color.FromArgb(140, 148, 163, 184))
                        : new SolidColorBrush(Color.FromArgb(195, 30, 41, 59)),
                    Stroke = StudioTheme.BrushOf(0x25, 0x63, 0xEB),
                    StrokeThickness = 1,
                    RadiusX = 3,
                    RadiusY = 3
                };
                Canvas.SetLeft(box, pt.X);
                Canvas.SetTop(box, pt.Y);
                _annotationLayer.Children.Add(box);
                _annotations.Push(box);
                _activeElement = box;
                break;

            case WinAnnotationTool.Arrow:
                var arrowPath = new System.Windows.Shapes.Path
                {
                    Fill = brush,
                    Data = BuildVectorArrowGeometry(pt, pt)
                };
                _annotationLayer.Children.Add(arrowPath);
                _annotations.Push(arrowPath);
                _activeElement = arrowPath;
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

    private static Geometry BuildVectorArrowGeometry(Point start, Point end)
    {
        double dx = end.X - start.X;
        double dy = end.Y - start.Y;
        double len = Math.Sqrt(dx * dx + dy * dy);
        if (len < 3.0) return Geometry.Empty;

        double ux = dx / len;
        double uy = dy / len;
        double px = -uy;
        double py = ux;

        double headLen = Math.Clamp(len * 0.24, 14.0, 28.0);
        double headHalfW = headLen * 0.42;
        double shaftTailHalfW = 1.8;
        double shaftHeadHalfW = Math.Min(3.4, headHalfW * 0.44);
        double notchDist = headLen * 0.80;

        Point neck = new(end.X - ux * notchDist, end.Y - uy * notchDist);
        Point headBase = new(end.X - ux * headLen, end.Y - uy * headLen);

        var fig = new PathFigure
        {
            StartPoint = new Point(start.X + px * shaftTailHalfW, start.Y + py * shaftTailHalfW),
            IsClosed = true,
            IsFilled = true
        };
        fig.Segments.Add(new LineSegment(new Point(neck.X + px * shaftHeadHalfW, neck.Y + py * shaftHeadHalfW), true));
        fig.Segments.Add(new LineSegment(new Point(headBase.X + px * headHalfW, headBase.Y + py * headHalfW), true));
        fig.Segments.Add(new LineSegment(end, true));
        fig.Segments.Add(new LineSegment(new Point(headBase.X - px * headHalfW, headBase.Y - py * headHalfW), true));
        fig.Segments.Add(new LineSegment(new Point(neck.X - px * shaftHeadHalfW, neck.Y - py * shaftHeadHalfW), true));
        fig.Segments.Add(new LineSegment(new Point(start.X - px * shaftTailHalfW, start.Y - py * shaftTailHalfW), true));

        var geom = new PathGeometry();
        geom.Figures.Add(fig);
        return geom;
    }

    private void CommitPendingTextEditor()
    {
        if (_activeTextEditor is null) return;
        var editor = _activeTextEditor;
        _activeTextEditor = null;
        double x = Canvas.GetLeft(editor);
        double y = Canvas.GetTop(editor);
        string text = editor.Text.Trim();
        _rootCanvas.Children.Remove(editor);

        if (!string.IsNullOrEmpty(text))
        {
            var label = new TextBlock
            {
                Text = text,
                FontFamily = StudioTheme.UiFont,
                FontSize = 16,
                FontWeight = FontWeights.SemiBold,
                Foreground = editor.Foreground,
                Padding = new Thickness(4, 2, 4, 2)
            };
            Canvas.SetLeft(label, x);
            Canvas.SetTop(label, y);
            _annotationLayer.Children.Add(label);
            _annotations.Push(label);
        }
    }

    private void CancelPendingTextEditor()
    {
        if (_activeTextEditor is null) return;
        _rootCanvas.Children.Remove(_activeTextEditor);
        _activeTextEditor = null;
    }

    private void UpdateAnnotation(Point pt)
    {
        bool shift = (Keyboard.Modifiers & ModifierKeys.Shift) != 0;

        if (_activePolyline is not null)
        {
            _activePolyline.Points.Add(pt);
            return;
        }
        if (_activeElement is System.Windows.Shapes.Path arrowPath && _activeTool == WinAnnotationTool.Arrow)
        {
            var end = pt;
            if (shift)
            {
                double dx = pt.X - _annoStart.X;
                double dy = pt.Y - _annoStart.Y;
                double dist = Math.Sqrt(dx * dx + dy * dy);
                double snappedAngle = Math.Round(Math.Atan2(dy, dx) / (Math.PI / 4.0)) * (Math.PI / 4.0);
                end = new Point(_annoStart.X + Math.Cos(snappedAngle) * dist, _annoStart.Y + Math.Sin(snappedAngle) * dist);
            }
            arrowPath.Data = BuildVectorArrowGeometry(_annoStart, end);
            return;
        }
        if (_activeElement is FrameworkElement fe)
        {
            var end = pt;
            if (shift && (_activeTool == WinAnnotationTool.Rect || _activeTool == WinAnnotationTool.Ellipse))
            {
                double dx = pt.X - _annoStart.X;
                double dy = pt.Y - _annoStart.Y;
                double side = Math.Max(Math.Abs(dx), Math.Abs(dy));
                end = new Point(
                    _annoStart.X + (dx >= 0 ? side : -side),
                    _annoStart.Y + (dy >= 0 ? side : -side));
            }
            var r = MakeNormalizedRect(_annoStart, end);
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

        if (_isCircleSelection)
        {
            _selRectBorder.Visibility = Visibility.Collapsed;
            Canvas.SetLeft(_selEllipseBorder, r.X);
            Canvas.SetTop(_selEllipseBorder, r.Y);
            _selEllipseBorder.Width = r.Width;
            _selEllipseBorder.Height = r.Height;
            _selEllipseBorder.Visibility = Visibility.Visible;
        }
        else
        {
            _selEllipseBorder.Visibility = Visibility.Collapsed;
            Canvas.SetLeft(_selRectBorder, r.X);
            Canvas.SetTop(_selRectBorder, r.Y);
            _selRectBorder.Width = r.Width;
            _selRectBorder.Height = r.Height;
            _selRectBorder.Visibility = Visibility.Visible;
        }

        string shapeTag = _isCircleSelection ? " · ◯" : "";
        int physW = Math.Max(1, (int)Math.Round(r.Width * _dpiScale));
        int physH = Math.Max(1, (int)Math.Round(r.Height * _dpiScale));
        _dimLabel.Text = $"{physW} × {physH} px{shapeTag}";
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
        Geometry cutout = _isCircleSelection
            ? new EllipseGeometry(hole)
            : new RectangleGeometry(hole);
        var combined = new CombinedGeometry(GeometryCombineMode.Exclude, full, cutout);
        _dimMask.Data = combined;
    }

    private void UpdateMagnifier(Point pt)
    {
        if (_magnifierBox.Visibility != Visibility.Visible) return;
        int px = Math.Clamp((int)Math.Round(pt.X * _dpiScale), 0, _frozenRgba.Width - 1);
        int py = Math.Clamp((int)Math.Round(pt.Y * _dpiScale), 0, _frozenRgba.Height - 1);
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

    private static void ApplyEllipseAlphaMask(RgbaImage img)
    {
        double rx = img.Width / 2.0;
        double ry = img.Height / 2.0;
        if (rx <= 0.5 || ry <= 0.5) return;
        for (int y = 0; y < img.Height; y++)
        {
            double dy = (y + 0.5 - ry) / ry;
            for (int x = 0; x < img.Width; x++)
            {
                double dx = (x + 0.5 - rx) / rx;
                double d2 = dx * dx + dy * dy;
                if (d2 > 1.0)
                {
                    img.Pixels[(y * img.Width + x) * 4 + 3] = 0;
                }
            }
        }
    }

    private void Finish(string action)
    {
        CommitPendingTextEditor();
        if (_selectionRect.Width < 2 || _selectionRect.Height < 2)
        {
            Close();
            return;
        }

        _dimMask.Visibility = Visibility.Collapsed;
        _selRectBorder.Visibility = Visibility.Collapsed;
        _selEllipseBorder.Visibility = Visibility.Collapsed;
        _dimBadge.Visibility = Visibility.Collapsed;
        _toolbarDock.Visibility = Visibility.Collapsed;
        _magnifierBox.Visibility = Visibility.Collapsed;
        UpdateLayout();

        int rtbW = Math.Max(1, _virtualBounds.Width);
        int rtbH = Math.Max(1, _virtualBounds.Height);
        double rtbDpi = 96.0 * _dpiScale;
        var rtb = new RenderTargetBitmap(rtbW, rtbH, rtbDpi, rtbDpi, PixelFormats.Pbgra32);
        rtb.Render(_rootCanvas);

        int sx = Math.Clamp((int)Math.Round(_selectionRect.X * _dpiScale), 0, Math.Max(0, rtbW - 2));
        int sy = Math.Clamp((int)Math.Round(_selectionRect.Y * _dpiScale), 0, Math.Max(0, rtbH - 2));
        int sw = Math.Clamp((int)Math.Round(_selectionRect.Width * _dpiScale), 2, rtbW - sx);
        int sh = Math.Clamp((int)Math.Round(_selectionRect.Height * _dpiScale), 2, rtbH - sy);

        var cropped = new CroppedBitmap(rtb, new Int32Rect(sx, sy, sw, sh));
        var finalRgba = Win32Interop.BitmapSourceToRgba(cropped);
        if (_isCircleSelection)
        {
            ApplyEllipseAlphaMask(finalRgba);
        }
        var screenRect = new Rectangle(_virtualBounds.Left + sx, _virtualBounds.Top + sy, sw, sh);

        Close();
        _onComplete(new CaptureCompletion(action, finalRgba, screenRect));
    }
}
