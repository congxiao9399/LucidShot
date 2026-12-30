using System.Text.RegularExpressions;
using LucidShot.Core;
using Xunit;

namespace LucidShot.Core.Tests;

[CollectionDefinition("L10nSerial", DisableParallelization = true)]
public sealed class L10nSerialCollection { }

[Collection("L10nSerial")]
public sealed class LucidShotCoreTests
{
    private static readonly Regex PlaceholderRegex = new(@"\{[A-Za-z0-9_]+\}", RegexOptions.Compiled);

    [Fact]
    public void Localization_AllTenLanguagesLoadedWithExactKeyAndPlaceholderParity()
    {
        Assert.Equal(10, AppLanguageExtensions.AllLanguages.Length);
        Assert.True(AppLanguage.Ar.IsRightToLeft());
        Assert.False(AppLanguage.En.IsRightToLeft());

        var en = L10n.Translations(AppLanguage.En);
        Assert.True(en.Count >= 600, $"Expected >= 600 keys in en.json, got {en.Count}");
        var enKeys = en.Keys.ToHashSet();

        foreach (var lang in AppLanguageExtensions.AllLanguages)
        {
            var table = L10n.Translations(lang);
            Assert.NotEmpty(table);
            Assert.Equal(enKeys, table.Keys.ToHashSet());

            foreach (var (k, enVal) in en)
            {
                var tr = table[k];
                Assert.False(string.IsNullOrWhiteSpace(tr), $"Empty translation for '{k}' in {lang.Code()}");
                var enPh = PlaceholderRegex.Matches(enVal).Select(m => m.Value).OrderBy(x => x).ToArray();
                var trPh = PlaceholderRegex.Matches(tr).Select(m => m.Value).OrderBy(x => x).ToArray();
                Assert.Equal(enPh, trPh);
            }
        }
    }

    [Fact]
    public void Localization_DefaultsToEnglishAndSwitchesLive()
    {
        try
        {
            L10n.SetLanguage(AppLanguage.En);
            Assert.Equal("Start Capture", L10n.Tr("Start Capture"));
            Assert.Equal(
                "Connected · deepseek-flash (42 ms)",
                L10n.Tr("Connected · {model} ({ms} ms)", new Dictionary<string, string> { ["model"] = "deepseek-flash", ["ms"] = "42" }));

            L10n.SetLanguage(AppLanguage.ZhHans);
            Assert.Equal("开始截图", L10n.Tr("Start Capture"));

            foreach (var lang in AppLanguageExtensions.AllLanguages.Where(l => l != AppLanguage.En))
            {
                var tr = L10n.Tr("Start Capture", lang);
                Assert.NotEqual("Start Capture", tr);
            }
        }
        finally
        {
            L10n.SetLanguage(AppLanguage.En);
        }
    }

    [Fact]
    public void AppSettings_DefaultsToEnglishAndPersistsAcrossReloads()
    {
        var tmp = Path.Combine(Path.GetTempPath(), $"lucidshot_win_test_{Guid.NewGuid():N}");
        try
        {
            var store = new AppSettingsStore(directoryOverride: tmp, syncGlobalLanguage: false);
            Assert.Equal(AppLanguage.En, store.AppLanguage);
            Assert.Equal("en", store.Data.TranslationTarget);
            Assert.Equal("https://api.deepseek.com", store.Data.AiBaseUrl);
            Assert.Equal("deepseek-flash", store.Data.AiModel);

            store.AppLanguage = AppLanguage.Ja;
            store.AiApiKey = "sk-windows-test";
            store.Data.RecZoomScale = 2.0;
            store.Save();

            var reloaded = new AppSettingsStore(directoryOverride: tmp, syncGlobalLanguage: false);
            Assert.Equal(AppLanguage.Ja, reloaded.AppLanguage);
            Assert.Equal("sk-windows-test", reloaded.AiApiKey);
            Assert.Equal(2.0, reloaded.Data.RecZoomScale);
        }
        finally
        {
            if (Directory.Exists(tmp)) Directory.Delete(tmp, true);
        }
    }

    [Fact]
    public void BeautifyEngine_RendersAllSixBackdropsAndFiveAspectRatiosToValidPng()
    {
        var src = RgbaImage.CreateSolid(240, 160, 29, 107, 242);

        foreach (var preset in BeautifyPresetInfo.AllBackdrops)
        {
            var rendered = BeautifyEngine.Render(src, new BeautifyOptions(
                Background: preset,
                Padding: 36,
                CornerRadius: 14,
                ShadowStrength: 0.65,
                Aspect: BeautifyAspectPreset.Auto,
                ShowWindowBar: true));

            Assert.True(rendered.Width > src.Width);
            Assert.True(rendered.Height > src.Height);
            var png = rendered.ToPngBytes();
            Assert.True(png.Length > 200);
            Assert.Equal(new byte[] { 137, 80, 78, 71, 13, 10, 26, 10 }, png[..8]);
        }

        foreach (var aspect in BeautifyPresetInfo.AllAspects)
        {
            var rendered = BeautifyEngine.Render(src, new BeautifyOptions(
                Background: BeautifyBackgroundPreset.CobaltAurora,
                Padding: 24,
                CornerRadius: 12,
                ShadowStrength: 0.5,
                Aspect: aspect));
            if (aspect.TargetRatio() is double target)
            {
                double actual = (double)rendered.Width / rendered.Height;
                Assert.InRange(Math.Abs(actual - target), 0, 0.04);
            }
        }
    }

