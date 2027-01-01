using System.Text.RegularExpressions;

namespace LucidShot.Core;

public enum SensitiveInfoKind
{
    ApiKey,
    JwtToken,
    Email,
    Phone,
    IpAddress,
    BankCard,
    IdNumber,
    Custom
}

public enum RedactionStyle
{
    Mosaic,
    Blur,
    SolidBar
}

/// <summary>
/// Normalized [0, 1] text span (top-left origin on Windows).
/// </summary>
public sealed record OcrWordBox(string Text, double X, double Y, double Width, double Height);

public sealed record SensitiveMatch(SensitiveInfoKind Kind, string MatchedText, int StartIndex, int Length);

public sealed record SensitiveFinding(
    SensitiveInfoKind Kind,
    string MatchedText,
    double X,
    double Y,
    double Width,
    double Height,
    string? Id = null)
{
    public string StableId { get; } = string.IsNullOrEmpty(Id) ? Guid.NewGuid().ToString("N") : Id;
}

/// <summary>
/// 100% offline PII & Secret detector for screenshots (API keys, DB URIs, PEM private keys, JWTs, emails, phones, IPs, Luhn cards, Chinese ID / US SSN, plus custom keywords/regex)
/// plus direct RGBA mosaic / blur / solid-bar pixel redactor.
/// </summary>
public static class SensitiveInfoDetector
{
    private sealed record Rule(SensitiveInfoKind Kind, Regex Pattern, Func<string, bool>? Validator = null);

    private static readonly Regex ReDosCheck = new(@"\([^()]*[+*]\)[+*?]|\([^()]*[+*]\)\{\d|\([^()]*\{\d+,\d*\}\)[+*?]", RegexOptions.Compiled);

    private static readonly Rule[] Rules =
    [
        new(SensitiveInfoKind.ApiKey, new Regex(@"-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----", RegexOptions.Compiled)),
        new(SensitiveInfoKind.ApiKey, new Regex(@"\b(?:postgres(?:ql)?|mysql|mariadb|mongodb(?:\+srv)?|redis|rediss|amqp|amqps|mssql|sqlserver)://[^\s:/@]+:[^\s@]+@[^\s""']+", RegexOptions.Compiled)),
        new(SensitiveInfoKind.JwtToken, new Regex(@"\beyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\b", RegexOptions.Compiled)),
        new(SensitiveInfoKind.ApiKey, new Regex(@"\b(?:sk-(?:proj-|ant-|live-|test-)?[A-Za-z0-9_-]{16,}|AIza[0-9A-Za-z_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{24,}|xox[baprs]-[0-9A-Za-z-]{16,}|AKIA[0-9A-Z]{16}|pk_live_[0-9A-Za-z]{16,})\b", RegexOptions.Compiled)),
        new(SensitiveInfoKind.Email, new Regex(@"\b[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}\b", RegexOptions.Compiled)),
        new(SensitiveInfoKind.IdNumber, new Regex(@"(?<!\d)[1-9]\d{5}(?:19|20)\d{2}(?:0[1-9]|1[0-2])(?:0[1-9]|[12]\d|3[01])\d{3}[\dXx](?!\d)", RegexOptions.Compiled), IsValidChineseId),
        new(SensitiveInfoKind.IdNumber, new Regex(@"(?<!\d)(?!000|666|9\d\d)\d{3}-(?!00)\d{2}-(?!0000)\d{4}(?!\d)", RegexOptions.Compiled)),
        new(SensitiveInfoKind.BankCard, new Regex(@"(?<!\d)(?:\d[ \-]?){13,19}(?!\d)", RegexOptions.Compiled), IsValidLuhnCard),
        new(SensitiveInfoKind.IpAddress, new Regex(@"(?<![A-Za-z0-9.])(?:25[0-5]|2[0-4]\d|1?\d?\d)(?:\.(?:25[0-5]|2[0-4]\d|1?\d?\d)){3}(?![A-Za-z0-9.])", RegexOptions.Compiled)),
        new(SensitiveInfoKind.Phone, new Regex(@"(?<!\d)(?:\+?\d{1,3}[\s\-.]?)?(?:\(\d{3}\)|\d{3})[\s\-.]\d{3}[\s\-.]\d{4}(?!\d)|(?<!\d)(?:\+?86[\s\-]?)?1[3-9]\d[\s\-]?\d{4}[\s\-]?\d{4}(?!\d)", RegexOptions.Compiled))
    ];

