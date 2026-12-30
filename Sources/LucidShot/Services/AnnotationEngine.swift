import Foundation
import AppKit
import CoreGraphics
import CoreImage
import LucidShotCore

enum AnnotationTool: Equatable {
    case none
    case select
    case rectangle
    case ellipse
    case arrow
    case brush
    case highlighter
    case stepNumber
    case text
    case sticker
    case mosaic
    case blur
}

enum ArrowStyle: Int, CaseIterable, Identifiable, Equatable {
    case solid       = 0 // 实心经典直箭头
    case thin        = 1 // 极简细线开放箭头
    case doubleEnded = 2 // 双向对比箭头
    case dotTail     = 3 // 圆点起止标注箭头
    case curved      = 4 // 优雅弧线弯箭头

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .solid:       return L10n.tr("Solid")
        case .thin:        return L10n.tr("Thin")
        case .doubleEnded: return L10n.tr("Double")
        case .dotTail:     return L10n.tr("Dot")
        case .curved:      return L10n.tr("Curved")
        }
    }

    var symbol: String {
        switch self {
        case .solid:       return "arrow.up.right"
        case .thin:        return "arrow.right"
        case .doubleEnded: return "arrow.left.and.right"
        case .dotTail:     return "point.topleft.down.curvedto.point.bottomright.up"
        case .curved:      return "arrow.turn.up.right"
        }
    }
}

enum CaptureSelectionShape: Equatable {
    case rectangle
    case ellipse
}

enum StickerResizeCorner: CaseIterable {
    case topLeft, topRight, bottomRight, bottomLeft
}

struct AnnotationItem: Identifiable {
    static let minStickerSize: CGFloat = 16
    static let maxStickerSize: CGFloat = 360

    let id = UUID()
    let tool: AnnotationTool
    var color: NSColor
    let lineWidth: CGFloat
    var startPoint: CGPoint
    var endPoint: CGPoint
    var points: [CGPoint]
    var text: String = ""
    var stepIndex: Int = 1
    var stickerKind: StickerKind? = nil
    var stickerSize: CGFloat = 56
    var arrowStyle: ArrowStyle = .solid
    var isDashed: Bool = false

    var stickerBoxMultiplier: CGFloat {
        if case .customImage = stickerKind { return 1.45 }
        return 1.15
    }

    /// 计算标注在视图坐标系中的外接包围盒（供点选命中与虚线选中框使用）
    func boundingRect() -> CGRect {
        switch tool {
        case .rectangle, .ellipse, .blur:
            return CGRect(
                x: min(startPoint.x, endPoint.x),
                y: min(startPoint.y, endPoint.y),
                width: max(12, abs(endPoint.x - startPoint.x)),
                height: max(12, abs(endPoint.y - startPoint.y))
            ).insetBy(dx: -6, dy: -6)

        case .arrow:
            if arrowStyle == .curved {
                let ctrl = Self.curvedArrowControlPoint(from: startPoint, to: endPoint)
                let minX = min(startPoint.x, min(endPoint.x, ctrl.x))
                let maxX = max(startPoint.x, max(endPoint.x, ctrl.x))
                let minY = min(startPoint.y, min(endPoint.y, ctrl.y))
                let maxY = max(startPoint.y, max(endPoint.y, ctrl.y))
                return CGRect(x: minX, y: minY, width: max(14, maxX - minX), height: max(14, maxY - minY)).insetBy(dx: -8, dy: -8)
            }
            return CGRect(
                x: min(startPoint.x, endPoint.x),
                y: min(startPoint.y, endPoint.y),
                width: max(12, abs(endPoint.x - startPoint.x)),
                height: max(12, abs(endPoint.y - startPoint.y))
            ).insetBy(dx: -8, dy: -8)

        case .brush, .highlighter, .mosaic:
            guard !points.isEmpty else {
                return CGRect(x: startPoint.x - 10, y: startPoint.y - 10, width: 20, height: 20)
            }
            let xs = points.map(\.x)
            let ys = points.map(\.y)
            let minX = xs.min() ?? startPoint.x
            let maxX = xs.max() ?? startPoint.x
            let minY = ys.min() ?? startPoint.y
            let maxY = ys.max() ?? startPoint.y
            let pad: CGFloat = tool == .highlighter ? 14 : 10
            return CGRect(x: minX - pad, y: minY - pad, width: max(18, maxX - minX + pad * 2), height: max(18, maxY - minY + pad * 2))

        case .stepNumber:
            return CGRect(x: startPoint.x - 16, y: startPoint.y - 16, width: 32, height: 32)

        case .text:
            let font = NSFont.systemFont(ofSize: 16, weight: .semibold)
            let sz = (text as NSString).size(withAttributes: [.font: font])
            return CGRect(x: startPoint.x - 4, y: startPoint.y - 4, width: max(32, sz.width + 10), height: max(22, sz.height + 8))

        case .sticker:
            let side = stickerSize * stickerBoxMultiplier
            return CGRect(x: startPoint.x - side / 2, y: startPoint.y - side / 2, width: side, height: side)

        case .none, .select:
            return .zero
        }
    }

