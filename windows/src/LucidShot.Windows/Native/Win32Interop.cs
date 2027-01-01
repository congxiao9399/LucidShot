using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using LucidShot.Core;
using Microsoft.Win32;

namespace LucidShot.Windows.Native;

public readonly record struct Win32Rect(int Left, int Top, int Right, int Bottom)
{
    public int Width => Math.Max(0, Right - Left);
    public int Height => Math.Max(0, Bottom - Top);
}

public static class Win32Interop
{
    public const int WM_HOTKEY = 0x0312;
    public const uint MOD_ALT = 0x0001;
    public const uint MOD_CONTROL = 0x0002;
    public const uint MOD_SHIFT = 0x0004;
    public const uint MOD_NOREPEAT = 0x4000;

    public const int GWL_EXSTYLE = -20;
    public const int WS_EX_TRANSPARENT = 0x00000020;
    public const int WS_EX_TOOLWINDOW = 0x00000080;
    public const int WS_EX_LAYERED = 0x00080000;

    private const int DWMWA_EXTENDED_FRAME_BOUNDS = 9;
    private const int DWMWA_CLOAKED = 14;
    private const int DWMWA_USE_IMMERSIVE_DARK_MODE_BEFORE_20H1 = 19;
    private const int DWMWA_USE_IMMERSIVE_DARK_MODE = 20;
    private const int VK_LBUTTON = 0x01;
    private const uint MOUSEEVENTF_WHEEL = 0x0800;

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }

    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int X, Y; }

    private delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);

    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool UnregisterHotKey(IntPtr hWnd, int id);

    [DllImport("user32.dll")]
    private static extern void mouse_event(uint dwFlags, int dx, int dy, int dwData, UIntPtr dwExtraInfo);

    [DllImport("user32.dll")]
    private static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

    [DllImport("user32.dll")]
    private static extern bool IsWindowVisible(IntPtr hWnd);

    [DllImport("user32.dll")]
    private static extern bool IsIconic(IntPtr hWnd);

    [DllImport("user32.dll")]
    private static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);

    [DllImport("user32.dll")]
    public static extern bool GetCursorPos(out POINT lpPoint);

    [DllImport("user32.dll")]
    public static extern bool SetCursorPos(int X, int Y);

    [DllImport("user32.dll")]
    private static extern uint GetDpiForSystem();

    [DllImport("user32.dll")]
    private static extern IntPtr MonitorFromPoint(POINT pt, uint dwFlags);

    [DllImport("shcore.dll")]
    private static extern int GetDpiForMonitor(IntPtr hmonitor, int dpiType, out uint dpiX, out uint dpiY);

    [DllImport("user32.dll", SetLastError = true)]
    private static extern bool SetWindowPos(IntPtr hWnd, IntPtr hWndInsertAfter, int X, int Y, int cx, int cy, uint uFlags);

    [DllImport("kernel32.dll")]
    private static extern bool AttachConsole(int dwProcessId);

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern IntPtr GetStdHandle(int nStdHandle);

    [DllImport("kernel32.dll")]
    private static extern uint GetFileType(IntPtr hFile);

    [DllImport("user32.dll")]
    private static extern short GetAsyncKeyState(int vKey);

    [DllImport("user32.dll")]
    private static extern int GetWindowLong(IntPtr hWnd, int nIndex);

    [DllImport("user32.dll")]
    private static extern int SetWindowLong(IntPtr hWnd, int nIndex, int dwNewLong);

    [DllImport("dwmapi.dll")]
    private static extern int DwmGetWindowAttribute(IntPtr hwnd, int dwAttribute, out RECT pvAttribute, int cbAttribute);

    [DllImport("dwmapi.dll")]
    private static extern int DwmGetWindowAttribute(IntPtr hwnd, int dwAttribute, out int pvAttribute, int cbAttribute);

    [DllImport("dwmapi.dll")]
    private static extern int DwmSetWindowAttribute(IntPtr hwnd, int dwAttribute, ref int pvAttribute, int cbAttribute);

    public static bool IsLeftMouseDown() => (GetAsyncKeyState(VK_LBUTTON) & 0x8000) != 0;

    public static void SendMouseWheelScroll(int delta)
    {
        try { mouse_event(MOUSEEVENTF_WHEEL, 0, 0, delta, UIntPtr.Zero); } catch { }
    }

    /// <summary>
    /// Returns the system DPI scale factor (1.0 at 96 DPI, 1.25 at 120 DPI, 1.5 at 144 DPI, 2.0 at 192 DPI).
    /// </summary>
    public static double GetSystemDpiScale()
    {
        try
        {
            uint dpi = GetDpiForSystem();
            if (dpi >= 72 && dpi <= 480)
            {
                return Math.Clamp(dpi / 96.0, 1.0, 4.0);
            }
        }
        catch { }
        return 1.0;
    }

    /// <summary>
    /// Returns the per-monitor effective DPI scale at the given physical screen coordinate,
    /// falling back to system DPI on older builds.
    /// </summary>
    public static double GetDpiScaleForPoint(int physX, int physY)
    {
        try
        {
            const uint MONITOR_DEFAULTTONEAREST = 2;
            const int MDT_EFFECTIVE_DPI = 0;
            IntPtr hmon = MonitorFromPoint(new POINT { X = physX, Y = physY }, MONITOR_DEFAULTTONEAREST);
            if (hmon != IntPtr.Zero && GetDpiForMonitor(hmon, MDT_EFFECTIVE_DPI, out uint dpiX, out _) == 0 && dpiX >= 72 && dpiX <= 480)
            {
                return Math.Clamp(dpiX / 96.0, 1.0, 4.0);
            }
        }
        catch { }
        return GetSystemDpiScale();
    }

    /// <summary>
    /// Positions a topmost overlay window across exact physical virtual-desktop bounds (safe for mixed-DPI multi-monitor layouts).
    /// </summary>
    public static void PositionOverlayPhysical(Window window, Rectangle physicalBounds)
    {
        try
        {
            var hwnd = new WindowInteropHelper(window).Handle;
            if (hwnd == IntPtr.Zero) return;
            IntPtr HWND_TOPMOST = new(-1);
            const uint SWP_NOACTIVATE = 0x0010;
            SetWindowPos(hwnd, HWND_TOPMOST, physicalBounds.Left, physicalBounds.Top, physicalBounds.Width, physicalBounds.Height, SWP_NOACTIVATE);
        }
        catch { }
    }

    public static void TryAttachParentConsole()
    {
        try
        {
            const int STD_OUTPUT_HANDLE = -11;
            const uint FILE_TYPE_DISK = 0x0001;
            const uint FILE_TYPE_PIPE = 0x0003;

            IntPtr hOut = GetStdHandle(STD_OUTPUT_HANDLE);
            uint fileType = (hOut != IntPtr.Zero && hOut != new IntPtr(-1)) ? GetFileType(hOut) : 0;
            bool isRedirected = fileType == FILE_TYPE_DISK || fileType == FILE_TYPE_PIPE;

            if (!isRedirected && AttachConsole(-1))
            {
                var stdout = new StreamWriter(Console.OpenStandardOutput()) { AutoFlush = true };
                var stderr = new StreamWriter(Console.OpenStandardError()) { AutoFlush = true };
                Console.SetOut(stdout);
                Console.SetError(stderr);
            }
        }
        catch { }
    }

    public static RgbaImage LoadRgbaFromFile(string path)
    {
        using var bmp = new Bitmap(path);
        return BitmapToRgba(bmp);
    }

    /// <summary>
    /// Enable or disable native Windows 10/11 dark titlebar chrome to match Obsidian Dark / Light Frost theme.
    /// </summary>
    public static void ApplyDarkTitleBar(Window window, bool? forceDark = null)
    {
        void ApplyNow()
        {
            try
            {
                var hwnd = new WindowInteropHelper(window).Handle;
                if (hwnd == IntPtr.Zero) return;
                bool dark = forceDark ?? AppSettingsStore.Shared.AppearanceMode switch
                {
                    AppAppearanceMode.Dark => true,
                    AppAppearanceMode.Light => false,
                    _ => IsSystemDarkTheme()
                };
                int val = dark ? 1 : 0;
                if (DwmSetWindowAttribute(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE, ref val, sizeof(int)) != 0)
                {
                    DwmSetWindowAttribute(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE_BEFORE_20H1, ref val, sizeof(int));
                }
            }
            catch { }
        }

        if (new WindowInteropHelper(window).Handle != IntPtr.Zero)
        {
            ApplyNow();
        }
        else
        {
            window.SourceInitialized += (_, _) => ApplyNow();
        }
    }

    public static bool ParseHotkey(string shortcut, out uint modifiers, out uint vk)
    {
        modifiers = MOD_NOREPEAT;
        vk = 0;
        if (string.IsNullOrWhiteSpace(shortcut)) return false;

        var parts = shortcut.Split('+', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
        foreach (var raw in parts)
        {
            var token = raw.ToUpperInvariant();
            if (token is "ALT" or "OPTION") modifiers |= MOD_ALT;
            else if (token is "CTRL" or "CONTROL") modifiers |= MOD_CONTROL;
            else if (token is "SHIFT") modifiers |= MOD_SHIFT;
            else if (token.Length == 1 && token[0] is >= 'A' and <= 'Z') vk = (uint)token[0];
            else if (token.Length == 1 && token[0] is >= '0' and <= '9') vk = (uint)token[0];
            else if (Enum.TryParse<System.Windows.Forms.Keys>(raw, ignoreCase: true, out var parsed)) vk = (uint)parsed;
        }
        return vk != 0 && (modifiers & (MOD_ALT | MOD_CONTROL | MOD_SHIFT)) != 0;
    }

    public static void SetClickThrough(Window window, bool enabled)
    {
        var handle = new WindowInteropHelper(window).Handle;
        if (handle == IntPtr.Zero) return;
        int exStyle = GetWindowLong(handle, GWL_EXSTYLE);
        if (enabled)
            SetWindowLong(handle, GWL_EXSTYLE, exStyle | WS_EX_TRANSPARENT | WS_EX_LAYERED);
        else
            SetWindowLong(handle, GWL_EXSTYLE, exStyle & ~WS_EX_TRANSPARENT);
    }

    public static List<Win32Rect> EnumerateVisibleWindows(IntPtr excludeHandle)
    {
        var results = new List<Win32Rect>();
        EnumWindows((hWnd, _) =>
        {
            if (hWnd == excludeHandle || !IsWindowVisible(hWnd) || IsIconic(hWnd)) return true;
            if (DwmGetWindowAttribute(hWnd, DWMWA_CLOAKED, out int cloaked, sizeof(int)) == 0 && cloaked != 0)
                return true;

            RECT r;
            if (DwmGetWindowAttribute(hWnd, DWMWA_EXTENDED_FRAME_BOUNDS, out r, Marshal.SizeOf<RECT>()) != 0)
            {
                if (!GetWindowRect(hWnd, out r)) return true;
            }

            int w = r.Right - r.Left;
            int h = r.Bottom - r.Top;
            if (w >= 48 && h >= 36)
            {
                results.Add(new Win32Rect(r.Left, r.Top, r.Right, r.Bottom));
            }
            return true;
        }, IntPtr.Zero);
        return results;
    }

    public static Rectangle GetVirtualScreenBounds() => System.Windows.Forms.SystemInformation.VirtualScreen;

    public static RgbaImage CaptureScreenRegion(Rectangle region)
    {
        int w = Math.Max(1, region.Width);
        int h = Math.Max(1, region.Height);
        using var bmp = new Bitmap(w, h, System.Drawing.Imaging.PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(bmp))
        {
            g.CopyFromScreen(region.Left, region.Top, 0, 0, new System.Drawing.Size(w, h), CopyPixelOperation.SourceCopy);
        }
        return BitmapToRgba(bmp);
    }

    public static RgbaImage BitmapToRgba(Bitmap bmp)
    {
        int w = bmp.Width;
        int h = bmp.Height;
        var rect = new Rectangle(0, 0, w, h);
        var data = bmp.LockBits(rect, ImageLockMode.ReadOnly, System.Drawing.Imaging.PixelFormat.Format32bppArgb);
        try
        {
            int stride = Math.Abs(data.Stride);
            var bgra = new byte[stride * h];
            Marshal.Copy(data.Scan0, bgra, 0, bgra.Length);

            var rgba = new byte[w * h * 4];
            for (int y = 0; y < h; y++)
            {
                int srcRow = y * stride;
                int dstRow = y * w * 4;
                for (int x = 0; x < w; x++)
                {
                    int si = srcRow + x * 4;
                    int di = dstRow + x * 4;
                    rgba[di] = bgra[si + 2];     // R
                    rgba[di + 1] = bgra[si + 1]; // G
                    rgba[di + 2] = bgra[si];     // B
                    rgba[di + 3] = 255;          // A
                }
            }
            return new RgbaImage(w, h, rgba);
        }
        finally
        {
            bmp.UnlockBits(data);
        }
    }

    public static BitmapSource RgbaToBitmapSource(RgbaImage img)
    {
        int w = img.Width;
        int h = img.Height;
        var bgra = new byte[w * h * 4];
        var src = img.Pixels;
        for (int i = 0; i < src.Length; i += 4)
        {
            bgra[i] = src[i + 2];     // B
            bgra[i + 1] = src[i + 1]; // G
            bgra[i + 2] = src[i];     // R
            bgra[i + 3] = src[i + 3]; // A
        }
        var bs = BitmapSource.Create(w, h, 96, 96, PixelFormats.Bgra32, null, bgra, w * 4);
        bs.Freeze();
        return bs;
    }

    public static RgbaImage BitmapSourceToRgba(BitmapSource source)
    {
        var formatted = source.Format == PixelFormats.Bgra32
            ? source
            : new FormatConvertedBitmap(source, PixelFormats.Bgra32, null, 0);
        int w = formatted.PixelWidth;
        int h = formatted.PixelHeight;
        var bgra = new byte[w * h * 4];
        formatted.CopyPixels(bgra, w * 4, 0);
        var rgba = new byte[w * h * 4];
        for (int i = 0; i < bgra.Length; i += 4)
        {
            rgba[i] = bgra[i + 2];
            rgba[i + 1] = bgra[i + 1];
            rgba[i + 2] = bgra[i];
            rgba[i + 3] = bgra[i + 3];
        }
        return new RgbaImage(w, h, rgba);
    }

    public static byte[] BitmapSourceToPng(BitmapSource source)
    {
        var encoder = new PngBitmapEncoder();
        encoder.Frames.Add(BitmapFrame.Create(source));
        using var ms = new MemoryStream();
        encoder.Save(ms);
        return ms.ToArray();
    }

    public static RgbaImage? GetClipboardRgbaImage()
    {
        try
        {
            if (System.Windows.Clipboard.ContainsImage())
            {
                var src = System.Windows.Clipboard.GetImage();
                if (src is not null) return BitmapSourceToRgba(src);
            }
        }
        catch { }
        return null;
    }

    public static void CopyRgbaToClipboard(RgbaImage img)
    {
        try
        {
            System.Windows.Clipboard.SetImage(RgbaToBitmapSource(img));
        }
        catch { }
    }

    public static bool IsLaunchAtLoginEnabled()
    {
        try
        {
            using var key = Registry.CurrentUser.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Run", false);
            return key?.GetValue("LucidShot") is string val && !string.IsNullOrWhiteSpace(val);
        }
        catch { return false; }
    }

    public static void SetLaunchAtLogin(bool enabled)
    {
        try
        {
            using var key = Registry.CurrentUser.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Run", true);
            if (key is null) return;
            if (enabled)
            {
                var exe = Environment.ProcessPath;
                if (!string.IsNullOrWhiteSpace(exe))
                {
                    key.SetValue("LucidShot", $"\"{exe}\"");
                }
            }
            else
            {
                key.DeleteValue("LucidShot", false);
            }
        }
        catch { }
    }

    public static bool IsSystemDarkTheme()
    {
        try
        {
            using var key = Registry.CurrentUser.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", false);
            return key?.GetValue("AppsUseLightTheme") is int v && v == 0;
        }
        catch { return false; }
    }
}