    /// <summary>
    /// Splits a comma/semicolon/newline-separated custom pattern list without breaking `/regex/` quantifiers such as `/EMP-\d{2,6}/`.
    /// </summary>
    public static IReadOnlyList<string> ParseCustomPatternList(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return Array.Empty<string>();
        var result = new List<string>();
        var current = new System.Text.StringBuilder();
        bool inRegex = false;
        bool escaped = false;
        int braceDepth = 0;

        void Flush()
        {
            var trimmed = current.ToString().Trim();
            if (!string.IsNullOrEmpty(trimmed)) result.Add(trimmed);
            current.Clear();
            inRegex = false;
            escaped = false;
            braceDepth = 0;
        }

        foreach (char ch in raw)
        {
            if (ch == '\n' || ch == '\r')
            {
                Flush();
                continue;
            }
            if (!inRegex && string.IsNullOrWhiteSpace(current.ToString()) && ch == '/')
            {
                inRegex = true;
                current.Append(ch);
                continue;
            }
            if (inRegex)
            {
                current.Append(ch);
                if (escaped) escaped = false;
                else if (ch == '\\') escaped = true;
                else if (ch == '/') inRegex = false;
                continue;
            }
            if (ch == '{')
            {
                braceDepth++;
                current.Append(ch);
            }
            else if (ch == '}')
            {
                braceDepth = Math.Max(0, braceDepth - 1);
                current.Append(ch);
            }
            else if ((ch == ',' || ch == ';') && braceDepth == 0)
            {
                Flush();
            }
            else
            {
                current.Append(ch);
            }
        }
        Flush();
        return result;
    }

    public static bool IsSafeCustomRegex(string pattern)
    {
        if (string.IsNullOrEmpty(pattern) || pattern.Length > 256) return false;
        return !ReDosCheck.IsMatch(pattern);
    }

    private static List<Regex> CompileCustomPatterns(IReadOnlyList<string>? customPatterns)
    {
        var list = new List<Regex>();
        if (customPatterns is null || customPatterns.Count == 0) return list;
        foreach (var raw in customPatterns)
        {
            var trimmed = raw.Trim();
            if (string.IsNullOrEmpty(trimmed)) continue;
            if (trimmed.Length >= 3 && trimmed.StartsWith('/') && trimmed.EndsWith('/'))
            {
                var inner = trimmed[1..^1];
                if (IsSafeCustomRegex(inner))
                {
                    try
                    {
                        list.Add(new Regex(inner, RegexOptions.IgnoreCase, TimeSpan.FromMilliseconds(250)));
                        continue;
                    }
                    catch
                    {
                        // Fall back to escaped literal if invalid regex
                    }
                }
            }
            list.Add(new Regex(Regex.Escape(trimmed), RegexOptions.IgnoreCase, TimeSpan.FromMilliseconds(250)));
        }
        return list;
    }

