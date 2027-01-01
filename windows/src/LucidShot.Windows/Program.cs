using System.IO;
using System.Reflection;
using System.Windows;
using LucidShot.Core;
using LucidShot.Windows.Native;
using LucidShot.Windows.Tray;
using LucidShot.Windows.UI;

namespace LucidShot.Windows;

public static class Program
{
    private static Mutex? _singleInstanceMutex;

    [STAThread]
    public static int Main(string[] args)
    {
        if (TryHandleCli(args, out int cliExitCode))
        {
            try
            {
                Console.Out.Flush();
                Console.Error.Flush();
            }
            catch { }
            return cliExitCode;
        }

        // Headless CI snapshot mode: LucidShot.exe --snapshot <dir>
        int snapIdx = Array.IndexOf(args, "--snapshot");
        if (snapIdx >= 0 && snapIdx + 1 < args.Length)
        {
            var app = new System.Windows.Application { ShutdownMode = ShutdownMode.OnExplicitShutdown };
            try
            {
                SnapshotRunner.RunAndExit(args[snapIdx + 1]);
                return 0;
            }
            catch (Exception ex)
            {
                try { File.WriteAllText(Path.Combine(args[snapIdx + 1], "snapshot_error.txt"), ex.ToString()); } catch { }
                Console.Error.WriteLine($"Snapshot error: {ex}");
                return 1;
            }
            finally
            {
                app.Shutdown();
            }
        }

        _singleInstanceMutex = new Mutex(true, @"Local\io.github.congxiao9399.LucidShot.SingleInstance", out bool createdNew);
        if (!createdNew)
        {
            return 0;
        }

        try
        {
            // Ensure default English (or persisted preference) is loaded before UI initializes
            _ = AppSettingsStore.Shared;

            var app = new System.Windows.Application
            {
                ShutdownMode = ShutdownMode.OnExplicitShutdown
            };

            TrayAppController? tray = null;
            app.Startup += (_, _) =>
            {
                tray = new TrayAppController();
                // Show Settings on first launch or when --settings is passed
                if (args.Contains("--settings") || !File.Exists(AppSettingsStore.Shared.SettingsPath))
                {
                    tray.OpenSettings(SettingsSection.General);
                }
            };
            app.Exit += (_, _) => tray?.Dispose();
            return app.Run();
        }
        finally
        {
            _singleInstanceMutex?.ReleaseMutex();
            _singleInstanceMutex?.Dispose();
        }
    }