    /// 精确点选命中检测
    func hitTest(_ pt: CGPoint) -> Bool {
        let box = boundingRect()
        guard box.contains(pt) else { return false }

        switch tool {
        case .brush, .highlighter, .mosaic:
            let threshold: CGFloat = (tool == .highlighter || tool == .mosaic) ? 16 : 11
            for p in points {
                if hypot(p.x - pt.x, p.y - pt.y) <= threshold {
                    return true
                }
            }
            return false

        case .arrow:
            if arrowStyle == .curved {
                let ctrl = Self.curvedArrowControlPoint(from: startPoint, to: endPoint)
                var prev = startPoint
                for step in 1...12 {
                    let t = CGFloat(step) / 12.0
                    let mt = 1.0 - t
                    let curr = CGPoint(
                        x: mt * mt * startPoint.x + 2 * mt * t * ctrl.x + t * t * endPoint.x,
                        y: mt * mt * startPoint.y + 2 * mt * t * ctrl.y + t * t * endPoint.y
                    )
                    if distanceFromPoint(pt, toSegment: prev, curr) <= 13 {
                        return true
                    }
                    prev = curr
                }
                return false
            }
            return distanceFromPoint(pt, toSegment: startPoint, endPoint) <= 12

        case .rectangle:
            let r = CGRect(
                x: min(startPoint.x, endPoint.x),
                y: min(startPoint.y, endPoint.y),
                width: abs(endPoint.x - startPoint.x),
                height: abs(endPoint.y - startPoint.y)
            )
            // 点在边框附近或内部都允许选中（大框优先边线，中小框整个都好点中）
            let nearEdge = abs(pt.x - r.minX) <= 12 || abs(pt.x - r.maxX) <= 12 ||
                           abs(pt.y - r.minY) <= 12 || abs(pt.y - r.maxY) <= 12
            return nearEdge || (r.width < 140 && r.height < 140)

        case .ellipse:
            let r = CGRect(
                x: min(startPoint.x, endPoint.x),
                y: min(startPoint.y, endPoint.y),
                width: max(1, abs(endPoint.x - startPoint.x)),
                height: max(1, abs(endPoint.y - startPoint.y))
            )
            let rx = r.width / 2
            let ry = r.height / 2
            let dx = (pt.x - r.midX) / max(1, rx)
            let dy = (pt.y - r.midY) / max(1, ry)
            let norm = sqrt(dx * dx + dy * dy)
            let edgeTolerance = max(0.16, 14.0 / max(1, min(rx, ry)))
            return abs(norm - 1.0) <= edgeTolerance || (norm <= 1.0 && r.width < 140 && r.height < 140)

        case .stepNumber, .text, .sticker, .blur:
            return true

        case .none, .select:
            return false
        }
    }

    /// 平移整条标注
    mutating func translateBy(dx: CGFloat, dy: CGFloat) {
        startPoint.x += dx
        startPoint.y += dy
        endPoint.x += dx
        endPoint.y += dy
        points = points.map { CGPoint(x: $0.x + dx, y: $0.y + dy) }
    }

    // MARK: - 贴纸四角自由缩放辅助

    func stickerCornerPoint(_ corner: StickerResizeCorner) -> CGPoint {
        let box = boundingRect()
        switch corner {
        case .topLeft:     return CGPoint(x: box.minX, y: box.minY)
        case .topRight:    return CGPoint(x: box.maxX, y: box.minY)
        case .bottomRight: return CGPoint(x: box.maxX, y: box.maxY)
        case .bottomLeft:  return CGPoint(x: box.minX, y: box.maxY)
        }
    }

    func stickerOppositeCorner(_ corner: StickerResizeCorner) -> CGPoint {
        switch corner {
        case .topLeft:     return stickerCornerPoint(.bottomRight)
        case .topRight:    return stickerCornerPoint(.bottomLeft)
        case .bottomRight: return stickerCornerPoint(.topLeft)
        case .bottomLeft:  return stickerCornerPoint(.topRight)
        }
    }

