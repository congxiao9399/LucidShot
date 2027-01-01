using LucidShot.Core;
using Xunit;

namespace LucidShot.Core.Tests;

public sealed class V12CoreTests
{
    [Fact]
    public void SensitiveInfoDetector_DetectsSecretsEmailsPhonesIpsCardsAndRedactsPixels()
    {
        var sample =
            "Version v1.2.0 ok | sk-proj-AbCdEfGhIjKlMnOpQrStUvWx123456 | ghp_1234567890abcdefghij1234567890ABCD | " +
            "ops@lucidshot.dev | +1 415-555-0199 | 13812345678 | 10.0.0.25 | 4532-0151-1283-0366 | " +
            "eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0NTY3OCJ9.SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c";

        var matches = SensitiveInfoDetector.DetectMatches(sample);
        var kinds = matches.Select(m => m.Kind).ToHashSet();

        Assert.Contains(SensitiveInfoKind.ApiKey, kinds);
        Assert.Contains(SensitiveInfoKind.JwtToken, kinds);
        Assert.Contains(SensitiveInfoKind.Email, kinds);
        Assert.Contains(SensitiveInfoKind.Phone, kinds);
        Assert.Contains(SensitiveInfoKind.IpAddress, kinds);
        Assert.Contains(SensitiveInfoKind.BankCard, kinds);
        Assert.DoesNotContain(matches, m => m.MatchedText.Contains("1.2.0"));

        var src = RgbaImage.CreateSolid(320, 120, 240, 245, 252);
        for (int y = 40; y < 70; y++)
            for (int x = 20; x < 300; x++)
                src.SetPixel(x, y, (byte)((x * 7) % 255), 35, 180, 255);

        var spans = new[] { new OcrWordBox("KEY=sk-live-9876543210abcdefghijklmnop", 0.05, 0.35, 0.88, 0.22) };
        var findings = SensitiveInfoDetector.Detect(spans);
        Assert.Single(findings);

        foreach (var style in Enum.GetValues<RedactionStyle>())
        {
            var redacted = SensitiveInfoDetector.RedactImage(src, findings, style);
            Assert.Equal(src.Width, redacted.Width);
            Assert.Equal(src.Height, redacted.Height);
            Assert.NotEqual(src.Pixels, redacted.Pixels);
        }
    }

    [Fact]
    public void TableExtractor_ReconstructsRowsAndColumnsToTsvCsvAndMarkdown()
    {
        var boxes = new[]
        {
            new OcrWordBox("Region", 0.05, 0.10, 0.12, 0.04),
            new OcrWordBox("Revenue", 0.45, 0.10, 0.14, 0.04),
            new OcrWordBox("YoY", 0.78, 0.10, 0.08, 0.04),

            new OcrWordBox("North", 0.05, 0.22, 0.08, 0.04),
            new OcrWordBox("America", 0.14, 0.22, 0.10, 0.04),
            new OcrWordBox("$64,200", 0.45, 0.22, 0.13, 0.04),
            new OcrWordBox("+28.4%", 0.78, 0.22, 0.10, 0.04),

            new OcrWordBox("APAC", 0.05, 0.34, 0.09, 0.04),
            new OcrWordBox("$29,470", 0.45, 0.34, 0.13, 0.04),
            new OcrWordBox("+31.6%", 0.78, 0.34, 0.10, 0.04),
        };

        var table = TableExtractor.ReconstructFromBoxes(boxes);
        Assert.Equal(3, table.Rows.Count);
        Assert.Equal(3, table.ColumnCount);
        Assert.Equal("North America", table.Rows[1][0]);
        Assert.Contains("\"$64,200\"", table.ToCsv());
        Assert.Contains("North America\t$64,200\t+28.4%", table.ToTsv());
        Assert.Contains("| Region | Revenue | YoY |", table.ToMarkdown());
    }

    [Fact]
    public void ScrollStitcher_DetectsOverlapAndStitchesLongImage()
    {
        // Build a 160x300 gradient page and slice two overlapping 160x180 frames (overlap = 60px)
        var page = new RgbaImage(160, 300);
        for (int y = 0; y < 300; y++)
            for (int x = 0; x < 160; x++)
                page.SetPixel(x, y, (byte)((y * 3) % 256), (byte)((x + y) % 256), (byte)((y * 5 + x) % 256), 255);

        RgbaImage Slice(int top, int h)
        {
            var s = new RgbaImage(160, h);
            Buffer.BlockCopy(page.Pixels, top * 160 * 4, s.Pixels, 0, h * 160 * 4);
            return s;
        }

        var f1 = Slice(0, 180);
        var f2 = Slice(120, 180);
        int overlap = ScrollStitcher.DetectVerticalOverlap(f1, f2);
        Assert.InRange(overlap, 56, 64);

        var stitched = ScrollStitcher.StitchVertical([f1, f2]);
        Assert.Equal(160, stitched.Width);
        Assert.InRange(stitched.Height, 296, 304);
    }

    [Fact]
    public void UpdateChecker_ComparesSemverCorrectly()
    {
        Assert.True(UpdateChecker.CompareVersions("1.3.0", "1.2.0") > 0);
        Assert.True(UpdateChecker.CompareVersions("v1.12.0", "v1.2.9") > 0);
        Assert.Equal(0, UpdateChecker.CompareVersions("v1.3.0", "1.3.0"));
        Assert.True(UpdateChecker.CompareVersions("1.0.8", "1.1.0") < 0);
    }

