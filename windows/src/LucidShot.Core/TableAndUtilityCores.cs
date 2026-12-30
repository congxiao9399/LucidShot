using System.Text;

namespace LucidShot.Core;

public sealed record ExtractedTable(IReadOnlyList<IReadOnlyList<string>> Rows, string EngineLabel)
{
    public int ColumnCount => Rows.Count == 0 ? 0 : Rows.Max(r => r.Count);

    public string ToTsv() => string.Join("\n", Rows.Select(r =>
        string.Join("\t", r.Select(c => c.Replace("\t", " ").Replace("\n", " ")))));

    public string ToCsv() => string.Join("\r\n", Rows.Select(r =>
        string.Join(",", r.Select(c =>
        {
            var esc = c.Replace("\"", "\"\"");
            return (esc.Contains(',') || esc.Contains('"') || esc.Contains('\n')) ? $"\"{esc}\"" : esc;
        }))));

    public string ToMarkdown()
    {
        if (Rows.Count == 0) return "";
        int cols = Math.Max(1, ColumnCount);
        string[] Pad(IReadOnlyList<string> r)
        {
            var arr = new string[cols];
            for (int i = 0; i < cols; i++)
            {
                arr[i] = i < r.Count ? r[i].Replace("|", "\\|").Replace("\n", " ") : "";
            }
            return arr;
        }
        var sb = new StringBuilder();
        sb.AppendLine("| " + string.Join(" | ", Pad(Rows[0])) + " |");
        sb.AppendLine("| " + string.Join(" | ", Enumerable.Repeat("---", cols)) + " |");
        for (int i = 1; i < Rows.Count; i++)
        {
            sb.AppendLine("| " + string.Join(" | ", Pad(Rows[i])) + " |");
        }
        return sb.ToString().TrimEnd();
    }
}

/// <summary>
/// Offline spatial table reconstructor turning OCR word boxes into structured rows & columns
/// (plus TSV / Excel CSV / Markdown export).
/// </summary>
public static class TableExtractor
{
    public static ExtractedTable ReconstructFromBoxes(IReadOnlyList<OcrWordBox> boxes, string engineLabel = "Offline Table Reconstruction")
    {
        if (boxes.Count == 0) return new ExtractedTable([], engineLabel);

        // 1. Cluster boxes into horizontal rows based on vertical center tolerance
        var sorted = boxes.OrderBy(b => b.Y + b.Height * 0.5).ThenBy(b => b.X).ToList();
        var rowGroups = new List<List<OcrWordBox>>();
        foreach (var b in sorted)
        {
            double cy = b.Y + b.Height * 0.5;
            var match = rowGroups.LastOrDefault(g =>
            {
                double avgY = g.Average(x => x.Y + x.Height * 0.5);
                double avgH = Math.Max(0.012, g.Average(x => x.Height));
                return Math.Abs(cy - avgY) <= avgH * 0.65;
            });
            if (match is not null) match.Add(b);
            else rowGroups.Add([b]);
        }

        // 2. Within each row, merge words that are horizontally adjacent into cells; split on column gaps
        var parsedRows = new List<List<(double X, string Text)>>();
        foreach (var group in rowGroups)
        {
            group.Sort((a, b) => a.X.CompareTo(b.X));
            var cells = new List<(double X, double EndX, string Text)>();
            foreach (var w in group)
            {
                if (cells.Count == 0)
                {
                    cells.Add((w.X, w.X + w.Width, w.Text));
                    continue;
                }
                var prev = cells[^1];
                double gap = w.X - prev.EndX;
                double gapThreshold = Math.Max(0.025, w.Height * 1.15);
                if (gap < gapThreshold)
                {
                    cells[^1] = (prev.X, Math.Max(prev.EndX, w.X + w.Width), prev.Text + " " + w.Text);
                }
                else
                {
                    cells.Add((w.X, w.X + w.Width, w.Text));
                }
            }
            parsedRows.Add(cells.Select(c => (c.X, c.Text.Trim())).ToList());
        }

        // 3. Discover column anchors by clustering cell start X positions
        var anchors = new List<double>();
        foreach (var x in parsedRows.SelectMany(r => r.Select(c => c.X)).OrderBy(v => v))
        {
            if (anchors.Count == 0 || Math.Abs(x - anchors[^1]) > 0.065)
            {
                anchors.Add(x);
            }
        }
        int colCount = Math.Max(1, anchors.Count);

        var grid = new List<IReadOnlyList<string>>(parsedRows.Count);
        foreach (var row in parsedRows)
        {
            var line = new string[colCount];
            Array.Fill(line, "");
            foreach (var (cx, text) in row)
            {
                int bestCol = 0;
                double bestDist = double.MaxValue;
                for (int c = 0; c < anchors.Count; c++)
                {
                    double d = Math.Abs(cx - anchors[c]);
                    if (d < bestDist) { bestDist = d; bestCol = c; }
                }
                line[bestCol] = string.IsNullOrEmpty(line[bestCol]) ? text : $"{line[bestCol]} {text}";
            }
            grid.Add(line);
        }

        return new ExtractedTable(grid, engineLabel);
    }
}