    func hitTestStickerCorner(_ pt: CGPoint) -> StickerResizeCorner? {
        guard tool == .sticker else { return nil }
        for corner in StickerResizeCorner.allCases {
            let c = stickerCornerPoint(corner)
            if hypot(pt.x - c.x, pt.y - c.y) <= 11 {
                return corner
            }
        }
        return nil
    }

    /// 锁定对角点，拖拽角点实现像素跟手等比缩放
    mutating func resizeSticker(draggingCorner corner: StickerResizeCorner, to pt: CGPoint, anchorOpposite anchor: CGPoint) {
        guard tool == .sticker else { return }
        let mult = stickerBoxMultiplier
        let rawSide = max(abs(pt.x - anchor.x), abs(pt.y - anchor.y))
        let newSize = min(Self.maxStickerSize, max(Self.minStickerSize, rawSide / mult))
        let side = newSize * mult

        let dirX: CGFloat = (corner == .topRight || corner == .bottomRight) ? 1 : -1
        let dirY: CGFloat = (corner == .bottomLeft || corner == .bottomRight) ? 1 : -1
        let newCenter = CGPoint(x: anchor.x + dirX * side / 2, y: anchor.y + dirY * side / 2)

        stickerSize = newSize
        startPoint = newCenter
        endPoint = newCenter
        points = [newCenter]
    }

    /// 按住盖章拖动时，以落点为中心直接拉出任意大小的贴纸
    mutating func resizeStickerCentered(toDragPoint pt: CGPoint) {
        guard tool == .sticker else { return }
        let mult = stickerBoxMultiplier
        let rawSide = max(abs(pt.x - startPoint.x), abs(pt.y - startPoint.y)) * 2.0
        stickerSize = min(Self.maxStickerSize, max(Self.minStickerSize, rawSide / mult))
    }

    static func curvedArrowControlPoint(from p1: CGPoint, to p2: CGPoint) -> CGPoint {
        let dx = p2.x - p1.x
        let dy = p2.y - p1.y
        let dist = hypot(dx, dy)
        guard dist > 1 else { return p1 }
        let mid = CGPoint(x: (p1.x + p2.x) / 2, y: (p1.y + p2.y) / 2)
        // 向法线方向优雅拱起约 24% 弦长
        let nx = -dy / dist
        let ny = dx / dist
        let bend = min(90, max(16, dist * 0.24))
        return CGPoint(x: mid.x + nx * bend, y: mid.y + ny * bend)
    }

    private func distanceFromPoint(_ p: CGPoint, toSegment a: CGPoint, _ b: CGPoint) -> CGFloat {
        let abx = b.x - a.x
        let aby = b.y - a.y
        let len2 = abx * abx + aby * aby
        guard len2 > 0.001 else { return hypot(p.x - a.x, p.y - a.y) }
        let t = max(0, min(1, ((p.x - a.x) * abx + (p.y - a.y) * aby) / len2))
        let proj = CGPoint(x: a.x + t * abx, y: a.y + t * aby)
        return hypot(p.x - proj.x, p.y - proj.y)
    }
}

final class AnnotationRenderer {
    // 懒创建并在截图/标注结束后主动释放 Metal CIContext，杜绝闲置占用 ~20MB GPU IOAccelerator 显存
    private static var _ciContext: CIContext?
    private static var blurCache: [UUID: (rect: CGRect, image: CGImage)] = [:]
    private static var mosaicCache: [UUID: (count: Int, cells: [(CGRect, CGColor)])] = [:]

    private static func activeCIContext() -> CIContext {
        if let existing = _ciContext { return existing }
        let ctx = CIContext(options: [.useSoftwareRenderer: false, .cacheIntermediates: false])
        _ciContext = ctx
        return ctx
    }

    static func clearCaches(releaseContext: Bool = true) {
        blurCache.removeAll()
        mosaicCache.removeAll()
        if releaseContext {
            _ciContext?.clearCaches()
            _ciContext = nil
        }
    }

