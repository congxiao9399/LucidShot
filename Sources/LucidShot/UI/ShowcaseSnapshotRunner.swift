import Foundation
import AppKit
import SwiftUI
import AVFoundation
import ImageIO
import UniformTypeIdentifiers
import LucidShotCore

/// Realistic, crisp macOS SaaS/Dev analytics workspace rendered via SwiftUI so every
/// LucidShot showcase capture (Annotation, Beautify, Auto-Zoom Recording, OCR, Table,
/// Translation, and AI Vision) operates on genuine readable UI instead of blank wireframes.
struct ShowcaseSampleAppView: View {
    var deployed: Bool
    var progress: Double

    private let rows: [(region: String, plan: String, revenue: String, growth: String)] = [
        ("North America", "Enterprise", "$64,200", "+28.4%"),
        ("Europe (EMEA)", "Team Pro", "$41,850", "+22.1%"),
        ("Asia-Pacific", "Growth", "$29,470", "+31.6%"),
        ("Middle East", "Enterprise", "$13,400", "+19.5%")
    ]

    var body: some View {
        VStack(spacing: 0) {
            // macOS top title bar
            HStack(spacing: 12) {
                HStack(spacing: 7) {
                    Circle().fill(Color(hex: 0xFF5F56)).frame(width: 11, height: 11)
                    Circle().fill(Color(hex: 0xFFBD2E)).frame(width: 11, height: 11)
                    Circle().fill(Color(hex: 0x27C93F)).frame(width: 11, height: 11)
                }
                Spacer().frame(width: 8)
                Image(systemName: "bolt.shield.fill")
                    .foregroundStyle(Color(hex: 0x1D6BF2))
                    .font(.system(size: 13, weight: .semibold))
                Text("Nimbus Cloud · Q4 Release Console")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x0F172A))
                Spacer()
                HStack(spacing: 6) {
                    Circle().fill(Color(hex: 0x10B981)).frame(width: 7, height: 7)
                    Text("us-east-1 · Healthy")
                        .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(Color(hex: 0x475569))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color.white, in: Capsule())
                .overlay(Capsule().strokeBorder(Color(hex: 0xE2E8F0), lineWidth: 1))
            }
            .padding(.horizontal, 18)
            .frame(height: 46)
            .background(Color(hex: 0xF1F5F9))

            Rectangle().fill(Color(hex: 0xE2E8F0)).frame(height: 1)

