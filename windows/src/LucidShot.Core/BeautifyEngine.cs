namespace LucidShot.Core;

public enum BeautifyBackgroundPreset
{
    GlacierFrost,
    CobaltAurora,
    PeachSilk,
    MintGlass,
    GalleryWhite,
    ObsidianDark
}

public enum BeautifyAspectPreset
{
    Auto,
    Ratio16x9,
    Ratio4x3,
    Ratio1x1,
    Ratio3x4
}

public sealed record BeautifyOptions(
    BeautifyBackgroundPreset Background = BeautifyBackgroundPreset.GlacierFrost,
    double Padding = 56,
    double CornerRadius = 16,
    double ShadowStrength = 0.65,
    BeautifyAspectPreset Aspect = BeautifyAspectPreset.Auto,
    bool ShowWindowBar = false,
    string WatermarkText = "");

public static class BeautifyPresetInfo
{
    public static readonly BeautifyBackgroundPreset[] AllBackdrops =
    [
        BeautifyBackgroundPreset.GlacierFrost,
        BeautifyBackgroundPreset.CobaltAurora,
        BeautifyBackgroundPreset.PeachSilk,
        BeautifyBackgroundPreset.MintGlass,
        BeautifyBackgroundPreset.GalleryWhite,
        BeautifyBackgroundPreset.ObsidianDark
    ];

    public static readonly BeautifyAspectPreset[] AllAspects =
    [
        BeautifyAspectPreset.Auto,
        BeautifyAspectPreset.Ratio16x9,
        BeautifyAspectPreset.Ratio4x3,
        BeautifyAspectPreset.Ratio1x1,
        BeautifyAspectPreset.Ratio3x4
    ];

    public static string DisplayName(this BeautifyBackgroundPreset preset) => preset switch
    {
        BeautifyBackgroundPreset.GlacierFrost => L10n.Tr("Glacier Frost"),
        BeautifyBackgroundPreset.CobaltAurora => L10n.Tr("Cobalt Aurora"),
        BeautifyBackgroundPreset.PeachSilk => L10n.Tr("Peach Silk"),
        BeautifyBackgroundPreset.MintGlass => L10n.Tr("Mint Glass"),
        BeautifyBackgroundPreset.GalleryWhite => L10n.Tr("Gallery White"),
        BeautifyBackgroundPreset.ObsidianDark => L10n.Tr("Obsidian Dark"),
        _ => L10n.Tr("Glacier Frost")
    };

    public static string Key(this BeautifyBackgroundPreset preset) => preset switch
    {
        BeautifyBackgroundPreset.GlacierFrost => "glacierFrost",
        BeautifyBackgroundPreset.CobaltAurora => "cobaltAurora",
        BeautifyBackgroundPreset.PeachSilk => "peachSilk",
        BeautifyBackgroundPreset.MintGlass => "mintGlass",
        BeautifyBackgroundPreset.GalleryWhite => "galleryWhite",
        BeautifyBackgroundPreset.ObsidianDark => "obsidianDark",
        _ => "glacierFrost"
    };

    public static BeautifyBackgroundPreset ParseBackdrop(string? key) => key switch
    {
        "cobaltAurora" => BeautifyBackgroundPreset.CobaltAurora,
        "peachSilk" => BeautifyBackgroundPreset.PeachSilk,
        "mintGlass" => BeautifyBackgroundPreset.MintGlass,
        "galleryWhite" => BeautifyBackgroundPreset.GalleryWhite,
        "obsidianDark" => BeautifyBackgroundPreset.ObsidianDark,
        _ => BeautifyBackgroundPreset.GlacierFrost
    };

    public static ((byte R, byte G, byte B) Start, (byte R, byte G, byte B) End) GradientStops(this BeautifyBackgroundPreset preset) => preset switch
    {
        BeautifyBackgroundPreset.GlacierFrost => ((224, 236, 252), (242, 247, 255)),
        BeautifyBackgroundPreset.CobaltAurora => ((41, 108, 242), (89, 59, 232)),
        BeautifyBackgroundPreset.PeachSilk => ((254, 212, 198), (246, 178, 206)),
        BeautifyBackgroundPreset.MintGlass => ((174, 242, 224), (168, 220, 250)),
        BeautifyBackgroundPreset.GalleryWhite => ((245, 247, 250), (232, 236, 244)),
        BeautifyBackgroundPreset.ObsidianDark => ((17, 23, 39), (33, 45, 76)),
        _ => ((224, 236, 252), (242, 247, 255))
    };