    /// 绘制单条标注（支持视图预览与 Retina 像素级合成，高斯模糊与马赛克全缓存零卡顿）
    static func draw(
        item: AnnotationItem,
        in ctx: CGContext,
        sourceCGImage: CGImage,
        viewBounds: CGRect,
        scale: CGFloat,
        isSelected: Bool = false,
        pixelSampler: FastPixelSampler? = nil
    ) {
        let s = scale
        ctx.saveGState()
        ctx.setStrokeColor(item.color.cgColor)
        ctx.setFillColor(item.color.cgColor)
        ctx.setLineWidth(item.lineWidth * s)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        switch item.tool {
        case .rectangle:
            let r = CGRect(
                x: min(item.startPoint.x, item.endPoint.x) * s,
                y: min(item.startPoint.y, item.endPoint.y) * s,
                width: abs(item.endPoint.x - item.startPoint.x) * s,
                height: abs(item.endPoint.y - item.startPoint.y) * s
            )
            if item.isDashed {
                ctx.setLineDash(phase: 0, lengths: [max(6, item.lineWidth * 2.2) * s, max(4, item.lineWidth * 1.5) * s])
            }
            let path = CGPath(roundedRect: r, cornerWidth: 4 * s, cornerHeight: 4 * s, transform: nil)
            ctx.addPath(path)
            ctx.strokePath()

        case .ellipse:
            let r = CGRect(
                x: min(item.startPoint.x, item.endPoint.x) * s,
                y: min(item.startPoint.y, item.endPoint.y) * s,
                width: abs(item.endPoint.x - item.startPoint.x) * s,
                height: abs(item.endPoint.y - item.startPoint.y) * s
            )
            if item.isDashed {
                ctx.setLineDash(phase: 0, lengths: [max(6, item.lineWidth * 2.2) * s, max(4, item.lineWidth * 1.5) * s])
            }
            ctx.strokeEllipse(in: r)

        case .arrow:
            let p1 = CGPoint(x: item.startPoint.x * s, y: item.startPoint.y * s)
            let p2 = CGPoint(x: item.endPoint.x * s, y: item.endPoint.y * s)
            let dist = hypot(p2.x - p1.x, p2.y - p1.y)
            guard dist > 2 else { break }

            let headLen: CGFloat = max(13, item.lineWidth * 3.8) * s
            let spread: CGFloat = .pi / 6

            switch item.arrowStyle {
            case .solid:
                let angle = atan2(p2.y - p1.y, p2.x - p1.x)
                let shaftEnd = CGPoint(x: p2.x - cos(angle) * headLen * 0.65, y: p2.y - sin(angle) * headLen * 0.65)
                ctx.move(to: p1)
                ctx.addLine(to: shaftEnd)
                ctx.strokePath()
                drawSolidArrowHead(at: p2, angle: angle, headLen: headLen, spread: spread, in: ctx)

            case .thin:
                let angle = atan2(p2.y - p1.y, p2.x - p1.x)
                ctx.move(to: p1)
                ctx.addLine(to: p2)
                ctx.strokePath()
                drawOpenArrowHead(at: p2, angle: angle, headLen: headLen * 0.95, spread: .pi / 5.2, in: ctx)

            case .doubleEnded:
                let angle = atan2(p2.y - p1.y, p2.x - p1.x)
                let inset = min(dist * 0.35, headLen * 0.62)
                let s1 = CGPoint(x: p1.x + cos(angle) * inset, y: p1.y + sin(angle) * inset)
                let s2 = CGPoint(x: p2.x - cos(angle) * inset, y: p2.y - sin(angle) * inset)
                ctx.move(to: s1)
                ctx.addLine(to: s2)
                ctx.strokePath()
                drawSolidArrowHead(at: p2, angle: angle, headLen: headLen * 0.92, spread: spread, in: ctx)
                drawSolidArrowHead(at: p1, angle: angle + .pi, headLen: headLen * 0.92, spread: spread, in: ctx)

            case .dotTail:
                let angle = atan2(p2.y - p1.y, p2.x - p1.x)
                let shaftEnd = CGPoint(x: p2.x - cos(angle) * headLen * 0.65, y: p2.y - sin(angle) * headLen * 0.65)
                ctx.move(to: p1)
                ctx.addLine(to: shaftEnd)
                ctx.strokePath()
                drawSolidArrowHead(at: p2, angle: angle, headLen: headLen, spread: spread, in: ctx)
                // 起点精致空心白边圆点
                let dotR = max(4.2, item.lineWidth * 1.45) * s
                let dotRect = CGRect(x: p1.x - dotR, y: p1.y - dotR, width: dotR * 2, height: dotR * 2)
                ctx.fillEllipse(in: dotRect)
                ctx.saveGState()
                ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.9).cgColor)
                ctx.setLineWidth(1.4 * s)
                ctx.strokeEllipse(in: dotRect)
                ctx.restoreGState()

            case .curved:
                let ctrlLocal = AnnotationItem.curvedArrowControlPoint(from: item.startPoint, to: item.endPoint)
                let ctrl = CGPoint(x: ctrlLocal.x * s, y: ctrlLocal.y * s)
                // 二次贝塞尔曲线在终点处的切线方向 = p2 - ctrl
                let tangentAngle = atan2(p2.y - ctrl.y, p2.x - ctrl.x)
                let curveEnd = CGPoint(
                    x: p2.x - cos(tangentAngle) * headLen * 0.55,
                    y: p2.y - sin(tangentAngle) * headLen * 0.55
                )
                ctx.move(to: p1)
                ctx.addQuadCurve(to: curveEnd, control: ctrl)
                ctx.strokePath()
                drawSolidArrowHead(at: p2, angle: tangentAngle, headLen: headLen, spread: spread, in: ctx)
            }