            HStack(spacing: 0) {
                // Left sidebar
                VStack(alignment: .leading, spacing: 6) {
                    Text("WORKSPACE")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color(hex: 0x94A3B8))
                        .padding(.horizontal, 10)
                        .padding(.top, 16)
                        .padding(.bottom, 4)

                    sidebarItem(icon: "chart.bar.xaxis", label: "Q4 Overview", active: true)
                    sidebarItem(icon: "arrow.triangle.branch", label: "Deployments", active: false)
                    sidebarItem(icon: "waveform.path.ecg", label: "Latency & SLA", active: false)
                    sidebarItem(icon: "creditcard", label: "Revenue", active: false)
                    sidebarItem(icon: "lock.shield", label: "Security", active: false)

                    Spacer()

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Release Pipeline")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color(hex: 0x334155))
                        Text("Swift 5.10 · .NET 8")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(Color(hex: 0x64748B))
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color(hex: 0xE2E8F0), lineWidth: 1))
                    .padding(.bottom, 16)
                }
                .padding(.horizontal, 12)
                .frame(width: 196)
                .background(Color(hex: 0xF8FAFC))

                Rectangle().fill(Color(hex: 0xE2E8F0)).frame(width: 1)

                // Main dashboard body
                VStack(alignment: .leading, spacing: 16) {
                    // 3 KPI cards
                    HStack(spacing: 14) {
                        kpiCard(title: "Monthly Revenue", value: "$148,920", delta: "+24.8%", accent: Color(hex: 0x1D6BF2))
                        kpiCard(title: "Active Teams", value: "18,430", delta: "+12.3%", accent: Color(hex: 0x10B981))
                        kpiCard(title: "P99 API Latency", value: "42 ms", delta: "99.98% SLA", accent: Color(hex: 0x7C3AED))
                    }

                    // Lower content split: Q4 Regional Table + Live Release Deployment Card
                    HStack(alignment: .top, spacing: 16) {
                        // Q4 Revenue Table (great for OCR & Smart Table showcase)
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Q4 Regional Revenue Breakdown")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Color(hex: 0x0F172A))
                                Spacer()
                                Text("FY 2026")
                                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                                    .foregroundStyle(Color(hex: 0x64748B))
                            }

                            VStack(spacing: 0) {
                                HStack {
                                    Text("Region").frame(maxWidth: .infinity, alignment: .leading)
                                    Text("Tier").frame(width: 82, alignment: .leading)
                                    Text("Revenue").frame(width: 82, alignment: .trailing)
                                    Text("YoY").frame(width: 64, alignment: .trailing)
                                }
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(Color(hex: 0x64748B))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color(hex: 0xF1F5F9))

                                ForEach(Array(rows.enumerated()), id: \.offset) { idx, row in
                                    HStack {
                                        Text(row.region)
                                            .font(.system(size: 12.5, weight: .medium))
                                            .foregroundStyle(Color(hex: 0x0F172A))
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                        Text(row.plan)
                                            .font(.system(size: 12))
                                            .foregroundStyle(Color(hex: 0x475569))
                                            .frame(width: 82, alignment: .leading)
                                        Text(row.revenue)
                                            .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(Color(hex: 0x0F172A))
                                            .frame(width: 82, alignment: .trailing)
                                        Text(row.growth)
                                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(Color(hex: 0x059669))
                                            .frame(width: 64, alignment: .trailing)
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(idx % 2 == 0 ? Color.white : Color(hex: 0xF8FAFC))
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color(hex: 0xE2E8F0), lineWidth: 1))
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color(hex: 0xE2E8F0), lineWidth: 1))

                        // Right Card: Production Deploy Target (Auto-Zoom Click Focus!)
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Production Rollout")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Color(hex: 0x0F172A))
                                Spacer()
                                Text("v1.3.0")
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color(hex: 0x1D6BF2))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(Color(hex: 0xEFF6FF), in: Capsule())
                            }

                            Text("23/23 checks passed on macOS 15 & Windows 11. Ready for global CDN rollout.")
                                .font(.system(size: 12))
                                .foregroundStyle(Color(hex: 0x475569))
                                .fixedSize(horizontal: false, vertical: true)

                            // Interactive CTA Button centered around x ≈ 0.78, y ≈ 0.59
                            HStack(spacing: 8) {
                                Image(systemName: deployed ? "checkmark.circle.fill" : "paperplane.fill")
                                    .font(.system(size: 13, weight: .semibold))
                                Text(deployed ? "Deployed v1.3.0" : "Deploy Release v1.3.0")
                                    .font(.system(size: 13, weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(
                                deployed ? Color(hex: 0x059669) : Color(hex: 0x1D6BF2),
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                            )

                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    Text(deployed ? "Edge Propagation Complete" : "Build Verification")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(Color(hex: 0x64748B))
                                    Spacer()
                                    Text("\(Int(round(progress * 100)))%")
                                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(Color(hex: 0x0F172A))
                                }
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Color(hex: 0xE2E8F0))
                                        Capsule()
                                            .fill(deployed ? Color(hex: 0x10B981) : Color(hex: 0x1D6BF2))
                                            .frame(width: max(12, geo.size.width * min(1, max(0.08, progress))))
                                    }
                                }
                                .frame(height: 8)
                            }
                            .padding(.top, 4)
                        }
                        .padding(16)
                        .frame(width: 296)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color(hex: 0xE2E8F0), lineWidth: 1))
                    }

                    // Bottom status / code snippet bar
                    HStack(spacing: 12) {
                        Image(systemName: "terminal.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(Color(hex: 0x1D6BF2))
                        Text("swift test  &&  dotnet test  # 23 macOS + 23 Windows tests passed · 0 warnings")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(Color(hex: 0x1E293B))
                        Spacer()
                        Text("github.com/congxiao9399/LucidShot")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Color(hex: 0x1D6BF2))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color(hex: 0xE2E8F0), lineWidth: 1))
                }
                .padding(20)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(Color(hex: 0xF8FAFC))
            }
        }
        .frame(width: 1120, height: 640)
        .background(Color(hex: 0xF8FAFC))
    }

    private func sidebarItem(icon: String, label: String, active: Bool) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(active ? Color(hex: 0x1D6BF2) : Color(hex: 0x64748B))
                .frame(width: 18)
            Text(label)
                .font(.system(size: 12.5, weight: active ? .semibold : .medium))
                .foregroundStyle(active ? Color(hex: 0x0F172A) : Color(hex: 0x475569))
            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(active ? Color(hex: 0xEFF6FF) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
    }

    private func kpiCard(title: String, value: String, delta: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color(hex: 0x64748B))
                Spacer()
                Text(delta)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(accent.opacity(0.11), in: Capsule())
            }
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(Color(hex: 0x0F172A))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(hex: 0xE2E8F0), lineWidth: 1))
    }
}