    public static IReadOnlyList<SensitiveMatch> DetectMatches(string text, IReadOnlyList<string>? customPatterns = null)
    {
        if (string.IsNullOrEmpty(text)) return Array.Empty<SensitiveMatch>();
        var raw = new List<SensitiveMatch>();

        foreach (var rule in Rules)
        {
            foreach (Match m in rule.Pattern.Matches(text))
            {
                var trimmed = m.Value.Trim();
                if (rule.Validator is not null && !rule.Validator(trimmed)) continue;
                raw.Add(new SensitiveMatch(rule.Kind, trimmed, m.Index, m.Length));
            }
        }

        foreach (var re in CompileCustomPatterns(customPatterns))
        {
            try
            {
                var scanText = text.Length > 4096 ? text[..4096] : text;
                foreach (Match m in re.Matches(scanText))
                {
                    if (m.Length <= 0) continue;
                    var trimmed = m.Value.Trim();
                    if (!string.IsNullOrEmpty(trimmed))
                    {
                        raw.Add(new SensitiveMatch(SensitiveInfoKind.Custom, trimmed, m.Index, m.Length));
                    }
                }
            }
            catch { }
        }

        raw.Sort((a, b) =>
        {
            int c = a.StartIndex.CompareTo(b.StartIndex);
            return c != 0 ? c : b.Length.CompareTo(a.Length);
        });

        var result = new List<SensitiveMatch>();
        int occupiedEnd = -1;
        foreach (var m in raw)
        {
            if (m.StartIndex < occupiedEnd) continue;
            result.Add(m);
            occupiedEnd = m.StartIndex + m.Length;
        }
        return result;
    }

    public static IReadOnlyList<SensitiveFinding> Detect(IReadOnlyList<OcrWordBox> spans, IReadOnlyList<string>? customPatterns = null)
    {
        var findings = new List<SensitiveFinding>();
        foreach (var span in spans)
        {
            var matches = DetectMatches(span.Text, customPatterns);
            if (matches.Count == 0) continue;
            int total = Math.Max(1, span.Text.Length);
            foreach (var m in matches)
            {
                double fracX = (double)m.StartIndex / total;
                double fracW = (double)Math.Max(1, m.Length) / total;
                double padX = Math.Min(0.008, span.Width * 0.05);
                double padY = Math.Min(0.006, span.Height * 0.16);
                double x = Math.Max(0.0, span.X + span.Width * fracX - padX);
                double w = Math.Min(1.0 - x, span.Width * fracW + padX * 2);
                double y = Math.Max(0.0, span.Y - padY);
                double h = Math.Min(1.0 - y, span.Height + padY * 2);
                findings.Add(new SensitiveFinding(m.Kind, m.MatchedText, x, y, w, h));
            }
        }
        return findings;
    }

    /// <summary>
    /// Validates an 18-digit Chinese Resident Identity Card using ISO 7064:1983 MOD 11-2 checksum.
    /// </summary>
    public static bool IsValidChineseId(string raw)
    {
        if (string.IsNullOrEmpty(raw) || raw.Length != 18) return false;
        ReadOnlySpan<int> weights = [7, 9, 10, 5, 8, 4, 2, 1, 6, 3, 7, 9, 10, 5, 8, 4, 2];
        const string checkMap = "10X98765432";
        int sum = 0;
        for (int i = 0; i < 17; i++)
        {
            char c = raw[i];
            if (c < '0' || c > '9') return false;
            sum += (c - '0') * weights[i];
        }
        return char.ToUpperInvariant(raw[17]) == checkMap[sum % 11];
    }

    public static bool IsValidLuhnCard(string raw)
    {
        var digits = new List<int>(20);
        foreach (char c in raw)
        {
            if (c >= '0' && c <= '9') digits.Add(c - '0');
        }
        if (digits.Count < 13 || digits.Count > 19) return false;
        if (digits.Distinct().Count() <= 1) return false;

        int sum = 0;
        for (int i = digits.Count - 1, pos = 0; i >= 0; i--, pos++)
        {
            int d = digits[i];
            if ((pos & 1) == 1)
            {
                d *= 2;
                if (d > 9) d -= 9;
            }
            sum += d;
        }
        return sum % 10 == 0;
    }