    [Fact]
    public void SensitiveInfoDetector_MatchesCustomKeywordsAndRegexPatterns()
    {
        var patterns = SensitiveInfoDetector.ParseCustomPatternList("acme-secret, /EMP-\\d{4}/");
        var spans = new[] { new OcrWordBox("Owner acme-secret badge EMP-9021 ok", 0.05, 0.2, 0.9, 0.1) };
        var findings = SensitiveInfoDetector.Detect(spans, patterns);

        Assert.Equal(2, findings.Count);
        Assert.All(findings, f =>
        {
            Assert.Equal(SensitiveInfoKind.Custom, f.Kind);
            Assert.False(string.IsNullOrEmpty(f.StableId));
        });
        Assert.Contains(findings, f => f.MatchedText == "acme-secret");
        Assert.Contains(findings, f => f.MatchedText == "EMP-9021");

        var opts = new BeautifyOptions(WatermarkText: "@lucidshot · v1.3");
        Assert.Equal("@lucidshot · v1.3", opts.WatermarkText);
    }

    [Fact]
    public void SensitiveInfoDetector_V131_ParsesCommaQuantifiersAndBlocksReDoS()
    {
        var parsed = SensitiveInfoDetector.ParseCustomPatternList("acme-corp, /EMP-\\d{2,6}/, /\\d{1,3}\\.\\d{1,3}/");
        Assert.Equal(new[] { "acme-corp", "/EMP-\\d{2,6}/", "/\\d{1,3}\\.\\d{1,3}/" }, parsed);
        Assert.False(SensitiveInfoDetector.IsSafeCustomRegex("(a+)+"));
        Assert.False(SensitiveInfoDetector.IsSafeCustomRegex("(\\w*){2,}"));
        Assert.True(SensitiveInfoDetector.IsSafeCustomRegex("EMP-\\d{2,6}"));

        var matches = SensitiveInfoDetector.DetectMatches("Staff EMP-48210 at acme-corp", parsed);
        Assert.Contains(matches, m => m.Kind == SensitiveInfoKind.Custom && m.MatchedText == "EMP-48210");
        Assert.Contains(matches, m => m.Kind == SensitiveInfoKind.Custom && m.MatchedText == "acme-corp");
    }

    [Fact]
    public void SensitiveInfoDetector_V131_DetectsDbUrisPemKeysAndNationalIds()
    {
        var sample =
            "DB=postgres://admin:s3cr3tPass@db.internal:5432/prod\n" +
            "-----BEGIN RSA PRIVATE KEY-----\n" +
            "CN_VALID=11010519491231002X\n" +
            "CN_INVALID=110105194912310021\n" +
            "US_SSN=123-45-6789";

        var matches = SensitiveInfoDetector.DetectMatches(sample);
        Assert.Contains(matches, m => m.Kind == SensitiveInfoKind.ApiKey && m.MatchedText.StartsWith("postgres://"));
        Assert.Contains(matches, m => m.Kind == SensitiveInfoKind.ApiKey && m.MatchedText.Contains("BEGIN RSA PRIVATE KEY"));
        Assert.Contains(matches, m => m.Kind == SensitiveInfoKind.IdNumber && m.MatchedText == "11010519491231002X");
        Assert.DoesNotContain(matches, m => m.MatchedText == "110105194912310021");
        Assert.Contains(matches, m => m.Kind == SensitiveInfoKind.IdNumber && m.MatchedText == "123-45-6789");
    }

    [Fact]
    public void AppSettingsStore_V131_DefaultsSystemIncludesOpenRouterAndEncryptsCredentials()
    {
        var tempDir = Path.Combine(Path.GetTempPath(), $"lucidshot-v131-{Guid.NewGuid():N}");
        Directory.CreateDirectory(tempDir);
        try
        {
            var store = new AppSettingsStore(tempDir, syncGlobalLanguage: false);
            Assert.Equal(AppAppearanceMode.System, store.AppearanceMode);
            Assert.Contains(AppSettingsStore.Presets, p => p.Id == "openrouter");

            store.AiApiKey = "sk-win-v131-secret-888";
            var credPath = Path.Combine(tempDir, "credentials.json");
            var rawJson = File.ReadAllText(credPath);
            Assert.DoesNotContain("sk-win-v131-secret-888", rawJson);
            Assert.True(rawJson.Contains("dpapiV1") || rawJson.Contains("encV1"));

            var reloaded = new AppSettingsStore(tempDir, syncGlobalLanguage: false);
            Assert.Equal("sk-win-v131-secret-888", reloaded.AiApiKey);

            // Legacy plaintext migration upgrades credentials.json automatically
            var legacyDir = Path.Combine(tempDir, "legacy");
            Directory.CreateDirectory(legacyDir);
            var legacyCredPath = Path.Combine(legacyDir, "credentials.json");
            File.WriteAllText(legacyCredPath, "{\"apiKey\":\"sk-legacy-win-555\"}");

            var migrated = new AppSettingsStore(legacyDir, syncGlobalLanguage: false);
            Assert.Equal("sk-legacy-win-555", migrated.AiApiKey);
            var migratedRaw = File.ReadAllText(legacyCredPath);
            Assert.DoesNotContain("sk-legacy-win-555", migratedRaw);
            Assert.True(migratedRaw.Contains("dpapiV1") || migratedRaw.Contains("encV1"));
        }
        finally
        {
            if (Directory.Exists(tempDir)) Directory.Delete(tempDir, recursive: true);
        }
    }
}

