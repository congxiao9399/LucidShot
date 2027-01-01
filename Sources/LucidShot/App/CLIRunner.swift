import Foundation
import AppKit
import LucidShotCore

/// Command-line interface for Raycast, Alfred, Apple Shortcuts, and shell automation.
/// Usage:
///   LucidShot --version
///   LucidShot --help
///   LucidShot redact <input.png> <output.png> [--style mosaic|blur|solid]
///   LucidShot capture [--output <path.png>] [--redact] [--ocr] [--style mosaic|blur|solid]
@MainActor
enum CLIRunner {
    static let currentAppVersion: String = {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.3.1"
    }()

    static func runAndExitIfCLIRequest() {
        let args = Array(CommandLine.arguments.dropFirst())
        guard let first = args.first else { return }

        // Ignore macOS LaunchServices / Xcode system flags
        if first.hasPrefix("-psn_") || first == "-NSDocumentRevisionsDebugMode" {
            return
        }

        switch first {
        case "-h", "--help", "help":
            printHelp()
            Darwin.exit(0)

        case "-v", "--version", "version":
            print("LucidShot \(currentAppVersion)")
            Darwin.exit(0)

        case "ocr":
            runOCRCLI(args: Array(args.dropFirst()))

        case "redact":
            runRedactCLI(args: Array(args.dropFirst()))

        case "capture":
            runCaptureCLI(args: Array(args.dropFirst()))

        default:
            return
        }
    }

    private static func printHelp() {
        print("""
        LucidShot \(currentAppVersion) — Native macOS Visual Capture, OCR, Auto-Zoom & PII Privacy Studio

        USAGE:
          lucidshot                                       Launch menu bar app
          lucidshot --version                             Print version
          lucidshot --help                                Show this help message
          lucidshot ocr <in.png> [--json]                 Offline Apple Vision OCR text extraction
          lucidshot redact <in.png> <out.png> [options]   Offline auto-redact API keys, DB URIs, IDs, emails, phones & cards
          lucidshot capture [options]                     Interactive capture for Raycast / Alfred / scripts

        OPTIONS (ocr):
          --json                        Print structured JSON with text, blocks & durationMs

        OPTIONS (redact):
          --style <mosaic|blur|solid>   Redaction style (default: mosaic)
          --custom <kw1,/regex/>        Comma-separated custom keywords or /regex/ patterns

        OPTIONS (capture):
          --output <path.png>           Save captured image directly to PNG and print path
          --redact                      Auto-redact sensitive info before saving/copying
          --custom <kw1,/regex/>        Custom keywords or /regex/ patterns when combined with --redact
          --ocr                         Run offline Vision OCR and print extracted text to stdout
          --style <mosaic|blur|solid>   Redaction style when combined with --redact
        """)
    }

    private static func parseStyle(from args: [String]) -> RedactionStyle {
        if let idx = args.firstIndex(of: "--style"), idx + 1 < args.count {
            switch args[idx + 1].lowercased() {
            case "blur":  return .blur
            case "solid", "bar": return .solidBar
            default:      return .mosaic
            }
        }
        return .mosaic
    }

    private static func parseCustomPatterns(from args: [String]) -> [String] {
        if let idx = args.firstIndex(of: "--custom"), idx + 1 < args.count {
            return SensitiveInfoDetector.parseCustomPatternList(args[idx + 1])
        }
        return []
    }

    private static func runOCRCLI(args: [String]) {
        let wantJSON = args.contains("--json")
        let positional = args.filter { !$0.hasPrefix("--") }
        guard let inputPath = positional.first else {
            fputs("Error: ocr requires <input.png>\n", stderr)
            Darwin.exit(2)
        }
        let inURL = URL(fileURLWithPath: inputPath)
        guard FileManager.default.fileExists(atPath: inURL.path) else {
            fputs("Error: file not found: \(inURL.path)\n", stderr)
            Darwin.exit(1)
        }

        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)

