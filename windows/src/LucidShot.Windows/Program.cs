using System.IO;
using System.Windows;
using LucidShot.Core;
using LucidShot.Windows.Tray;
using LucidShot.Windows.UI;

namespace LucidShot.Windows;

public static class Program
{
    private static Mutex? _singleInstanceMutex;

    [STAThread]
    public static int Main(string[] args)
    {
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
}