        case .brush:
            guard item.points.count >= 2 else { break }
            ctx.move(to: CGPoint(x: item.points[0].x * s, y: item.points[0].y * s))
            for pt in item.points.dropFirst() {
                ctx.addLine(to: CGPoint(x: pt.x * s, y: pt.y * s))
            }
            ctx.strokePath()

        case .highlighter:
            guard item.points.count >= 2 else { break }
            // 半透明荧光笔（正片叠底混合，高亮醒目且绝不遮挡底层文字）
            ctx.saveGState()
            ctx.setBlendMode(.multiply)
            ctx.setStrokeColor(item.color.withAlphaComponent(0.38).cgColor)
            ctx.setLineWidth(max(14, item.lineWidth * 5.0) * s)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.move(to: CGPoint(x: item.points[0].x * s, y: item.points[0].y * s))
            for pt in item.points.dropFirst() {
                ctx.addLine(to: CGPoint(x: pt.x * s, y: pt.y * s))
            }
            ctx.strokePath()
            ctx.restoreGState()

        case .stepNumber:
            let radius: CGFloat = 13 * s
            let center = CGPoint(x: item.startPoint.x * s, y: item.startPoint.y * s)
            let circleRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: 1 * s), blur: 4 * s, color: NSColor.black.withAlphaComponent(0.40).cgColor)
            ctx.setFillColor(item.color.cgColor)
            ctx.fillEllipse(in: circleRect)
            ctx.restoreGState()

            ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.92).cgColor)
            ctx.setLineWidth(1.6 * s)
            ctx.strokeEllipse(in: circleRect)

            let numStr = "\(item.stepIndex)"
            let font = NSFont.monospacedDigitSystemFont(ofSize: 13.5 * s, weight: .bold)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: item.color == .white ? NSColor.black : NSColor.white
            ]
            drawFlippedAttributedString(NSAttributedString(string: numStr, attributes: attrs), centeredAt: center, in: ctx)

        case .text:
            guard !item.text.isEmpty else { break }
            let font = NSFont.systemFont(ofSize: 16 * s, weight: .semibold)
            let shadow = NSShadow()
            shadow.shadowColor = NSColor.black.withAlphaComponent(0.45)
            shadow.shadowOffset = NSSize(width: 0, height: -1 * s)
            shadow.shadowBlurRadius = 2.5 * s
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: item.color,
                .shadow: shadow
            ]
            let attrStr = NSAttributedString(string: item.text, attributes: attrs)
            let pt = CGPoint(x: item.startPoint.x * s, y: item.startPoint.y * s)
            drawFlippedAttributedString(attrStr, atTopLeft: pt, in: ctx)

        case .sticker:
            guard let kind = item.stickerKind else { break }
            let center = CGPoint(x: item.startPoint.x * s, y: item.startPoint.y * s)
            let sz = item.stickerSize * s

            switch kind {
            case .emoji(let emoji):
                let font = NSFont.systemFont(ofSize: sz * 0.92)
                let shadow = NSShadow()
                shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
                shadow.shadowOffset = NSSize(width: 0, height: -2 * s)
                shadow.shadowBlurRadius = 4 * s
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .shadow: shadow
                ]
                drawFlippedAttributedString(NSAttributedString(string: emoji, attributes: attrs), centeredAt: center, in: ctx)

            case .symbol(let symbolName):
                let cfg = NSImage.SymbolConfiguration(pointSize: sz * 0.68, weight: .bold)
                if let symImg = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)?.withSymbolConfiguration(cfg) {
                    // 高对比柔和圆底托盘 + 彩色高清矢量符号
                    let badgeR = sz * 0.56
                    let badgeRect = CGRect(x: center.x - badgeR, y: center.y - badgeR, width: badgeR * 2, height: badgeR * 2)
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: 2 * s), blur: 6 * s, color: NSColor.black.withAlphaComponent(0.25).cgColor)
                    ctx.setFillColor(NSColor.white.withAlphaComponent(0.95).cgColor)
                    ctx.fillEllipse(in: badgeRect)
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.setStrokeColor(item.color.withAlphaComponent(0.28).cgColor)
                    ctx.setLineWidth(1.4 * s)
                    ctx.strokeEllipse(in: badgeRect)
                    ctx.restoreGState()

                    let tinted = tintSymbolImage(symImg, with: item.color)
                    let drawSz = tinted.size
                    let maxInner = sz * 0.72
                    let ratio = min(maxInner / max(1, drawSz.width), maxInner / max(1, drawSz.height))
                    let rw = drawSz.width * ratio
                    let rh = drawSz.height * ratio
                    let drawRect = CGRect(x: center.x - rw / 2, y: center.y - rh / 2, width: rw, height: rh)
                    let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: true)
                    NSGraphicsContext.saveGraphicsState()
                    NSGraphicsContext.current = nsCtx
                    tinted.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0, respectFlipped: true, hints: nil)
                    NSGraphicsContext.restoreGraphicsState()
                }

            case .customImage(let filename):
                if let cgSticker = StickerLibrary.cachedCGImage(named: filename) {
                    let maxSide = sz * 1.45
                    let ratio = min(maxSide / max(1, CGFloat(cgSticker.width)), maxSide / max(1, CGFloat(cgSticker.height)))
                    let rw = CGFloat(cgSticker.width) * ratio
                    let rh = CGFloat(cgSticker.height) * ratio
                    let drawRect = CGRect(x: center.x - rw / 2, y: center.y - rh / 2, width: rw, height: rh)
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: 2 * s), blur: 6 * s, color: NSColor.black.withAlphaComponent(0.22).cgColor)
                    ctx.translateBy(x: 0, y: drawRect.minY + drawRect.maxY)
                    ctx.scaleBy(x: 1, y: -1)
                    ctx.interpolationQuality = .high
                    ctx.draw(cgSticker, in: drawRect)
                    ctx.restoreGState()
                }
            }

        case .mosaic:
            let block: CGFloat = 10.0
            let cells: [(CGRect, CGColor)]
            if scale == 1.0, let cached = mosaicCache[item.id], cached.count == item.points.count {
                cells = cached.cells
            } else {
                let sampler = pixelSampler ?? FastPixelSampler(cgImage: sourceCGImage)
                let scaleX = CGFloat(sourceCGImage.width) / max(1, viewBounds.width)
                let scaleY = CGFloat(sourceCGImage.height) / max(1, viewBounds.height)
                var drawnCells = Set<Int64>()
                var built: [(CGRect, CGColor)] = []
                built.reserveCapacity(item.points.count * 4)

                for pt in item.points {
                    let cx = floor(pt.x / block) * block
                    let cy = floor(pt.y / block) * block
                    for dx in stride(from: -block, through: block, by: block) {
                        for dy in stride(from: -block, through: block, by: block) {
                            let bx = cx + dx
                            let by = cy + dy
                            let key = (Int64(Int(bx)) << 32) ^ Int64(UInt32(bitPattern: Int32(by)))
                            if drawnCells.insert(key).inserted {
                                let sx = Int(bx * scaleX)
                                let sy = Int(by * scaleY)
                                let c = sampler.srgbColor(atPixelX: sx, pixelY: sy) ?? NSColor(white: 0.45, alpha: 1)
                                built.append((CGRect(x: bx, y: by, width: block, height: block), c.cgColor))
                            }
                        }
                    }
                }
                if scale == 1.0 {
                    mosaicCache[item.id] = (item.points.count, built)
                }
                cells = built
            }

            for (rect, color) in cells {
                ctx.setFillColor(color)
                ctx.fill(CGRect(x: rect.minX * s, y: rect.minY * s, width: rect.width * s, height: rect.height * s))
            }

        case .blur:
            let viewRect = CGRect(
                x: min(item.startPoint.x, item.endPoint.x),
                y: min(item.startPoint.y, item.endPoint.y),
                width: abs(item.endPoint.x - item.startPoint.x),
                height: abs(item.endPoint.y - item.startPoint.y)
            )
            guard viewRect.width >= 6, viewRect.height >= 6 else { break }

            let blurredCG: CGImage?
            if let cached = blurCache[item.id], cached.rect == viewRect {
                blurredCG = cached.image
            } else {
                let scaleX = CGFloat(sourceCGImage.width) / max(1, viewBounds.width)
                let scaleY = CGFloat(sourceCGImage.height) / max(1, viewBounds.height)
                let pxRect = CGRect(
                    x: max(0, viewRect.minX * scaleX),
                    y: max(0, viewRect.minY * scaleY),
                    width: min(CGFloat(sourceCGImage.width) - max(0, viewRect.minX * scaleX), viewRect.width * scaleX),
                    height: min(CGFloat(sourceCGImage.height) - max(0, viewRect.minY * scaleY), viewRect.height * scaleY)
                ).integral

                if pxRect.width >= 4, pxRect.height >= 4,
                   let cropped = sourceCGImage.cropping(to: pxRect) {
                    let ciInput = CIImage(cgImage: cropped)
                    let blurRadius = max(8.0, min(28.0, min(pxRect.width, pxRect.height) * 0.14))
                    let blurred = ciInput
                        .clampedToExtent()
                        .applyingGaussianBlur(sigma: blurRadius)
                        .cropped(to: ciInput.extent)
                    if let rendered = activeCIContext().createCGImage(blurred, from: ciInput.extent) {
                        blurCache[item.id] = (viewRect, rendered)
                        blurredCG = rendered
                    } else {
                        blurredCG = nil
                    }
                } else {
                    blurredCG = nil
                }
            }

            if let blurredCG = blurredCG {
                let drawRect = CGRect(
                    x: viewRect.minX * s,
                    y: viewRect.minY * s,
                    width: viewRect.width * s,
                    height: viewRect.height * s
                )
                ctx.saveGState()
                let clipPath = CGPath(roundedRect: drawRect, cornerWidth: 4 * s, cornerHeight: 4 * s, transform: nil)
                ctx.addPath(clipPath)
                ctx.clip()
                ctx.translateBy(x: 0, y: drawRect.minY + drawRect.maxY)
                ctx.scaleBy(x: 1, y: -1)
                ctx.draw(blurredCG, in: drawRect)
                ctx.restoreGState()
            }

        case .none, .select:
            break
        }

        // 选中高亮虚线框（仅视图编辑态绘制，scale == 1）
        if isSelected {
            drawSelectionChrome(for: item, in: ctx, scale: s)
        }

        ctx.restoreGState()
    }

    /// 绘制标注选中框（贴纸额外绘制四角自由缩放蓝点与实时尺寸角标，可单独调用以避免被选区裁剪）
    static func drawSelectionChrome(for item: AnnotationItem, in ctx: CGContext, scale: CGFloat = 1.0) {
        let s = scale
        let box = item.boundingRect()
        let selRect = CGRect(x: box.minX * s, y: box.minY * s, width: box.width * s, height: box.height * s)
        let accent = NSColor(srgbRed: 0.12, green: 0.43, blue: 0.96, alpha: 0.95)

        ctx.saveGState()
        ctx.setStrokeColor(accent.cgColor)
        ctx.setLineWidth(1.4 * s)
        ctx.setLineDash(phase: 0, lengths: [4 * s, 3 * s])
        let path = CGPath(roundedRect: selRect, cornerWidth: 5 * s, cornerHeight: 5 * s, transform: nil)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()

        if item.tool == .sticker {
            let handleD: CGFloat = 9.0 * s
            for corner in StickerResizeCorner.allCases {
                let cp = item.stickerCornerPoint(corner)
                let hr = CGRect(x: cp.x * s - handleD / 2, y: cp.y * s - handleD / 2, width: handleD, height: handleD)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: 1 * s), blur: 3 * s, color: NSColor.black.withAlphaComponent(0.28).cgColor)
                ctx.setFillColor(NSColor.white.cgColor)
                ctx.fillEllipse(in: hr)
                ctx.restoreGState()

                ctx.saveGState()
                ctx.setStrokeColor(accent.cgColor)
                ctx.setLineWidth(1.8 * s)
                ctx.strokeEllipse(in: hr)
                ctx.restoreGState()
            }

            // 实时像素尺寸小角标
            let badgeText = "\(Int(round(item.stickerSize))) px"
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 10 * s, weight: .semibold),
                .foregroundColor: NSColor.white
            ]
            let attrStr = NSAttributedString(string: badgeText, attributes: attrs)
            let tSize = attrStr.size()
            let pillW = tSize.width + 10 * s
            let pillH = tSize.height + 4 * s
            let pillRect = CGRect(
                x: selRect.midX - pillW / 2,
                y: selRect.maxY + 6 * s,
                width: pillW,
                height: pillH
            )
            let pillPath = CGPath(roundedRect: pillRect, cornerWidth: 4.5 * s, cornerHeight: 4.5 * s, transform: nil)
            ctx.saveGState()
            ctx.setFillColor(accent.withAlphaComponent(0.92).cgColor)
            ctx.addPath(pillPath)
            ctx.fillPath()
            ctx.restoreGState()
            drawFlippedAttributedString(attrStr, centeredAt: CGPoint(x: pillRect.midX, y: pillRect.midY), in: ctx)
        }
    }

    private static func drawSolidArrowHead(at tip: CGPoint, angle: CGFloat, headLen: CGFloat, spread: CGFloat, in ctx: CGContext) {
        let a1 = CGPoint(x: tip.x - headLen * cos(angle - spread), y: tip.y - headLen * sin(angle - spread))
        let a2 = CGPoint(x: tip.x - headLen * cos(angle + spread), y: tip.y - headLen * sin(angle + spread))
        let notch = CGPoint(x: tip.x - headLen * 0.72 * cos(angle), y: tip.y - headLen * 0.72 * sin(angle))
        ctx.move(to: tip)
        ctx.addLine(to: a1)
        ctx.addLine(to: notch)
        ctx.addLine(to: a2)
        ctx.closePath()
        ctx.fillPath()
    }

    private static func drawOpenArrowHead(at tip: CGPoint, angle: CGFloat, headLen: CGFloat, spread: CGFloat, in ctx: CGContext) {
        let a1 = CGPoint(x: tip.x - headLen * cos(angle - spread), y: tip.y - headLen * sin(angle - spread))
        let a2 = CGPoint(x: tip.x - headLen * cos(angle + spread), y: tip.y - headLen * sin(angle + spread))
        ctx.move(to: a1)
        ctx.addLine(to: tip)
        ctx.addLine(to: a2)
        ctx.strokePath()
    }

    private static func tintSymbolImage(_ image: NSImage, with color: NSColor) -> NSImage {
        let out = NSImage(size: image.size)
        out.lockFocus()
        let rect = NSRect(origin: .zero, size: image.size)
        image.draw(in: rect)
        color.set()
        rect.fill(using: .sourceAtop)
        out.unlockFocus()
        out.isTemplate = false
        return out
    }

    private static func drawFlippedAttributedString(_ attrStr: NSAttributedString, centeredAt center: CGPoint, in ctx: CGContext) {
        let size = attrStr.size()
        let topLeft = CGPoint(x: center.x - size.width / 2, y: center.y - size.height / 2)
        drawFlippedAttributedString(attrStr, atTopLeft: topLeft, in: ctx)
    }

    private static func drawFlippedAttributedString(_ attrStr: NSAttributedString, atTopLeft pt: CGPoint, in ctx: CGContext) {
        let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: true)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsCtx
        attrStr.draw(at: pt)
        NSGraphicsContext.restoreGraphicsState()
    }

    static func bake(annotations: [AnnotationItem], onto image: NSImage, canvasBounds: CGRect) -> NSImage {
        guard !annotations.isEmpty,
              let baseCG = ScreenCaptureService.cgImage(from: image),
              canvasBounds.width > 0, canvasBounds.height > 0 else {
            return image
        }

        let pw = baseCG.width
        let ph = baseCG.height
        let scale = CGFloat(pw) / canvasBounds.width

        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: pw,
            height: ph,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return image
        }

        ctx.draw(baseCG, in: CGRect(x: 0, y: 0, width: pw, height: ph))
        ctx.saveGState()
        ctx.translateBy(x: 0, y: CGFloat(ph))
        ctx.scaleBy(x: 1, y: -1)
        for item in annotations {
            draw(item: item, in: ctx, sourceCGImage: baseCG, viewBounds: canvasBounds, scale: scale, isSelected: false)
        }
        ctx.restoreGState()

        guard let finalCG = ctx.makeImage() else { return image }
        let out = NSImage(size: image.size)
        let rep = NSBitmapImageRep(cgImage: finalCG)
        rep.size = image.size
        out.addRepresentation(rep)
        return out
    }
}