    private static bool TryHandleCli(string[] args, out int exitCode)
    {
        exitCode = 0;
        if (args.Length == 0) return false;
        string cmd = args[0].Trim().ToLowerInvariant();

        if (cmd is "--version" or "-v" or "version")
        {
            Win32Interop.TryAttachParentConsole();
            var v = Assembly.GetExecutingAssembly().GetName().Version;
            var verStr = v is not null ? $"{v.Major}.{v.Minor}.{v.Build}" : "1.3.1";
            Console.WriteLine($"LucidShot {verStr} (win-x64)");
            return true;
        }

        if (cmd is "--help" or "-h" or "help")
        {
            Win32Interop.TryAttachParentConsole();
            Console.WriteLine("LucidShot CLI (Windows)");
            Console.WriteLine();
            Console.WriteLine("Usage:");
            Console.WriteLine("  LucidShot.exe                                       Launch background tray app");
            Console.WriteLine("  LucidShot.exe --settings                            Open Settings window");
            Console.WriteLine("  LucidShot.exe --version                             Show app version");
            Console.WriteLine("  LucidShot.exe ocr <in.png> [--json]                 Offline Windows 10/11 OCR text extraction");
            Console.WriteLine("  LucidShot.exe redact <in.png> <out.png> [options]   Offline Smart PII Auto-Redact");
            Console.WriteLine();
            Console.WriteLine("Options for redact:");
            Console.WriteLine("  --style mosaic|blur|solid                           Redaction mask style (default: mosaic)");
            Console.WriteLine("  --custom <kw1,/regex/>                              Comma-separated custom keywords or /regex/");
            return true;
        }

        if (cmd == "ocr")
        {
            Win32Interop.TryAttachParentConsole();
            bool wantJson = args.Any(a => a.Equals("--json", StringComparison.OrdinalIgnoreCase));
            string? inputPath = args.Skip(1).FirstOrDefault(a => !a.StartsWith("--"));
            if (string.IsNullOrWhiteSpace(inputPath))
            {
                Console.Error.WriteLine("Usage: LucidShot.exe ocr <input.png> [--json]");
                exitCode = 2;
                return true;
            }
            try
            {
                if (!File.Exists(inputPath))
                {
                    Console.Error.WriteLine($"Input image not found: {inputPath}");
                    exitCode = 1;
                    return true;
                }
                var rgba = Win32Interop.LoadRgbaFromFile(inputPath);
                var ocr = WindowsOcrService.RecognizeAsync(rgba, AppSettingsStore.Shared).GetAwaiter().GetResult();
                if (wantJson)
                {
                    var json = System.Text.Json.JsonSerializer.Serialize(new
                    {
                        text = ocr.Text,
                        engine = ocr.EngineNote,
                        durationMs = ocr.ElapsedMs,
                        blocks = ocr.Boxes
                    }, new System.Text.Json.JsonSerializerOptions { WriteIndented = true });
                    Console.WriteLine(json);
                }
                else
                {
                    Console.WriteLine(ocr.Text);
                }
                exitCode = 0;
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"OCR failed: {ex.Message}");
                exitCode = 1;
            }
            return true;
        }

        if (cmd == "redact")
        {
            Win32Interop.TryAttachParentConsole();
            if (args.Length < 3)
            {
                Console.Error.WriteLine("Usage: LucidShot.exe redact <input.png> <output.png> [--style mosaic|blur|solid] [--custom kw1,/regex/]");
                exitCode = 2;
                return true;
            }

            string inputPath = args[1];
            string outputPath = args[2];
            var style = RedactionStyle.Mosaic;
            var customPatterns = new List<string>();

            for (int i = 3; i < args.Length; i++)
            {
                if (args[i].Equals("--style", StringComparison.OrdinalIgnoreCase) && i + 1 < args.Length)
                {
                    style = args[++i].ToLowerInvariant() switch
                    {
                        "blur" => RedactionStyle.Blur,
                        "solid" or "black" => RedactionStyle.SolidBar,
                        _ => RedactionStyle.Mosaic
                    };
                }
                else if (args[i].Equals("--custom", StringComparison.OrdinalIgnoreCase) && i + 1 < args.Length)
                {
                    customPatterns.AddRange(SensitiveInfoDetector.ParseCustomPatternList(args[++i]));
                }
            }

            try
            {
                if (!File.Exists(inputPath))
                {
                    Console.Error.WriteLine($"Input image not found: {inputPath}");
                    exitCode = 1;
                    return true;
                }

                var rgba = Win32Interop.LoadRgbaFromFile(inputPath);
                var ocr = WindowsOcrService.RecognizeAsync(rgba, AppSettingsStore.Shared).GetAwaiter().GetResult();
                var findings = SensitiveInfoDetector.Detect(ocr.Boxes, customPatterns: customPatterns);
                var output = findings.Count > 0
                    ? SensitiveInfoDetector.RedactImage(rgba, findings, style)
                    : rgba;

                var outDir = Path.GetDirectoryName(Path.GetFullPath(outputPath));
                if (!string.IsNullOrEmpty(outDir)) Directory.CreateDirectory(outDir);
                File.WriteAllBytes(outputPath, output.ToPngBytes());
                Console.WriteLine($"Redacted {findings.Count} sensitive item(s) -> {outputPath}");
                exitCode = 0;
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine($"Redact failed: {ex.Message}");
                exitCode = 1;
            }
            return true;
        }

        return false;
    }
}