    public static RgbaImage RedactImage(RgbaImage source, IReadOnlyList<SensitiveFinding> findings, RedactionStyle style = RedactionStyle.Mosaic)
    {
        var copy = new byte[source.Pixels.Length];
        Buffer.BlockCopy(source.Pixels, 0, copy, 0, copy.Length);
        var outImg = new RgbaImage(source.Width, source.Height, copy);
        if (findings.Count == 0) return outImg;

        foreach (var f in findings)
        {
            int rx = Math.Clamp((int)Math.Floor(f.X * source.Width), 0, source.Width - 1);
            int ry = Math.Clamp((int)Math.Floor(f.Y * source.Height), 0, source.Height - 1);
            int rw = Math.Clamp((int)Math.Ceiling(f.Width * source.Width), 1, source.Width - rx);
            int rh = Math.Clamp((int)Math.Ceiling(f.Height * source.Height), 1, source.Height - ry);

            if (style == RedactionStyle.SolidBar)
            {
                for (int y = ry; y < ry + rh; y++)
                for (int x = rx; x < rx + rw; x++)
                    outImg.SetPixel(x, y, 15, 23, 42, 245);
            }
            else if (style == RedactionStyle.Blur)
            {
                ApplyBoxBlur(outImg, rx, ry, rw, rh, radius: Math.Clamp(rh / 3, 4, 14));
            }
            else
            {
                int block = Math.Clamp(rh / 2, 6, 16);
                for (int by = ry; by < ry + rh; by += block)
                {
                    int bh = Math.Min(block, ry + rh - by);
                    for (int bx = rx; bx < rx + rw; bx += block)
                    {
                        int bw = Math.Min(block, rx + rw - bx);
                        long sr = 0, sg = 0, sb = 0, cnt = 0;
                        for (int y = by; y < by + bh; y++)
                        for (int x = bx; x < bx + bw; x++)
                        {
                            int i = (y * outImg.Width + x) * 4;
                            sr += outImg.Pixels[i];
                            sg += outImg.Pixels[i + 1];
                            sb += outImg.Pixels[i + 2];
                            cnt++;
                        }
                        if (cnt == 0) continue;
                        byte r = (byte)(sr / cnt), g = (byte)(sg / cnt), b = (byte)(sb / cnt);
                        for (int y = by; y < by + bh; y++)
                        for (int x = bx; x < bx + bw; x++)
                            outImg.SetPixel(x, y, r, g, b, 255);
                    }
                }
            }
        }
        return outImg;
    }

    public static void ApplyBoxBlur(RgbaImage img, int rx, int ry, int rw, int rh, int radius = 8)
    {
        int x1 = Math.Min(img.Width, rx + rw);
        int y1 = Math.Min(img.Height, ry + rh);
        var snap = new byte[img.Pixels.Length];
        Buffer.BlockCopy(img.Pixels, 0, snap, 0, snap.Length);

        for (int pass = 0; pass < 2; pass++)
        {
            for (int y = ry; y < y1; y++)
            {
                for (int x = rx; x < x1; x++)
                {
                    int sx0 = Math.Max(rx, x - radius);
                    int sx1 = Math.Min(x1 - 1, x + radius);
                    int sy0 = Math.Max(ry, y - radius);
                    int sy1 = Math.Min(y1 - 1, y + radius);
                    long sr = 0, sg = 0, sb = 0, cnt = 0;
                    for (int sy = sy0; sy <= sy1; sy += 2)
                    for (int sx = sx0; sx <= sx1; sx += 2)
                    {
                        int idx = (sy * img.Width + sx) * 4;
                        sr += snap[idx];
                        sg += snap[idx + 1];
                        sb += snap[idx + 2];
                        cnt++;
                    }
                    if (cnt > 0)
                    {
                        img.SetPixel(x, y, (byte)(sr / cnt), (byte)(sg / cnt), (byte)(sb / cnt), 255);
                    }
                }
            }
            Buffer.BlockCopy(img.Pixels, 0, snap, 0, snap.Length);
        }
    }
}