    public static string DisplayName(this BeautifyAspectPreset aspect) => aspect switch
    {
        BeautifyAspectPreset.Auto => L10n.Tr("Auto"),
        BeautifyAspectPreset.Ratio16x9 => "16:9",
        BeautifyAspectPreset.Ratio4x3 => "4:3",
        BeautifyAspectPreset.Ratio1x1 => "1:1",
        BeautifyAspectPreset.Ratio3x4 => "3:4",
        _ => L10n.Tr("Auto")
    };

    public static double? TargetRatio(this BeautifyAspectPreset aspect) => aspect switch
    {
        BeautifyAspectPreset.Ratio16x9 => 16.0 / 9.0,
        BeautifyAspectPreset.Ratio4x3 => 4.0 / 3.0,
        BeautifyAspectPreset.Ratio1x1 => 1.0,
        BeautifyAspectPreset.Ratio3x4 => 3.0 / 4.0,
        _ => null
    };
}

/// <summary>
/// Pure-C# studio beautification compositor (6 gradient backdrops, rounded corners,
/// smooth drop shadow, 5 aspect presets, and optional macOS/studio window bar).
/// </summary>
public static class BeautifyEngine
{
    public static RgbaImage Render(RgbaImage source, BeautifyOptions options)
    {
        int pad = Math.Clamp((int)Math.Round(options.Padding), 0, 240);
        int barH = options.ShowWindowBar ? 34 : 0;
        int cardW = source.Width;
        int cardH = source.Height + barH;

        int outW = cardW + pad * 2;
        int outH = cardH + pad * 2;

        if (options.Aspect.TargetRatio() is double ratio)
        {
            double cur = (double)outW / Math.Max(1, outH);
            if (cur < ratio)
            {
                outW = (int)Math.Ceiling(outH * ratio);
            }
            else if (cur > ratio)
            {
                outH = (int)Math.Ceiling(outW / ratio);
            }
        }

        int cardX = (outW - cardW) / 2;
        int cardY = (outH - cardH) / 2;
        double radius = Math.Clamp(options.CornerRadius, 0, Math.Min(cardW, cardH) * 0.25);

        var canvas = new RgbaImage(outW, outH);
        var (start, end) = options.Background.GradientStops();

        // 1. Diagonal gradient backdrop
        var dst = canvas.Pixels;
        float invW = 1f / Math.Max(1, outW - 1);
        float invH = 1f / Math.Max(1, outH - 1);
        for (int y = 0; y < outH; y++)
        {
            float fy = y * invH;
            int rowOff = y * outW * 4;
            for (int x = 0; x < outW; x++)
            {
                float t = 0.5f * (x * invW + fy);
                int idx = rowOff + x * 4;
                dst[idx] = (byte)(start.R + (end.R - start.R) * t);
                dst[idx + 1] = (byte)(start.G + (end.G - start.G) * t);
                dst[idx + 2] = (byte)(start.B + (end.B - start.B) * t);
                dst[idx + 3] = 255;
            }
        }

        // 2. Soft analytical drop shadow around rounded card
        double shadow = Math.Clamp(options.ShadowStrength, 0.0, 1.0);
        if (shadow > 0.01)
        {
            int spread = Math.Max(12, (int)Math.Round(28 * shadow));
            int offsetY = Math.Max(4, (int)Math.Round(12 * shadow));
            int sx0 = Math.Max(0, cardX - spread);
            int sy0 = Math.Max(0, cardY + offsetY - spread);
            int sx1 = Math.Min(outW - 1, cardX + cardW + spread);
            int sy1 = Math.Min(outH - 1, cardY + cardH + offsetY + spread);
            double sigma = spread * 0.48;
            double invTwoSigmaSq = 1.0 / (2.0 * sigma * sigma);
            double maxAlpha = 0.34 * shadow;

            for (int y = sy0; y <= sy1; y++)
            {
                for (int x = sx0; x <= sx1; x++)
                {
                    double dist = SignedDistRoundedRect(x - cardX, y - (cardY + offsetY), cardW, cardH, radius);
                    if (dist <= spread)
                    {
                        double d = Math.Max(0.0, dist);
                        double alpha = maxAlpha * Math.Exp(-(d * d) * invTwoSigmaSq);
                        if (alpha > 0.004)
                        {
                            canvas.BlendPixel(x, y, 8, 15, 32, (byte)Math.Clamp(alpha * 255.0, 0, 255));
                        }
                    }
                }
            }
        }

        // 3. Composite rounded card (optional title bar + source screenshot) with smooth anti-aliased corner mask
        int yStart = Math.Max(0, cardY);
        int yEnd = Math.Min(outH - 1, cardY + cardH - 1);
        int xStart = Math.Max(0, cardX);
        int xEnd = Math.Min(outW - 1, cardX + cardW - 1);
        var src = source.Pixels;

        for (int y = yStart; y <= yEnd; y++)
        {
            int ly = y - cardY;
            for (int x = xStart; x <= xEnd; x++)
            {
                int lx = x - cardX;
                double dist = SignedDistRoundedRect(lx + 0.5, ly + 0.5, cardW, cardH, radius);
                if (dist > 0.75) continue;

                double cov = Math.Clamp(0.5 - dist, 0.0, 1.0);
                byte r, g, b, a;
                if (ly < barH)
                {
                    bool isDivider = ly == barH - 1;
                    r = isDivider ? (byte)222 : (byte)242;
                    g = isDivider ? (byte)228 : (byte)245;
                    b = isDivider ? (byte)236 : (byte)250;
                    a = 255;
                }
                else
                {
                    int sy = ly - barH;
                    int si = (sy * source.Width + lx) * 4;
                    r = src[si];
                    g = src[si + 1];
                    b = src[si + 2];
                    a = src[si + 3];
                }

                byte finalA = (byte)Math.Clamp(a * cov, 0.0, 255.0);
                canvas.BlendPixel(x, y, r, g, b, finalA);
            }
        }

        // 4. Optional traffic-light window dots on titlebar
        if (options.ShowWindowBar && cardW >= 100)
        {
            (byte R, byte G, byte B)[] dots = [(255, 95, 86), (255, 189, 46), (39, 201, 63)];
            int cy = cardY + barH / 2;
            for (int i = 0; i < 3; i++)
            {
                int cx = cardX + 20 + i * 20;
                DrawCircle(canvas, cx, cy, 5.5, dots[i].R, dots[i].G, dots[i].B);
            }
        }

        return canvas;
    }

    private static double SignedDistRoundedRect(double px, double py, double w, double h, double r)
    {
        double hx = w * 0.5;
        double hy = h * 0.5;
        double qx = Math.Abs(px - hx) - (hx - r);
        double qy = Math.Abs(py - hy) - (hy - r);
        double outDist = Math.Sqrt(Math.Max(qx, 0.0) * Math.Max(qx, 0.0) + Math.Max(qy, 0.0) * Math.Max(qy, 0.0));
        double inDist = Math.Min(Math.Max(qx, qy), 0.0);
        return outDist + inDist - r;
    }

    private static void DrawCircle(RgbaImage img, int cx, int cy, double radius, byte r, byte g, byte b)
    {
        int ir = (int)Math.Ceiling(radius) + 1;
        for (int dy = -ir; dy <= ir; dy++)
        {
            for (int dx = -ir; dx <= ir; dx++)
            {
                double dist = Math.Sqrt(dx * dx + dy * dy) - radius;
                if (dist > 0.75) continue;
                double cov = Math.Clamp(0.5 - dist, 0.0, 1.0);
                img.BlendPixel(cx + dx, cy + dy, r, g, b, (byte)(cov * 255.0));
            }
        }
    }
}
