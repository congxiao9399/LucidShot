namespace LucidShot.Core;

public readonly record struct NormPoint(double X, double Y);
public readonly record struct NormRect(double X, double Y, double Width, double Height)
{
    public double MinX => X;
    public double MinY => Y;
    public double MaxX => X + Width;
    public double MaxY => Y + Height;
}

public sealed record RecordedCursorSample(double Time, NormPoint Point);
public sealed record RecordedMouseClick(double Time, NormPoint Point);

public sealed record ZoomSegment(
    double StartTime,
    double PeakStartTime,
    double PeakEndTime,
    double EndTime,
    NormPoint FocusPoint,
    double TargetScale);

public sealed record ActiveClickRipple(NormPoint Point, double Progress);

public sealed record ZoomFrameState(
    double Scale,
    NormRect NormalizedViewport,
    NormPoint? CursorPoint,
    ActiveClickRipple? ClickRipple);

/// <summary>
/// Screen Studio-style auto-zoom trajectory engine: click clustering, Catmull-Rom smooth cursor
/// interpolation, click ripple evaluation, and zero-letterbox [0,1] viewport clamping.
/// </summary>
public sealed class ZoomTrajectoryEngine
{
    public double ClusterTimeGap { get; init; } = 1.6;
    public double ClusterDistance { get; init; } = 0.22;
    public double ZoomInDuration { get; init; } = 0.36;
    public double HoldDuration { get; init; } = 1.15;
    public double ZoomOutDuration { get; init; } = 0.44;
    public double RippleDuration { get; init; } = 0.45;

    public IReadOnlyList<ZoomSegment> BuildSegments(
        IReadOnlyList<RecordedMouseClick> clicks,
        double targetScale,
        double totalDuration)
    {
        if (clicks.Count == 0 || totalDuration <= 0.05 || targetScale <= 1.02)
        {
            return Array.Empty<ZoomSegment>();
        }

        var sorted = clicks
            .Where(c => c.Time >= 0 && c.Time <= totalDuration)
            .OrderBy(c => c.Time)
            .ToList();
        if (sorted.Count == 0) return Array.Empty<ZoomSegment>();

        // Cluster nearby rapid clicks into unified zoom holds
        var clusters = new List<List<RecordedMouseClick>>();
        foreach (var click in sorted)
        {
            if (clusters.Count == 0)
            {
                clusters.Add([click]);
                continue;
            }
            var lastCluster = clusters[^1];
            var prev = lastCluster[^1];
            double dt = click.Time - prev.Time;
            double dist = double.Hypot(click.Point.X - prev.Point.X, click.Point.Y - prev.Point.Y);
            if (dt <= ClusterTimeGap && dist <= ClusterDistance)
            {
                lastCluster.Add(click);
            }
            else
            {
                clusters.Add([click]);
            }
        }

        var segments = new List<ZoomSegment>(clusters.Count);
        foreach (var cluster in clusters)
        {
            double firstT = cluster[0].Time;
            double lastT = cluster[^1].Time;
            double avgX = Math.Clamp(cluster.Average(c => c.Point.X), 0.0, 1.0);
            double avgY = Math.Clamp(cluster.Average(c => c.Point.Y), 0.0, 1.0);

            double start = Math.Max(0.0, firstT - ZoomInDuration * 0.45);
            double peakStart = Math.Min(totalDuration, start + ZoomInDuration);
            double peakEnd = Math.Min(totalDuration, Math.Max(peakStart, lastT + HoldDuration));
            double end = Math.Min(totalDuration, peakEnd + ZoomOutDuration);

            // Prevent overlap with previous segment
            if (segments.Count > 0 && start < segments[^1].EndTime)
            {
                start = segments[^1].EndTime;
                peakStart = Math.Min(totalDuration, Math.Max(start, peakStart));
                peakEnd = Math.Min(totalDuration, Math.Max(peakStart, peakEnd));
                end = Math.Min(totalDuration, Math.Max(peakEnd, end));
            }

            segments.Add(new ZoomSegment(start, peakStart, peakEnd, end, new NormPoint(avgX, avgY), Math.Clamp(targetScale, 1.0, 3.0)));
        }

        return segments;
    }