/// Interactive Capture Overlay + Live Annotations + 8x Magnifier + Actual CaptureToolbarDockView
struct ShowcaseCaptureOverlayView: View {
    let backgroundImage: NSImage
    @StateObject private var toolbarState: CaptureToolbarState = {
        let s = CaptureToolbarState()
        s.activeTool = .arrow
        s.canUndo = true
        s.selectedColorIndex = 0
        s.nextStepNumber = 3
        return s
    }()

    var body: some View {
        ZStack(alignment: .topLeading) {
            Image(nsImage: backgroundImage)
                .resizable()
                .frame(width: 1120, height: 680)

            // Dimmed mask outside capture selection (x: 205..1095, y: 58..515)
            Canvas { ctx, size in
                var full = Path(CGRect(origin: .zero, size: size))
                let sel = CGRect(x: 205, y: 58, width: 890, height: 452)
                full.addRect(sel)
                ctx.fill(full, with: .color(.black.opacity(0.42)), style: FillStyle(eoFill: true))

                // Selection border + corner handles
                ctx.stroke(Path(sel), with: .color(Color(hex: 0x2563EB)), lineWidth: 2)
                let corners = [
                    CGPoint(x: sel.minX, y: sel.minY), CGPoint(x: sel.maxX, y: sel.minY),
                    CGPoint(x: sel.minX, y: sel.maxY), CGPoint(x: sel.maxX, y: sel.maxY)
                ]
                for pt in corners {
                    let handle = CGRect(x: pt.x - 4, y: pt.y - 4, width: 8, height: 8)
                    ctx.fill(Path(ellipseIn: handle), with: .color(.white))
                    ctx.stroke(Path(ellipseIn: handle), with: .color(Color(hex: 0x2563EB)), lineWidth: 1.8)
                }

                // Annotation 1: Highlight box around Monthly Revenue KPI
                let hlRect = CGRect(x: 222, y: 74, width: 280, height: 90)
                ctx.stroke(Path(roundedRect: hlRect, cornerRadius: 12), with: .color(Color(hex: 0xE11D48)), lineWidth: 3)

                // Annotation 2: Amber highlighter bar aligned cleanly over North America revenue row
                let marker = CGRect(x: 545, y: 254, width: 92, height: 22)
                ctx.fill(Path(roundedRect: marker, cornerRadius: 4), with: .color(Color(hex: 0xFACC15).opacity(0.44)))

                // Annotation 3: Bold Coral Arrow pointing to Deploy button
                var arrow = Path()
                arrow.move(to: CGPoint(x: 725, y: 460))
                arrow.addLine(to: CGPoint(x: 842, y: 378))
                ctx.stroke(arrow, with: .color(Color(hex: 0xE11D48)), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))

                var head = Path()
                head.move(to: CGPoint(x: 848, y: 374))
                head.addLine(to: CGPoint(x: 824, y: 377))
                head.addLine(to: CGPoint(x: 837, y: 396))
                head.closeSubpath()
                ctx.fill(head, with: .color(Color(hex: 0xE11D48)))
            }
            .frame(width: 1120, height: 680)

            // Dimension badge above selection
            Text("890 × 452 px  ·  Smart Snap")
                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color(hex: 0x0F172A).opacity(0.88), in: Capsule())
                .offset(x: 205, y: 26)

