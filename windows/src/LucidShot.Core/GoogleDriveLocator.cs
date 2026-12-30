namespace LucidShot.Core;

/// <summary>
/// Auto-detects mounted Google Drive for Desktop folders on Windows across all 10 supported locales
/// and saves captures cleanly into LucidShot Captures\YYYY-MM\.
/// </summary>
public static class GoogleDriveLocator
{
    private static readonly string[] LocalizedMyDriveNames =
    [
        "My Drive",
        "我的云端硬盘",
        "我的雲端硬碟",
        "マイドライブ",
        "내 드라이브",
        "Mi unidad",
        "Mon Drive",
        "Il mio Drive",
        "Meine Ablage",
        "ملفاتي"
    ];

    public static string? DetectRootFolder(string? customFolder = null)
    {
        if (!string.IsNullOrWhiteSpace(customFolder) && Directory.Exists(customFolder))
        {
            return customFolder;
        }

        // Check Windows drive letters G:, H:, I:, F:, D: for Google Drive for Desktop virtual mount
        if (OperatingSystem.IsWindows())
        {
            foreach (var drive in DriveInfo.GetDrives())
            {
                if (!drive.IsReady) continue;
                foreach (var myDrive in LocalizedMyDriveNames)
                {
                    var candidate = Path.Combine(drive.RootDirectory.FullName, myDrive);
                    if (Directory.Exists(candidate)) return candidate;
                }
            }
        }

        var userProfile = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
        if (!string.IsNullOrWhiteSpace(userProfile))
        {
            var direct = Path.Combine(userProfile, "Google Drive");
            if (Directory.Exists(direct))
            {
                foreach (var myDrive in LocalizedMyDriveNames)
                {
                    var sub = Path.Combine(direct, myDrive);
                    if (Directory.Exists(sub)) return sub;
                }
                return direct;
            }
        }

        return null;
    }

    public static string SavePngToDrive(
        byte[] pngBytes,
        AppSettingsStore settings,
        string prefix = "LucidShot",
        DateTimeOffset? now = null)
    {
        var root = DetectRootFolder(settings.Data.GoogleDriveCustomFolder)
            ?? throw new DirectoryNotFoundException(L10n.Tr("Google Drive folder not found. Please install Google Drive for Desktop or select a custom sync folder in Settings."));

        var sub = string.IsNullOrWhiteSpace(settings.Data.GoogleDriveSubfolderName)
            ? "LucidShot Captures"
            : settings.Data.GoogleDriveSubfolderName.Trim();

        var ts = now ?? DateTimeOffset.Now;
        var destDir = settings.Data.GoogleDriveOrganizeByMonth
            ? Path.Combine(root, sub, ts.ToString("yyyy-MM"))
            : Path.Combine(root, sub);

        Directory.CreateDirectory(destDir);
        var file = Path.Combine(destDir, $"{prefix}_{ts:yyyyMMdd_HHmmss}.png");
        File.WriteAllBytes(file, pngBytes);
        return file;
    }
}