    public ZoomFrameState Evaluate(
        double time,
        IReadOnlyList<ZoomSegment> segments,
        IReadOnlyList<RecordedCursorSample> cursorSamples,
        IReadOnlyList<RecordedMouseClick> clicks,
        bool autoZoomEnabled)
    {
        double scale = 1.0;
        var focus = new NormPoint(0.5, 0.5);

        if (autoZoomEnabled)
        {
            foreach (var seg in segments)
            {
                if (time < seg.StartTime || time > seg.EndTime) continue;

                double factor;
                if (time < seg.PeakStartTime)
                {
                    double u = (time - seg.StartTime) / Math.Max(0.001, seg.PeakStartTime - seg.StartTime);
                    factor = SmoothStep(u);
                }
                else if (time <= seg.PeakEndTime)
                {
                    factor = 1.0;
                }
                else
                {
                    double u = (time - seg.PeakEndTime) / Math.Max(0.001, seg.EndTime - seg.PeakEndTime);
                    factor = 1.0 - SmoothStep(u);
                }

                scale = 1.0 + (seg.TargetScale - 1.0) * factor;
                focus = new NormPoint(
                    0.5 + (seg.FocusPoint.X - 0.5) * factor,
                    0.5 + (seg.FocusPoint.Y - 0.5) * factor);
                break;
            }
        }

        // Zero-letterbox clamping into [0, 1] x [0, 1]
        double vpW = 1.0 / Math.Max(1.0, scale);
        double vpH = 1.0 / Math.Max(1.0, scale);
        double vpX = Math.Clamp(focus.X - vpW * 0.5, 0.0, 1.0 - vpW);
        double vpY = Math.Clamp(focus.Y - vpH * 0.5, 0.0, 1.0 - vpH);

        var cursor = InterpolateCursorCatmullRom(time, cursorSamples);
        ActiveClickRipple? ripple = null;
        for (int i = clicks.Count - 1; i >= 0; i--)
        {
            double dt = time - clicks[i].Time;
            if (dt >= 0 && dt <= RippleDuration)
            {
                var pt = new NormPoint(Math.Clamp(clicks[i].Point.X, 0.0, 1.0), Math.Clamp(clicks[i].Point.Y, 0.0, 1.0));
                ripple = new ActiveClickRipple(pt, dt / RippleDuration);
                break;
            }
        }

        return new ZoomFrameState(scale, new NormRect(vpX, vpY, vpW, vpH), cursor, ripple);
    }

    private static double SmoothStep(double t)
    {
        t = Math.Clamp(t, 0.0, 1.0);
        return t * t * (3.0 - 2.0 * t);
    }

    private static NormPoint? InterpolateCursorCatmullRom(double time, IReadOnlyList<RecordedCursorSample> samples)
    {
        if (samples.Count == 0) return null;
        if (samples.Count == 1 || time <= samples[0].Time)
        {
            return ClampPoint(samples[0].Point);
        }
        if (time >= samples[^1].Time)
        {
            return ClampPoint(samples[^1].Point);
        }

        int idx = 0;
        for (int i = 0; i < samples.Count - 1; i++)
        {
            if (time >= samples[i].Time && time <= samples[i + 1].Time)
            {
                idx = i;
                break;
            }
        }

        var p0 = samples[Math.Max(0, idx - 1)].Point;
        var p1 = samples[idx].Point;
        var p2 = samples[idx + 1].Point;
        var p3 = samples[Math.Min(samples.Count - 1, idx + 2)].Point;

        double span = Math.Max(0.0001, samples[idx + 1].Time - samples[idx].Time);
        double t = Math.Clamp((time - samples[idx].Time) / span, 0.0, 1.0);
        double t2 = t * t;
        double t3 = t2 * t;

        double x = 0.5 * ((2 * p1.X) + (-p0.X + p2.X) * t + (2 * p0.X - 5 * p1.X + 4 * p2.X - p3.X) * t2 + (-p0.X + 3 * p1.X - 3 * p2.X + p3.X) * t3);
        double y = 0.5 * ((2 * p1.Y) + (-p0.Y + p2.Y) * t + (2 * p0.Y - 5 * p1.Y + 4 * p2.Y - p3.Y) * t2 + (-p0.Y + 3 * p1.Y - 3 * p2.Y + p3.Y) * t3);
        return ClampPoint(new NormPoint(x, y));
    }

    private static NormPoint ClampPoint(NormPoint p) =>
        new(Math.Clamp(p.X, 0.0, 1.0), Math.Clamp(p.Y, 0.0, 1.0));
}