            // Step number badges ① & ②
            stepBadge("1").offset(x: 208, y: 60)
            stepBadge("2").offset(x: 706, y: 446)

            // 8× Magnifier + HEX Color Picker badge positioned cleanly in quiet left margin (zero overlap)
            VStack(spacing: 5) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(hex: 0x1D6BF2))
                        .frame(width: 92, height: 58)
                    Rectangle().fill(.white.opacity(0.45)).frame(width: 92, height: 1)
                    Rectangle().fill(.white.opacity(0.45)).frame(width: 1, height: 58)
                    RoundedRectangle(cornerRadius: 2).stroke(.white, lineWidth: 1.5).frame(width: 10, height: 10)
                }
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(.white.opacity(0.85), lineWidth: 2))
                Text("#1D6BF2  ·  C")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
            }
            .padding(7)
            .background(Color(hex: 0x0F172A).opacity(0.92), in: RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.28), radius: 12, y: 4)
            .offset(x: 42, y: 368)

            // Actual CaptureToolbarDockView docked directly beneath selection!
            CaptureToolbarDockView(state: toolbarState, onAction: { _ in })
                .offset(x: 340, y: 506)
        }
        .frame(width: 1120, height: 680)
    }

    private func stepBadge(_ num: String) -> some View {
        Text(num)
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 26, height: 26)
            .background(Color(hex: 0xE11D48), in: Circle())
            .overlay(Circle().stroke(.white, lineWidth: 2))
            .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
    }
}

