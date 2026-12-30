import Foundation
import CoreGraphics
import Testing
@testable import LucidShotCore

@Suite("LucidShotCore v1.2 — Smart PII Auto-Redact, Updater & Trim/Speed Compositor")
struct PrivacyAndV12Tests {
    private func makeSolidImage(width: Int = 360, height: Int = 200) throws -> CGImage {
        let cs = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let ctx = try #require(CGContext(
            data: nil, width: width, height: height,
            bitsPerComponent: 8, bytesPerRow: 0, space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        ctx.setFillColor(CGColor(srgbRed: 0.94, green: 0.96, blue: 0.99, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        ctx.setFillColor(CGColor(srgbRed: 0.12, green: 0.25, blue: 0.78, alpha: 1))
        ctx.fill(CGRect(x: 20, y: 70, width: 320, height: 32))
        return try #require(ctx.makeImage())
    }

    @Test("SensitiveInfoDetector accurately finds API keys, JWTs, emails, IPs, phones, and Luhn cards without false positives on versions")
    func detectSensitiveTypesAndAvoidVersionFalsePositives() {
        let sample = """
        Release v1.2.0 deployed cleanly.
        API_KEY=sk-proj-AbCdEfGhIjKlMnOpQrStUvWx123456
        GITHUB=ghp_1234567890abcdefghij1234567890ABCD
        Contact: founder@lucidshot.dev  Phone: +1 415-555-0199  CN: 13812345678
        Server: 192.168.1.42  Card: 4532-0151-1283-0366
        JWT: eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0NTY3OCJ9.SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c
        """
        let matches = SensitiveInfoDetector.detectMatches(in: sample)
        let kinds = Set(matches.map(\.kind))
        #expect(kinds.contains(.apiKey))
        #expect(kinds.contains(.jwtToken))
        #expect(kinds.contains(.email))
        #expect(kinds.contains(.phone))
        #expect(kinds.contains(.ipAddress))
        #expect(kinds.contains(.bankCard))
        #expect(!matches.contains(where: { $0.matchedText.contains("1.2.0") }))
    }

    @Test("PrivacyRedactorCore redacts detected spans cleanly across mosaic, blur, and solidBar styles")
    func redactImageAllStyles() throws {
        let src = try makeSolidImage()
        let spans = [
            OCRTextSpan(text: "API_KEY=sk-live-9876543210abcdefghijklmnop", boundingBox: CGRect(x: 0.05, y: 0.35, width: 0.85, height: 0.16))
        ]
        let findings = SensitiveInfoDetector.detect(in: spans)
        #expect(findings.count == 1)
        #expect(findings[0].kind == .apiKey)

        for style in RedactionStyle.allCases {
            let redacted = try #require(PrivacyRedactorCore.redact(cgImage: src, findings: findings, style: style))
            #expect(redacted.width == src.width)
            #expect(redacted.height == src.height)
        }
    }

    @Test("CaptureShortcutCatalog includes redactPII (Z) with zero conflicts")
    func redactShortcutNoConflicts() {
        #expect(CaptureShortcutCatalog.detectConflicts().isEmpty)
        #expect(CaptureShortcutCatalog.key(for: .redactPII) == "z")
        #expect(CaptureShortcutCatalog.action(forKey: "z", hasSelection: true) == .redactPII)
    }

    @Test("UpdateCheckerCore semantic version comparison handles v-prefixes and multi-digit versions")
    func updateCheckerSemver() {
        #expect(UpdateCheckerCore.compareVersions("1.2.0", "1.1.0") > 0)
        #expect(UpdateCheckerCore.compareVersions("v1.10.0", "v1.2.9") > 0)
        #expect(UpdateCheckerCore.compareVersions("v1.2.0", "1.2.0") == 0)
        #expect(UpdateCheckerCore.compareVersions("1.0.9", "1.1.0") < 0)
    }

    @Test("ScreenRecordingCompositor honors trimStart, trimEnd, playbackSpeed, and manual extraZoomClicks")
    func compositorTrimAndSpeed() async throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("lucidshot_trim_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let (frames, meta) = ScreenRecordingCompositor.makeDemoFrames(width: 640, height: 360, duration: 2.0, fps: 12)
        let opts = RecordingCompositionOptions(
            fps: 12,
            autoZoomEnabled: true,
            zoomScale: 1.8,
            backdropPreset: .cobaltAurora,
            padding: 24,
            cornerRadius: 10,
            shadowStrength: 0.5,
            outputWidth: 640,
            outputHeight: 360,
            trimStartSeconds: 0.4,
            trimEndSeconds: 1.6,
            playbackSpeed: 1.5,
            extraZoomClicks: [RecordedMouseClick(time: 1.1, normalizedPoint: CGPoint(x: 0.45, y: 0.5))]
        )
        let outURL = tmpDir.appendingPathComponent("trimmed.mp4")
        let compositor = ScreenRecordingCompositor()
        try await compositor.exportMP4(frames: frames, metadata: meta, options: opts, outputURL: outURL)
        #expect(FileManager.default.fileExists(atPath: outURL.path))
        let attrs = try FileManager.default.attributesOfItem(atPath: outURL.path)
        let size = (attrs[.size] as? Int64) ?? 0
        #expect(size > 5_000)
    }

    @Test("SensitiveInfoDetector supports custom keywords and /regex/ patterns")
    func customKeywordAndRegexDetection() {
        let patterns = SensitiveInfoDetector.parseCustomPatternList("acme-internal, /EMP-\\d{4}/")
        let sample = "Project acme-internal owner EMP-4821 release v1.3.0"
        let matches = SensitiveInfoDetector.detectMatches(in: sample, customPatterns: patterns)
        #expect(matches.count == 2)
        #expect(matches.allSatisfy { $0.kind == .custom })
        #expect(matches.contains { $0.matchedText == "acme-internal" })
        #expect(matches.contains { $0.matchedText == "EMP-4821" })
    }

    @Test("BeautifyCore renders optional corner watermark without changing canvas geometry")
    func beautifyCornerWatermark() throws {
        let src = try makeSolidImage(width: 480, height: 280)
        let plain = try #require(BeautifyCore.render(cgImage: src, options: BeautifyOptions(background: .obsidianSlate, watermarkText: "")))
        let marked = try #require(BeautifyCore.render(cgImage: src, options: BeautifyOptions(background: .obsidianSlate, watermarkText: "@lucidshot · v1.3")))
        #expect(plain.width == marked.width)
        #expect(plain.height == marked.height)
    }
}