/// <summary>
/// Pure RGBA vertical overlap detector and long-screenshot stitcher for Windows scrolling capture.
/// </summary>
public static class ScrollStitcher
{
    public static RgbaImage StitchVertical(IReadOnlyList<RgbaImage> frames)
    {
        if (frames.Count == 0) throw new ArgumentException("No frames to stitch.");
        if (frames.Count == 1) return frames[0];

        int w = frames[0].Width;
        var strips = new List<(RgbaImage Img, int StartY)> { (frames[0], 0) };
        int totalH = frames[0].Height;

        for (int i = 1; i < frames.Count; i++)
        {
            var prev = frames[i - 1];
            var cur = frames[i];
            if (cur.Width != w) cur = cur.ResizeBilinear(w, cur.Height);

            int overlap = DetectVerticalOverlap(prev, cur);
            int startY = Math.Clamp(overlap, 0, cur.Height - 1);
            int addH = cur.Height - startY;
            if (addH <= 4) continue; // Identical frame (reached bottom of page)
            strips.Add((cur, startY));
            totalH += addH;
        }

        var result = new RgbaImage(w, totalH);
        int dstY = 0;
        foreach (var (img, sy) in strips)
        {
            int copyH = img.Height - sy;
            Buffer.BlockCopy(img.Pixels, sy * w * 4, result.Pixels, dstY * w * 4, copyH * w * 4);
            dstY += copyH;
        }
        return result;
    }

    public static int DetectVerticalOverlap(RgbaImage top, RgbaImage bottom)
    {
        int w = Math.Min(top.Width, bottom.Width);
        int maxOverlap = Math.Min(top.Height, bottom.Height) - 8;
        int minOverlap = Math.Min(24, maxOverlap);
        if (maxOverlap <= minOverlap) return 0;

        int sampleStepX = Math.Max(4, w / 48);
        int bandRows = Math.Min(24, minOverlap);
        int bestOverlap = 0;
        double bestError = double.MaxValue;

        for (int ov = maxOverlap; ov >= minOverlap; ov -= 2)
        {
            double err = 0;
            int samples = 0;
            int topStart = top.Height - ov;
            for (int r = 0; r < bandRows; r += 2)
            {
                int ty = topStart + r;
                int by = r;
                for (int x = 8; x < w - 8; x += sampleStepX)
                {
                    int ti = (ty * top.Width + x) * 4;
                    int bi = (by * bottom.Width + x) * 4;
                    err += Math.Abs(top.Pixels[ti] - bottom.Pixels[bi])
                         + Math.Abs(top.Pixels[ti + 1] - bottom.Pixels[bi + 1])
                         + Math.Abs(top.Pixels[ti + 2] - bottom.Pixels[bi + 2]);
                    samples++;
                }
            }
            double avg = samples > 0 ? err / (samples * 3.0) : double.MaxValue;
            if (avg < bestError)
            {
                bestError = avg;
                bestOverlap = ov;
                if (avg < 1.5) break;
            }
        }

        return bestError < 18.0 ? bestOverlap : 0;
    }
}

public sealed record AppUpdateResult(
    string CurrentVersion,
    string LatestVersion,
    string ReleaseUrl,
    bool IsUpdateAvailable);

/// <summary>
/// Zero-dependency GitHub Releases latest version checker for Windows.
/// </summary>
public static class UpdateChecker
{
    public static int CompareVersions(string lhs, string rhs)
    {
        static int[] Parse(string v)
        {
            var t = v.Trim().TrimStart('v', 'V');
            int dash = t.IndexOf('-');
            if (dash >= 0) t = t[..dash];
            return t.Split('.', StringSplitOptions.RemoveEmptyEntries)
                    .Select(s => int.TryParse(s, out int n) ? n : 0)
                    .ToArray();
        }
        var a = Parse(lhs);
        var b = Parse(rhs);
        int len = Math.Max(a.Length, b.Length);
        for (int i = 0; i < len; i++)
        {
            int av = i < a.Length ? a[i] : 0;
            int bv = i < b.Length ? b[i] : 0;
            if (av != bv) return av < bv ? -1 : 1;
        }
        return 0;
    }

    public static async Task<AppUpdateResult> CheckLatestAsync(string currentVersion, HttpClient? http = null, CancellationToken ct = default)
    {
        var client = http ?? new HttpClient { Timeout = TimeSpan.FromSeconds(10) };
        using var req = new HttpRequestMessage(HttpMethod.Get, "https://api.github.com/repos/congxiao9399/LucidShot/releases/latest");
        req.Headers.Add("Accept", "application/vnd.github+json");
        req.Headers.Add("User-Agent", $"LucidShot/{currentVersion}");

        using var resp = await client.SendAsync(req, ct);
        resp.EnsureSuccessStatusCode();
        var json = await resp.Content.ReadAsStringAsync(ct);
        using var doc = System.Text.Json.JsonDocument.Parse(json);
        var tag = doc.RootElement.GetProperty("tag_name").GetString() ?? currentVersion;
        var latest = tag.TrimStart('v', 'V');
        var url = doc.RootElement.TryGetProperty("html_url", out var u) ? u.GetString() ?? "https://github.com/congxiao9399/LucidShot/releases/latest" : "https://github.com/congxiao9399/LucidShot/releases/latest";
        return new AppUpdateResult(currentVersion, latest, url, CompareVersions(latest, currentVersion) > 0);
    }
}