        Task { @MainActor in
            do {
                let res = try await OCRService.recognize(fileURL: inURL, serialForBackground: false)
                if wantJSON {
                    let encoder = JSONEncoder()
                    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                    let data = try encoder.encode(res)
                    if let str = String(data: data, encoding: .utf8) {
                        print(str)
                    }
                } else {
                    print(res.fullText)
                }
                Darwin.exit(0)
            } catch {
                fputs("OCR failed: \(error.localizedDescription)\n", stderr)
                Darwin.exit(1)
            }
        }
        app.run()
    }

    private static func runRedactCLI(args: [String]) {
        let positional = args.enumerated().compactMap { idx, val -> String? in
            if val.hasPrefix("--") { return nil }
            if idx > 0 && (args[idx - 1] == "--style" || args[idx - 1] == "--custom") { return nil }
            return val
        }
        guard positional.count >= 2 else {
            fputs("Error: redact requires <input.png> <output.png>\n", stderr)
            Darwin.exit(2)
        }
        let inURL = URL(fileURLWithPath: positional[0])
        let outURL = URL(fileURLWithPath: positional[1])
        let style = parseStyle(from: args)
        let customPatterns = parseCustomPatterns(from: args)

        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)

        Task { @MainActor in
            do {
                let count = try await PrivacyRedactService.redactFile(
                    inputURL: inURL,
                    outputURL: outURL,
                    style: style,
                    customPatterns: customPatterns
                )
                print("Redacted \(count) sensitive item(s) -> \(outURL.path)")
                Darwin.exit(0)
            } catch {
                fputs("Redact failed: \(error.localizedDescription)\n", stderr)
                Darwin.exit(1)
            }
        }
        app.run()
    }

    private static var activeCLIController: CaptureOverlayController?

    private static func runCaptureCLI(args: [String]) {
        var outputPath: String? = nil
        if let idx = args.firstIndex(of: "--output"), idx + 1 < args.count {
            outputPath = args[idx + 1]
        }
        let wantRedact = args.contains("--redact")
        let wantOCR = args.contains("--ocr")
        let style = parseStyle(from: args)
        let customPatterns = parseCustomPatterns(from: args)

        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        StudioTheme.applyAppAppearance(AppSettings.shared.appearanceMode)

        let controller = CaptureOverlayController()
        activeCLIController = controller

        DispatchQueue.main.async {
            controller.beginCapture(intent: .standard) { action in
                Task { @MainActor in
                    defer { activeCLIController = nil }
                    var capturedImage: NSImage? = nil
                    switch action {
                    case .copy(let img), .pin(let img, _), .beautify(let img), .ocr(let img),
                         .table(let img), .redact(let img), .translate(let img), .aiVision(let img),
                         .googleDrive(let img), .saveLocal(let img):
                        capturedImage = img
                    default:
                        Darwin.exit(1)
                    }

                    guard var finalImg = capturedImage else { Darwin.exit(1) }

                    if wantRedact {
                        if let scan = try? await PrivacyRedactService.scan(image: finalImg, customPatterns: customPatterns) {
                            finalImg = PrivacyRedactService.renderRedacted(
                                image: finalImg,
                                findings: scan.allFindings,
                                style: style
                            )
                        }
                    }

                    if wantOCR {
                        do {
                            let res = try await OCRService.recognize(image: finalImg)
                            print(res.fullText)
                        } catch {
                            fputs("OCR failed: \(error.localizedDescription)\n", stderr)
                            Darwin.exit(1)
                        }
                    }

                    if let outPath = outputPath {
                        guard let cg = ScreenCaptureService.cgImage(from: finalImg),
                              let png = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) else {
                            fputs("Failed to encode PNG output\n", stderr)
                            Darwin.exit(1)
                        }
                        let url = URL(fileURLWithPath: outPath)
                        do {
                            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                            try png.write(to: url, options: .atomic)
                            print(url.path)
                        } catch {
                            fputs("Write failed: \(error.localizedDescription)\n", stderr)
                            Darwin.exit(1)
                        }
                    } else if !wantOCR {
                        ScreenCaptureService.copyToPasteboard(finalImg)
                        print("Copied to clipboard")
                    }

                    Darwin.exit(0)
                }
            }
        }
        app.run()
    }
}
