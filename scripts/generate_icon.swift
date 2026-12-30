#!/usr/bin/env swift
import AppKit
import CoreGraphics

let args = CommandLine.arguments
guard args.count >= 2 else {
    fputs("Usage: generate_icon.swift <output_iconset_dir>\n", stderr)
    exit(1)
}
let iconsetDir = args[1]
try FileManager.default.createDirectory(atPath: iconsetDir, withIntermediateDirectories: true)

func renderIcon(px: Int) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: px,
        pixelsHigh: px,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = ctx
    let cg = ctx.cgContext

    let s = CGFloat(px)
    let inset = s * 0.08
    let card = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let corner = card.width * 0.225
    let squircle = CGPath(roundedRect: card, cornerWidth: corner, cornerHeight: corner, transform: nil)

    // 深空曜石黑 -> 冷银蓝光学镜头质感背景
    cg.saveGState()
    cg.addPath(squircle)
    cg.clip()
    let cs = CGColorSpaceCreateDeviceRGB()
    let colors = [
        NSColor(srgbRed: 0.06, green: 0.075, blue: 0.11, alpha: 1).cgColor,
        NSColor(srgbRed: 0.09, green: 0.115, blue: 0.17, alpha: 1).cgColor,
        NSColor(srgbRed: 0.11, green: 0.155, blue: 0.25, alpha: 1).cgColor
    ] as CFArray
    let grad = CGGradient(colorsSpace: cs, colors: colors, locations: [0.0, 0.55, 1.0])!
    cg.drawLinearGradient(
        grad,
        start: CGPoint(x: card.minX, y: card.minY),
        end: CGPoint(x: card.maxX, y: card.maxY),
        options: []
    )

    // 居中克制的钴蓝光学光晕
    let glowColors = [
        NSColor(srgbRed: 0.18, green: 0.49, blue: 0.97, alpha: 0.42).cgColor,
        NSColor(srgbRed: 0.18, green: 0.49, blue: 0.97, alpha: 0.0).cgColor
    ] as CFArray
    let glow = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0, 1])!
    cg.drawRadialGradient(
        glow,
        startCenter: CGPoint(x: s * 0.5, y: s * 0.5),
        startRadius: 0,
        endCenter: CGPoint(x: s * 0.5, y: s * 0.5),
        endRadius: s * 0.42,
        options: []
    )
    cg.restoreGState()

    // 顶部冷银细高光描边
    cg.saveGState()
    cg.addPath(squircle)
    cg.setStrokeColor(NSColor.white.withAlphaComponent(0.18).cgColor)
    cg.setLineWidth(max(1, s * 0.014))
    cg.strokePath()
    cg.restoreGState()

    // 精密四角光学取景框
    let vf = card.insetBy(dx: card.width * 0.22, dy: card.height * 0.22)
    let arm = vf.width * 0.25
    let strokeW = max(2, s * 0.048)
    cg.saveGState()
    cg.setStrokeColor(NSColor(srgbRed: 0.94, green: 0.96, blue: 0.99, alpha: 0.96).cgColor)
    cg.setLineWidth(strokeW)
    cg.setLineCap(.round)
    cg.setLineJoin(.round)

    cg.move(to: CGPoint(x: vf.minX, y: vf.minY + arm))
    cg.addLine(to: CGPoint(x: vf.minX, y: vf.minY))
    cg.addLine(to: CGPoint(x: vf.minX + arm, y: vf.minY))

    cg.move(to: CGPoint(x: vf.maxX - arm, y: vf.minY))
    cg.addLine(to: CGPoint(x: vf.maxX, y: vf.minY))
    cg.addLine(to: CGPoint(x: vf.maxX, y: vf.minY + arm))

    cg.move(to: CGPoint(x: vf.minX, y: vf.maxY - arm))
    cg.addLine(to: CGPoint(x: vf.minX, y: vf.maxY))
    cg.addLine(to: CGPoint(x: vf.minX + arm, y: vf.maxY))

    cg.move(to: CGPoint(x: vf.maxX - arm, y: vf.maxY))
    cg.addLine(to: CGPoint(x: vf.maxX, y: vf.maxY))
    cg.addLine(to: CGPoint(x: vf.maxX, y: vf.maxY - arm))
    cg.strokePath()
    cg.restoreGState()

    // 中央钴蓝光学焦点环 + 纯白星芯
    let cx = s * 0.5
    let cy = s * 0.5
    let ringR = s * 0.145
    cg.saveGState()
    cg.setStrokeColor(NSColor(srgbRed: 0.22, green: 0.54, blue: 0.99, alpha: 1.0).cgColor)
    cg.setLineWidth(max(1.5, s * 0.032))
    cg.strokeEllipse(in: CGRect(x: cx - ringR, y: cy - ringR, width: ringR * 2, height: ringR * 2))
    cg.restoreGState()

    let dotR = s * 0.052
    cg.saveGState()
    cg.setFillColor(NSColor.white.cgColor)
    cg.fillEllipse(in: CGRect(x: cx - dotR, y: cy - dotR, width: dotR * 2, height: dotR * 2))
    cg.restoreGState()

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for (name, px) in specs {
    let rep = renderIcon(px: px)
    let data = rep.representation(using: .png, properties: [:])!
    try data.write(to: URL(fileURLWithPath: iconsetDir).appendingPathComponent(name))
}
print("Generated Studio iconset at \(iconsetDir)")
