import Foundation
import CoreGraphics

public struct ZoomSegment: Equatable, Sendable {
    public let startTime: TimeInterval
    public let endTime: TimeInterval
    public let holdStartTime: TimeInterval
    public let holdEndTime: TimeInterval
    public let focusCenter: CGPoint
    public let targetScale: CGFloat

    public init(
        startTime: TimeInterval,
        endTime: TimeInterval,
        holdStartTime: TimeInterval,
        holdEndTime: TimeInterval,
        focusCenter: CGPoint,
        targetScale: CGFloat
    ) {
        self.startTime = startTime
        self.endTime = endTime
        self.holdStartTime = holdStartTime
        self.holdEndTime = holdEndTime
        self.focusCenter = focusCenter
        self.targetScale = targetScale
    }
}

public struct ZoomFrameState: Equatable, Sendable {
    public let time: TimeInterval
    public let scale: CGFloat
    /// 归一化裁剪视口（保证 100% 落入 [0, 1] x [0, 1] 内，零黑边）
    public let normalizedViewport: CGRect
    /// 平滑后的归一化光标坐标（原点左上角）
    public let cursorPoint: CGPoint?
    /// 点击波纹进度 0...1（nil 表示当前无活跃点击波纹）
    public let activeClickRipple: (point: CGPoint, progress: CGFloat)?

    public static func == (lhs: ZoomFrameState, rhs: ZoomFrameState) -> Bool {
        let rippleEq: Bool
        switch (lhs.activeClickRipple, rhs.activeClickRipple) {
        case (nil, nil):
            rippleEq = true
        case let (.some(a), .some(b)):
            rippleEq = a.point == b.point && a.progress == b.progress
        default:
            rippleEq = false
        }
        return lhs.time == rhs.time &&
            lhs.scale == rhs.scale &&
            lhs.normalizedViewport == rhs.normalizedViewport &&
            lhs.cursorPoint == rhs.cursorPoint &&
            rippleEq
    }
}

/// R3 自动缩放与光标轨迹引擎：点击聚簇 + 边界零黑边夹紧 + Catmull-Rom 平滑
public struct ZoomTrajectoryEngine: Sendable {
    public var clusterTimeGap: TimeInterval
    public var clusterMaxDistance: CGFloat
    public var zoomInDuration: TimeInterval
    public var holdTailDuration: TimeInterval
    public var zoomOutDuration: TimeInterval
    public var rippleDuration: TimeInterval

    public init(
        clusterTimeGap: TimeInterval = 1.6,
        clusterMaxDistance: CGFloat = 0.28,
        zoomInDuration: TimeInterval = 0.42,
        holdTailDuration: TimeInterval = 1.15,
        zoomOutDuration: TimeInterval = 0.48,
        rippleDuration: TimeInterval = 0.45
    ) {
        self.clusterTimeGap = clusterTimeGap
        self.clusterMaxDistance = clusterMaxDistance
        self.zoomInDuration = zoomInDuration
        self.holdTailDuration = holdTailDuration
        self.zoomOutDuration = zoomOutDuration
        self.rippleDuration = rippleDuration
    }

    public func buildSegments(
        clicks: [RecordedMouseClick],
        targetScale: CGFloat,
        totalDuration: TimeInterval
    ) -> [ZoomSegment] {
        let clampedScale = max(1.0, min(3.5, targetScale))
        guard clampedScale > 1.01, !clicks.isEmpty, totalDuration > 0 else { return [] }

        let sorted = clicks
            .map { RecordedMouseClick(time: max(0, $0.time), normalizedPoint: clampPoint($0.normalizedPoint)) }
            .sorted { $0.time < $1.time }

        var clusters: [[RecordedMouseClick]] = []
        for click in sorted {
            if var lastCluster = clusters.last, let prev = lastCluster.last {
                let dt = click.time - prev.time
                let dist = hypot(click.normalizedPoint.x - prev.normalizedPoint.x,
                                 click.normalizedPoint.y - prev.normalizedPoint.y)
                if dt <= clusterTimeGap && dist <= clusterMaxDistance {
                    lastCluster.append(click)
                    clusters[clusters.count - 1] = lastCluster
                    continue
                }
            }
            clusters.append([click])
        }

        var segments: [ZoomSegment] = []
        for cluster in clusters {
            guard let first = cluster.first, let last = cluster.last else { continue }
            let avgX = cluster.map(\.normalizedPoint.x).reduce(0, +) / CGFloat(cluster.count)
            let avgY = cluster.map(\.normalizedPoint.y).reduce(0, +) / CGFloat(cluster.count)
            let center = clampPoint(CGPoint(x: avgX, y: avgY))

            let holdStart = max(0, first.time)
            let holdEnd = min(totalDuration, last.time + holdTailDuration)
            let startTime = max(0, holdStart - zoomInDuration)
            let endTime = min(totalDuration, holdEnd + zoomOutDuration)

            if var prev = segments.last, startTime <= prev.endTime {
                // 合并紧邻段避免缩放反复抽搐
                let mergedCenter = clampPoint(CGPoint(
                    x: (prev.focusCenter.x + center.x) * 0.5,
                    y: (prev.focusCenter.y + center.y) * 0.5
                ))
                prev = ZoomSegment(
                    startTime: prev.startTime,
                    endTime: max(prev.endTime, endTime),
                    holdStartTime: prev.holdStartTime,
                    holdEndTime: max(prev.holdEndTime, holdEnd),
                    focusCenter: mergedCenter,
                    targetScale: clampedScale
                )
                segments[segments.count - 1] = prev
            } else {
                segments.append(ZoomSegment(
                    startTime: startTime,
                    endTime: endTime,
                    holdStartTime: holdStart,
                    holdEndTime: holdEnd,
                    focusCenter: center,
                    targetScale: clampedScale
                ))
            }
        }
        return segments
    }