    [Fact]
    public void ZoomTrajectoryEngine_ClustersClicksAndClampsViewportWithoutLetterbox()
    {
        var engine = new ZoomTrajectoryEngine();
        var clicks = new[]
        {
            new RecordedMouseClick(0.5, new NormPoint(0.02, 0.97)),
            new RecordedMouseClick(0.9, new NormPoint(0.05, 0.95)),
            new RecordedMouseClick(5.0, new NormPoint(0.92, 0.12))
        };
        var samples = new[]
        {
            new RecordedCursorSample(0.0, new NormPoint(0.1, 0.1)),
            new RecordedCursorSample(0.5, new NormPoint(0.25, 0.5)),
            new RecordedCursorSample(1.0, new NormPoint(0.55, 0.85)),
            new RecordedCursorSample(2.0, new NormPoint(0.85, 0.2))
        };

        var segments = engine.BuildSegments(clicks, targetScale: 2.0, totalDuration: 7.0);
        Assert.Equal(2, segments.Count);

        for (double t = 0.0; t <= 7.0; t += 0.15)
        {
            var state = engine.Evaluate(t, segments, samples, clicks, autoZoomEnabled: true);
            Assert.True(state.NormalizedViewport.MinX >= -0.0001);
            Assert.True(state.NormalizedViewport.MinY >= -0.0001);
            Assert.True(state.NormalizedViewport.MaxX <= 1.0001);
            Assert.True(state.NormalizedViewport.MaxY <= 1.0001);
            Assert.NotNull(state.CursorPoint);
            Assert.InRange(state.CursorPoint!.Value.X, 0.0, 1.0);
            Assert.InRange(state.CursorPoint!.Value.Y, 0.0, 1.0);
        }

        var rippleState = engine.Evaluate(0.65, segments, samples, clicks, autoZoomEnabled: true);
        Assert.NotNull(rippleState.ClickRipple);
    }

    [Fact]
    public void HistoryStore_MultiTokenOcrSearchAndPersistenceWork()
    {
        var tmp = Path.Combine(Path.GetTempPath(), $"lucidshot_hist_test_{Guid.NewGuid():N}");
        try
        {
            var png = RgbaImage.CreateSolid(40, 30, 15, 23, 42).ToPngBytes();
            var store = new HistoryStore(tmp);
            var e1 = store.AddCapture(png, 40, 30, "OCR", "DeepSeek V4 API error 401");
            var e2 = store.AddCapture(png, 40, 30, "Google Drive", "Q4 Regional Revenue APAC +31.6%");

            var reloaded = new HistoryStore(tmp);
            Assert.Equal(2, reloaded.Entries.Count);
            Assert.Single(HistoryStore.Filter(reloaded.Entries, "deepseek 401"));
            Assert.Equal(e1.Id, HistoryStore.Filter(reloaded.Entries, "deepseek 401")[0].Id);
            Assert.Equal(e2.Id, HistoryStore.Filter(reloaded.Entries, "google apac")[0].Id);
        }
        finally
        {
            if (Directory.Exists(tmp)) Directory.Delete(tmp, true);
        }
    }

    [Fact]
    public void TtsNarrationClient_RendersValidSrtAndOpenAiEndpointNormalizes()
    {
        Assert.Equal("00:00:00,000", TTSNarrationClient.FormatSrtTimestamp(0));
        Assert.Equal("01:02:03,456", TTSNarrationClient.FormatSrtTimestamp(3_723_456));

        var srt = TTSNarrationClient.RenderSrt([
            new SubtitleCue(1, 0, 1200, "Welcome to LucidShot."),
            new SubtitleCue(2, 1500, 3200, "Auto-zoom highlights every click.")
        ]);
        Assert.Contains("00:00:00,000 --> 00:00:01,200", srt);
        Assert.Contains("Auto-zoom highlights every click.", srt);

        Assert.Equal("https://api.deepseek.com/v1/chat/completions", AIVisionClient.BuildOpenAIEndpoint("https://api.deepseek.com"));
        Assert.Equal("https://api.openai.com/v1/chat/completions", AIVisionClient.BuildOpenAIEndpoint("https://api.openai.com/v1/"));
    }

    [Fact]
    public void GoogleDriveLocator_SavesToMonthlySubfolderWhenConfigured()
    {
        var tmp = Path.Combine(Path.GetTempPath(), $"lucidshot_drive_test_{Guid.NewGuid():N}");
        var driveDir = Path.Combine(tmp, "MockDrive");
        Directory.CreateDirectory(driveDir);
        try
        {
            var settings = new AppSettingsStore(directoryOverride: Path.Combine(tmp, "cfg"), syncGlobalLanguage: false);
            settings.Data.GoogleDriveCustomFolder = driveDir;
            settings.Data.GoogleDriveSubfolderName = "LucidShot Captures";
            settings.Data.GoogleDriveOrganizeByMonth = true;

            var png = RgbaImage.CreateSolid(24, 24, 16, 185, 129).ToPngBytes();
            var saved = GoogleDriveLocator.SavePngToDrive(png, settings, "Demo", new DateTimeOffset(2026, 12, 30, 10, 0, 0, TimeSpan.Zero));

            Assert.True(File.Exists(saved));
            Assert.Contains(Path.Combine("LucidShot Captures", "2026-12"), saved);
        }
        finally
        {
            if (Directory.Exists(tmp)) Directory.Delete(tmp, true);
        }
    }
}