/// Full-feature macOS showcase generator invoked via `--snapshot-recording-preview <dir>`.
@MainActor
enum ShowcaseSnapshotRunner {
    static func runAll(outDir: URL) async throws {
        try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

        // 1. Render real, crisp SwiftUI subject screens (pre-click + post-click sequence) for Auto-Zoom MP4
        let fps = 15
        let duration = 2.6
        let totalFrames = Int(round(duration * Double(fps)))

        var realFrames: [(CGImage, TimeInterval)] = []
        var sampleBeforeCG: CGImage?
        var sampleAfterCG: CGImage?

        for i in 0..<totalFrames {
            let t = Double(i) / Double(fps)
            let deployed = t >= 0.52
            let prog = deployed ? min(1.0, 0.55 + (t - 0.52) * 0.45) : (0.28 + t * 0.45)
            let frameView = ShowcaseSampleAppView(deployed: deployed, progress: prog)
            if let cg = renderViewToCGImage(view: frameView, appearance: NSAppearance(named: .aqua), size: NSSize(width: 1120, height: 640)) {
                realFrames.append((cg, t))
                if i == 0 { sampleBeforeCG = cg }
                if deployed && sampleAfterCG == nil { sampleAfterCG = cg }
            }
        }

        guard let firstCG = sampleBeforeCG else {
            throw NSError(domain: "ShowcaseSnapshotRunner", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to render sample app frame"])
        }
        let sampleNS = NSImage(cgImage: firstCG, size: NSSize(width: 1120, height: 640))

        // Click lands directly on the real "Deploy Release v1.3.0" button (x ≈ 0.80, y ≈ 0.58)
        let meta = RecordingSessionMetadata(
            rawVideoFilename: "demo_raw.mp4",
            durationSeconds: duration,
            sourceWidth: firstCG.width,
            sourceHeight: firstCG.height,
            cursorSamples: [
                RecordedCursorSample(time: 0.0, normalizedPoint: CGPoint(x: 0.34, y: 0.38)),
                RecordedCursorSample(time: 0.48, normalizedPoint: CGPoint(x: 0.80, y: 0.58)),
                RecordedCursorSample(time: 1.50, normalizedPoint: CGPoint(x: 0.81, y: 0.59)),
                RecordedCursorSample(time: duration, normalizedPoint: CGPoint(x: 0.62, y: 0.46))
            ],
            clicks: [
                RecordedMouseClick(time: 0.50, normalizedPoint: CGPoint(x: 0.80, y: 0.58))
            ]
        )
        let recOptions = RecordingCompositionOptions(
            fps: fps,
            autoZoomEnabled: true,
            zoomScale: 1.75,
            backdropPreset: .glacierFrost,
            padding: 46,
            cornerRadius: 16,
            shadowStrength: 0.65,
            showCursor: true,
            showClickRipples: true,
            outputWidth: 1280,
            outputHeight: 720
        )

        let demoMP4 = outDir.appendingPathComponent("demo_recording.mp4")
        let compositor = ScreenRecordingCompositor()
        try await compositor.exportMP4(frames: realFrames, metadata: meta, options: recOptions, outputURL: demoMP4)

        // Extract zoomed-in poster frame right on the green "Deployed v1.3.0" click moment
        let asset = AVURLAsset(url: demoMP4)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        let zoomPosterCG = try? generator.copyCGImage(at: CMTime(seconds: 0.72, preferredTimescale: 600), actualTime: nil)
        let fileSize = (try? FileManager.default.attributesOfItem(atPath: demoMP4.path)[.size] as? Int64) ?? 0

        // 2. Render all genuine LucidShot SwiftUI feature windows in English
        L10n.setLanguage(.en)
        AppSettings.shared.appLanguage = .en
        SettingsWindowState.shared.selectedTab = .general

        // 2a. Capture Overlay + Annotations + 8x Magnifier + Actual CaptureToolbarDockView
        let overlayView = ShowcaseCaptureOverlayView(backgroundImage: sampleNS)
        renderWindowPNG(view: overlayView, appearance: NSAppearance(named: .aqua), size: NSSize(width: 1120, height: 680), to: outDir.appendingPathComponent("showcase_capture_overlay.png"))

        // 2b. Auto-Zoom Recording Studio (Light & Dark)
        let recResult = RecordedVideoResult(
            videoURL: demoMP4,
            rawVideoURL: nil,
            metadata: meta,
            options: recOptions,
            pixelWidth: 1280,
            pixelHeight: 720,
            durationSeconds: duration,
            fileSizeBytes: fileSize
        )
        let recVM = RecordingPreviewViewModel(result: recResult, skipProbe: true)
        recVM.ttsServerOnline = true
        recVM.ttsStatusNote = L10n.tr("TTS Server Connected (http://127.0.0.1:18785)")
        recVM.subtitleCues = [
            SubtitleCue(id: "s01", index: 1, startMs: 0, endMs: 920, text: L10n.tr("Welcome to this desktop walkthrough.")),
            SubtitleCue(id: "s02", index: 2, startMs: 1240, endMs: 2400, text: L10n.tr("Auto-zoom smoothly focuses on every click so key details stand out."))
        ]
        let posterNS = zoomPosterCG.map { NSImage(cgImage: $0, size: NSSize(width: $0.width, height: $0.height)) }
        let recView = RecordingPreviewStudioView(model: recVM, snapshotPosterImage: posterNS, onSaveGoogleDrive: {})
        renderWindowPNG(view: recView, appearance: NSAppearance(named: .aqua), size: NSSize(width: 1060, height: 800), to: outDir.appendingPathComponent("preview_light.png"))
        renderWindowPNG(view: recView, appearance: NSAppearance(named: .darkAqua), size: NSSize(width: 1060, height: 800), to: outDir.appendingPathComponent("preview_dark.png"))
        recVM.cleanupPlayer()

        // 2c. Beautify Studio across 3 distinct backdrops (for GIF animation + Visual Tour)
        let beautifyBackdrops: [(BeautifyBackgroundPreset, String, String)] = [
            (.cobaltAurora, "beautify_studio.png", "LucidShot · v1.3"),
            (.peachSilk, "showcase_beautify_peach.png", ""),
            (.obsidianSlate, "showcase_beautify_obsidian.png", "@lucidshot")
        ]
        for (preset, filename, mark) in beautifyBackdrops {
            let bvm = BeautifyViewModel(sourceImage: sampleNS)
            bvm.background = preset
            bvm.padding = 54
            bvm.cornerRadius = 16
            bvm.shadowStrength = 0.72
            bvm.showMacWindowBar = false
            bvm.watermarkText = mark
            bvm.renderedImage = BeautifyService.render(image: sampleNS, options: bvm.currentOptions)
            let bView = BeautifyStudioView(model: bvm, onPin: { _ in }, onGoogleDrive: { _ in }, onSaveLocal: { _ in })
            renderWindowPNG(view: bView, appearance: NSAppearance(named: .aqua), size: NSSize(width: 980, height: 660), to: outDir.appendingPathComponent(filename))
        }

        // 2d. Offline OCR Result Window
        let ocrVM = OCRWindowViewModel(image: sampleNS)
        ocrVM.isLoading = false
        ocrVM.barcodes = [DetectedBarcode(payload: "https://github.com/congxiao9399/LucidShot", symbology: "QR")]
        ocrVM.text = """
        Nimbus Cloud · Q4 Release Console
        Monthly Revenue: $148,920 (+24.8%)  |  Active Teams: 18,430 (+12.3%)  |  P99 API Latency: 42 ms (99.98% SLA)

        Q4 Regional Revenue Breakdown (FY 2026)
        North America    Enterprise   $64,200   +28.4%
        Europe (EMEA)    Team Pro     $41,850   +22.1%
        Asia-Pacific     Growth       $29,470   +31.6%
        Middle East      Enterprise   $13,400   +19.5%

        Production Rollout v1.3.0 — 23/23 checks passed on macOS 15 & Windows 11.
        """
        ocrVM.statusLine = L10n.tr(
            "{lines} lines · {chars} chars · Offline {ms} ms{qr}",
            ["lines": "9", "chars": "\(ocrVM.text.count)", "ms": "84", "qr": L10n.tr(" · {count} QR/barcode(s) found", ["count": "1"])]
        )
        let ocrView = OCRResultView(model: ocrVM, onTranslate: {}, onAI: {}, onPin: {}, onGoogleDrive: {})
        renderWindowPNG(view: ocrView, appearance: NSAppearance(named: .aqua), size: NSSize(width: 760, height: 540), to: outDir.appendingPathComponent("showcase_ocr.png"))

        // 2e. Smart Table Extraction Window
        let tableVM = SmartTableViewModel(image: sampleNS)
        tableVM.isLoading = false
        tableVM.useAI = false
        tableVM.result = ExtractedTableResult(
            rows: [
                ["Region", "Tier", "Q4 Revenue", "YoY Growth"],
                ["North America", "Enterprise", "$64,200", "+28.4%"],
                ["Europe (EMEA)", "Team Pro", "$41,850", "+22.1%"],
                ["Asia-Pacific", "Growth", "$29,470", "+31.6%"],
                ["Middle East", "Enterprise", "$13,400", "+19.5%"]
            ],
            engineLabel: L10n.tr("Offline Apple Vision Table Reconstruction")
        )
        let tableView = SmartTableView(model: tableVM)
        renderWindowPNG(view: tableView, appearance: NSAppearance(named: .aqua), size: NSSize(width: 780, height: 520), to: outDir.appendingPathComponent("showcase_table.png"))

        // 2f. Image Translation Window (Bilingual EN → JA)
        let transVM = TranslationWindowViewModel(image: sampleNS)
        transVM.isLoading = false
        transVM.targetLanguage = .ja
        transVM.selectedTab = .bilingual
        transVM.result = ImageTranslationResult(
            originalText: """
            Nimbus Cloud · Q4 Release Console
            Monthly Revenue: $148,920 (+24.8%)
            Active Teams: 18,430 (+12.3%)
            Production Rollout v1.3.0 — 23/23 checks passed on macOS 15 & Windows 11. Ready for global CDN rollout.
            """,
            translatedText: """
            Nimbus Cloud · 第4四半期リリースコンソール
            月間売上高: $148,920（+24.8%）
            アクティブチーム数: 18,430（+12.3%）
            本番ロールアウト v1.3.0 — macOS 15 および Windows 11 で 23/23 件のチェックに合格。グローバル CDN 配信の準備完了。
            """,
            blocks: [],
            overlayImage: nil,
            engineDescription: L10n.tr("Fast In-Place Translation (No Key)")
        )
        let transView = TranslationWindowView(model: transVM, onPinImage: { _ in }, onGoogleDriveImage: { _ in }, onAskAI: {})
        renderWindowPNG(view: transView, appearance: NSAppearance(named: .aqua), size: NSSize(width: 880, height: 580), to: outDir.appendingPathComponent("showcase_translate.png"))

        // 2g. Multimodal AI Vision Chat Window
        let aiVM = AIVisionViewModel(image: sampleNS)
        aiVM.messages = [
            AIChatMessage(role: "user", content: "Summarize Q4 regional performance and highlight the fastest-growing market."),
            AIChatMessage(
                role: "assistant",
                content: """
                **Q4 Performance Summary ($148,920 MRR · +24.8% YoY)**

                1. **Largest Market**: North America leads with **$64,200** (43.1% of total revenue) on Enterprise plans.
                2. **Fastest Growth**: **Asia-Pacific (+31.6% YoY)** is the top growth driver at $29,470 — strong candidate for Enterprise tier expansion.
                3. **Operational Health**: P99 latency holds at **42 ms (99.98% SLA)** with v1.3.0 ready to deploy across macOS & Windows.
                """,
                reasoning: "Parsing 4 regional rows from the captured Q4 table: NA=$64,200 (+28.4%), EMEA=$41,850 (+22.1%), APAC=$29,470 (+31.6%), MENA=$13,400 (+19.5%). Highest YoY growth is APAC at +31.6%."
            )
        ]
        let aiView = AIVisionPanelView(model: aiVM, onPin: {}, onGoogleDrive: {}, forceShowChat: true)
        renderWindowPNG(view: aiView, appearance: NSAppearance(named: .aqua), size: NSSize(width: 780, height: 640), to: outDir.appendingPathComponent("showcase_ai_vision.png"))

        // 2h. Smart PII Auto-Redact Showcase (realistic .env / credentials card auto-mosaiced)
        let secretsCard = VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Circle().fill(Color(hex: 0xFF5F56)).frame(width: 10, height: 10)
                    Circle().fill(Color(hex: 0xFFBD2E)).frame(width: 10, height: 10)
                    Circle().fill(Color(hex: 0x27C93F)).frame(width: 10, height: 10)
                }
                Text("production.env — Deployment Secrets")
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color(hex: 0xE2E8F0))
                Spacer()
                Text("UTF-8")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(Color(hex: 0x64748B))
            }
            .padding(.bottom, 6)

            Group {
                Text("DEEPSEEK_API_KEY = sk-proj-9a8b7c6d5e4f3g2h1i0j9k8l7m")
                Text("ADMIN_EMAIL      = alex.chen@acme-cloud.dev")
                Text("ONCALL_PHONE     = +1 (415) 555-0194")
                Text("CLUSTER_HOST     = 192.168.14.88")
                Text("JWT_TOKEN        = eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.abc123def456")
                Text("APP_VERSION      = v1.3.0  # Safe semantic version (kept visible)")
            }
            .font(.system(size: 14, weight: .medium, design: .monospaced))
            .foregroundStyle(Color(hex: 0x93C5FD))
        }
        .padding(24)
        .frame(width: 680, height: 320, alignment: .topLeading)
        .background(Color(hex: 0x0F172A))

        if let secretsCG = renderViewToCGImage(view: secretsCard, appearance: NSAppearance(named: .darkAqua), size: NSSize(width: 680, height: 320)) {
            let secretsNS = NSImage(cgImage: secretsCG, size: NSSize(width: 680, height: 320))
            let fallbackSpans: [OCRTextSpan] = [
                OCRTextSpan(text: "DEEPSEEK_API_KEY = sk-proj-9a8b7c6d5e4f3g2h1i0j9k8l7m", boundingBox: CGRect(x: 0.035, y: 0.695, width: 0.72, height: 0.08)),
                OCRTextSpan(text: "ADMIN_EMAIL      = alex.chen@acme-cloud.dev", boundingBox: CGRect(x: 0.035, y: 0.585, width: 0.62, height: 0.08)),
                OCRTextSpan(text: "ONCALL_PHONE     = +1 (415) 555-0194", boundingBox: CGRect(x: 0.035, y: 0.475, width: 0.52, height: 0.08)),
                OCRTextSpan(text: "CLUSTER_HOST     = 192.168.14.88", boundingBox: CGRect(x: 0.035, y: 0.365, width: 0.46, height: 0.08)),
                OCRTextSpan(text: "JWT_TOKEN        = eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.abc123def456", boundingBox: CGRect(x: 0.035, y: 0.255, width: 0.90, height: 0.08)),
                OCRTextSpan(text: "APP_VERSION      = v1.3.0", boundingBox: CGRect(x: 0.035, y: 0.145, width: 0.40, height: 0.08))
            ]
            let scanned = try? await PrivacyRedactService.scan(image: secretsNS)
            let findings = (scanned?.allFindings.isEmpty == false)
                ? (scanned?.allFindings ?? [])
                : SensitiveInfoDetector.detect(in: fallbackSpans)
            let spans = (scanned?.spans.isEmpty == false) ? (scanned?.spans ?? fallbackSpans) : fallbackSpans
            let ms = (scanned?.durationMs ?? 0) > 0 ? (scanned?.durationMs ?? 62) : 62
            let redactVM = PrivacyRedactViewModel(sourceImage: secretsNS, preloadedFindings: findings, preloadedSpans: spans, durationMs: ms)
            let redactView = PrivacyRedactView(model: redactVM, onPin: { _ in }, onBeautify: { _ in }, onGoogleDrive: { _ in }, onSaveLocal: { _ in })
            renderWindowPNG(view: redactView, appearance: NSAppearance(named: .aqua), size: NSSize(width: 940, height: 620), to: outDir.appendingPathComponent("showcase_pii_redact.png"))
        }

        // 2i. Settings & 10-Language Live Switcher (EN Light/Dark + ZH + JA + AR RTL!)
        let settingsView = SettingsRootView()
        renderWindowPNG(view: settingsView, appearance: NSAppearance(named: .aqua), size: NSSize(width: 920, height: 660), to: outDir.appendingPathComponent("settings_light.png"))
        renderWindowPNG(view: settingsView, appearance: NSAppearance(named: .darkAqua), size: NSSize(width: 920, height: 660), to: outDir.appendingPathComponent("settings_dark.png"))

        for (lang, fname) in [(AppLanguage.zhHans, "showcase_settings_zh.png"), (.ja, "showcase_settings_ja.png"), (.ar, "showcase_settings_ar.png")] {
            L10n.setLanguage(lang)
            AppSettings.shared.appLanguage = lang
            renderWindowPNG(view: SettingsRootView(), appearance: NSAppearance(named: .aqua), size: NSSize(width: 920, height: 660), to: outDir.appendingPathComponent(fname))
        }

        // Restore English default cleanly
        L10n.setLanguage(.en)
        AppSettings.shared.appLanguage = .en
    }

    private static func renderViewToCGImage<V: View>(view: V, appearance: NSAppearance?, size: NSSize) -> CGImage? {
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.appearance = appearance
        window.contentViewController = NSHostingController(rootView: LocalizedRootContainer { view })
        guard let contentView = window.contentView else { return nil }
        contentView.appearance = appearance
        contentView.frame = NSRect(origin: .zero, size: size)
        contentView.layoutSubtreeIfNeeded()
        guard let rep = contentView.bitmapImageRepForCachingDisplay(in: contentView.bounds) else { return nil }
        contentView.cacheDisplay(in: contentView.bounds, to: rep)
        return rep.cgImage
    }

    private static func renderWindowPNG<V: View>(view: V, appearance: NSAppearance?, size: NSSize, to url: URL) {
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.appearance = appearance
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.contentViewController = NSHostingController(rootView: LocalizedRootContainer { view })
        guard let contentView = window.contentView else { return }
        contentView.appearance = appearance
        contentView.frame = NSRect(origin: .zero, size: size)
        contentView.layoutSubtreeIfNeeded()
        if let rep = contentView.bitmapImageRepForCachingDisplay(in: contentView.bounds) {
            contentView.cacheDisplay(in: contentView.bounds, to: rep)
            if let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: url, options: .atomic)
            }
        }
    }
}