    public func evaluate(
        at time: TimeInterval,
        segments: [ZoomSegment],
        cursorSamples: [RecordedCursorSample],
        clicks: [RecordedMouseClick],
        autoZoomEnabled: Bool
    ) -> ZoomFrameState {
        var scale: CGFloat = 1.0
        var center = CGPoint(x: 0.5, y: 0.5)

        if autoZoomEnabled, let active = segments.first(where: { time >= $0.startTime && time <= $0.endTime }) {
            let tNorm: CGFloat
            if time < active.holdStartTime {
                let denom = max(0.001, active.holdStartTime - active.startTime)
                tNorm = easeInOutCubic(CGFloat((time - active.startTime) / denom))
            } else if time <= active.holdEndTime {
                tNorm = 1.0
            } else {
                let denom = max(0.001, active.endTime - active.holdEndTime)
                tNorm = 1.0 - easeInOutCubic(CGFloat((time - active.holdEndTime) / denom))
            }
            scale = 1.0 + (active.targetScale - 1.0) * tNorm
            center = CGPoint(
                x: 0.5 + (active.focusCenter.x - 0.5) * tNorm,
                y: 0.5 + (active.focusCenter.y - 0.5) * tNorm
            )
        }

        let viewport = clampedNormalizedViewport(center: center, scale: scale)
        let cursor = smoothedCursorPoint(at: time, samples: cursorSamples)

        let activeRipple: (CGPoint, CGFloat)? = clicks
            .filter { time >= $0.time && (time - $0.time) <= rippleDuration }
            .sorted { $0.time > $1.time }
            .first
            .map { click in
                let p = CGFloat(max(0, min(1, (time - click.time) / max(0.001, rippleDuration))))
                return (clampPoint(click.normalizedPoint), p)
            }

        return ZoomFrameState(
            time: time,
            scale: scale,
            normalizedViewport: viewport,
            cursorPoint: cursor,
            activeClickRipple: activeRipple
        )
    }

    /// 夹紧归一化视口在 [0, 1] x [0, 1] 内，杜绝放大后平移越界产生黑边
    public func clampedNormalizedViewport(center: CGPoint, scale: CGFloat) -> CGRect {
        let safeScale = max(1.0, scale)
        let w = min(1.0, 1.0 / safeScale)
        let h = min(1.0, 1.0 / safeScale)
        let minX = max(0.0, min(1.0 - w, center.x - w * 0.5))
        let minY = max(0.0, min(1.0 - h, center.y - h * 0.5))
        return CGRect(x: minX, y: minY, width: w, height: h)
    }

    /// Catmull-Rom 样条光标轨迹平滑插值
    public func smoothedCursorPoint(at time: TimeInterval, samples: [RecordedCursorSample]) -> CGPoint? {
        guard !samples.isEmpty else { return nil }
        if samples.count == 1 { return clampPoint(samples[0].normalizedPoint) }
        if time <= samples[0].time { return clampPoint(samples[0].normalizedPoint) }
        if time >= samples[samples.count - 1].time { return clampPoint(samples[samples.count - 1].normalizedPoint) }

        var idx = 0
        var low = 0
        var high = samples.count - 1
        while low <= high {
            let mid = (low + high) / 2
            if samples[mid].time <= time {
                idx = mid
                low = mid + 1
            } else {
                high = mid - 1
            }
        }

        let i1 = min(samples.count - 2, max(0, idx))
        let i2 = i1 + 1
        let i0 = max(0, i1 - 1)
        let i3 = min(samples.count - 1, i2 + 1)

        let p0 = samples[i0].normalizedPoint
        let p1 = samples[i1].normalizedPoint
        let p2 = samples[i2].normalizedPoint
        let p3 = samples[i3].normalizedPoint

        let dt = max(0.0001, samples[i2].time - samples[i1].time)
        let t = CGFloat(max(0.0, min(1.0, (time - samples[i1].time) / dt)))

        let t2 = t * t
        let t3 = t2 * t

        let x = 0.5 * (
            (2 * p1.x) +
            (-p0.x + p2.x) * t +
            (2 * p0.x - 5 * p1.x + 4 * p2.x - p3.x) * t2 +
            (-p0.x + 3 * p1.x - 3 * p2.x + p3.x) * t3
        )
        let y = 0.5 * (
            (2 * p1.y) +
            (-p0.y + p2.y) * t +
            (2 * p0.y - 5 * p1.y + 4 * p2.y - p3.y) * t2 +
            (-p0.y + 3 * p1.y - 3 * p2.y + p3.y) * t3
        )
        return clampPoint(CGPoint(x: x, y: y))
    }

    private func clampPoint(_ p: CGPoint) -> CGPoint {
        CGPoint(x: max(0, min(1, p.x)), y: max(0, min(1, p.y)))
    }

    private func easeInOutCubic(_ t: CGFloat) -> CGFloat {
        let x = max(0, min(1, t))
        if x < 0.5 {
            return 4 * x * x * x
        }
        let f = -2 * x + 2
        return 1 - (f * f * f) / 2
    }
}
