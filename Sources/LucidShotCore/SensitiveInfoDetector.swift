import Foundation
import CoreGraphics
import CoreImage

public enum SensitiveInfoKind: String, CaseIterable, Codable, Sendable, Identifiable {
    case apiKey
    case jwtToken
    case email
    case phone
    case ipAddress
    case bankCard
    case idNumber
    case custom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .apiKey:    return L10n.tr("API Key / Token")
        case .jwtToken:  return L10n.tr("JWT / Bearer Token")
        case .email:     return L10n.tr("Email Address")
        case .phone:     return L10n.tr("Phone Number")
        case .ipAddress: return L10n.tr("IP Address")
        case .bankCard:  return L10n.tr("Card Number")
        case .idNumber:  return L10n.tr("ID / SSN")
        case .custom:    return L10n.tr("Custom / Manual")
        }
    }
}

public enum RedactionStyle: String, CaseIterable, Codable, Sendable, Identifiable {
    case mosaic
    case blur
    case solidBar

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .mosaic:   return L10n.tr("Pixel Mosaic")
        case .blur:     return L10n.tr("Gaussian Blur")
        case .solidBar: return L10n.tr("Solid Privacy Bar")
        }
    }
}

public struct OCRTextSpan: Sendable, Equatable {
    public let text: String
    /// Normalized [0, 1] bounding box in Vision coordinates (bottom-left origin).
    public let boundingBox: CGRect

    public init(text: String, boundingBox: CGRect) {
        self.text = text
        self.boundingBox = boundingBox
    }
}

public struct SensitiveMatch: Sendable, Equatable {
    public let kind: SensitiveInfoKind
    public let matchedText: String
    public let range: Range<String.Index>

    public init(kind: SensitiveInfoKind, matchedText: String, range: Range<String.Index>) {
        self.kind = kind
        self.matchedText = matchedText
        self.range = range
    }
}

public struct SensitiveFinding: Sendable, Equatable, Identifiable {
    public let id: UUID
    public let kind: SensitiveInfoKind
    public let matchedText: String
    /// Normalized [0, 1] bounding box (bottom-left origin, matching Apple Vision).
    public let boundingBox: CGRect

    public init(id: UUID = UUID(), kind: SensitiveInfoKind, matchedText: String, boundingBox: CGRect) {
        self.id = id
        self.kind = kind
        self.matchedText = matchedText
        self.boundingBox = boundingBox
    }
}

/// 100% offline PII & Secret detector for screenshots (API keys, DB URIs, PEM private keys, JWTs, emails, phones, IPs, Luhn cards, Chinese ID / US SSN, plus custom keywords/regex).
public enum SensitiveInfoDetector {
    private struct Rule {
        let kind: SensitiveInfoKind
        let regex: NSRegularExpression
        let validator: ((String) -> Bool)?
    }

    private static let rules: [Rule] = {
        func make(_ kind: SensitiveInfoKind, _ pattern: String, validator: ((String) -> Bool)? = nil) -> Rule? {
            guard let re = try? NSRegularExpression(pattern: pattern, options: []) else { return nil }
            return Rule(kind: kind, regex: re, validator: validator)
        }
        return [
            // PEM private key markers
            make(.apiKey, #"-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----"#),
            // Database / broker connection strings containing credentials (placed before email/IP rules)
            make(.apiKey, #"\b(?:postgres(?:ql)?|mysql|mariadb|mongodb(?:\+srv)?|redis|rediss|amqp|amqps|mssql|sqlserver)://[^\s:/@]+:[^\s@]+@[^\s"']+"#),
            // JWT tokens (3 base64url segments starting with eyJ)
            make(.jwtToken, #"\beyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\b"#),
            // Common API keys & cloud secrets (OpenAI, DeepSeek, Anthropic, Google, GitHub, Slack, AWS, Stripe)
            make(.apiKey, #"\b(?:sk-(?:proj-|ant-|live-|test-)?[A-Za-z0-9_-]{16,}|AIza[0-9A-Za-z_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{24,}|xox[baprs]-[0-9A-Za-z-]{16,}|AKIA[0-9A-Z]{16}|pk_live_[0-9A-Za-z]{16,})\b"#),
            // Email addresses
            make(.email, #"\b[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}\b"#),
            // Chinese 18-digit Resident ID Card (ISO 7064:1983 MOD 11-2 validated; placed before BankCard)
            make(.idNumber, #"(?<!\d)[1-9]\d{5}(?:19|20)\d{2}(?:0[1-9]|1[0-2])(?:0[1-9]|[12]\d|3[01])\d{3}[\dXx](?!\d)"#, validator: { isValidChineseID($0) }),
            // US Social Security Number (excludes invalid area/group/serial numbers)
            make(.idNumber, #"(?<!\d)(?!000|666|9\d\d)\d{3}-(?!00)\d{2}-(?!0000)\d{4}(?!\d)"#),
            // Credit / debit cards (13-19 digits with optional spaces or dashes, validated via Luhn)
            make(.bankCard, #"(?<!\d)(?:\d[ \-]?){13,19}(?!\d)"#, validator: { isValidLuhnCard($0) }),
            // IPv4 addresses (valid 0-255 octets, skips semantic versions like v1.2.0)
            make(.ipAddress, #"(?<![A-Za-z0-9.])(?:25[0-5]|2[0-4]\d|1?\d?\d)(?:\.(?:25[0-5]|2[0-4]\d|1?\d?\d)){3}(?![A-Za-z0-9.])"#),
            // Phone numbers (China mobile 1[3-9]xxxxxxxxx, US/Intl +xx xxx-xxx-xxxx)
            make(.phone, #"(?<!\d)(?:\+?\d{1,3}[\s\-.]?)?(?:\(\d{3}\)|\d{3})[\s\-.]\d{3}[\s\-.]\d{4}(?!\d)|(?<!\d)(?:\+?86[\s\-]?)?1[3-9]\d[\s\-]?\d{4}[\s\-]?\d{4}(?!\d)"#)
        ].compactMap { $0 }
    }()

    /// Splits a comma/semicolon/newline-separated pattern list without breaking `/regex/` quantifiers like `/EMP-\d{2,6}/`.
    public static func parseCustomPatternList(_ raw: String) -> [String] {
        var result: [String] = []
        var current = ""
        var inRegex = false
        var escaped = false
        var braceDepth = 0

        func flush() {
            let trimmed = current.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { result.append(trimmed) }
            current = ""
            inRegex = false
            escaped = false
            braceDepth = 0
        }

        for ch in raw {
            if ch == "\n" || ch == "\r" {
                flush()
                continue
            }
            if !inRegex && current.trimmingCharacters(in: .whitespaces).isEmpty && ch == "/" {
                inRegex = true
                current.append(ch)
                continue
            }
            if inRegex {
                current.append(ch)
                if escaped {
                    escaped = false
                } else if ch == "\\" {
                    escaped = true
                } else if ch == "/" {
                    inRegex = false
                }
                continue
            }
            if ch == "{" {
                braceDepth += 1
                current.append(ch)
            } else if ch == "}" {
                braceDepth = max(0, braceDepth - 1)
                current.append(ch)
            } else if (ch == "," || ch == ";") && braceDepth == 0 {
                flush()
            } else {
                current.append(ch)
            }
        }
        flush()
        return result
    }

    /// Rejects overly long or catastrophic nested-quantifier regex patterns (ReDoS guard).
    public static func isSafeCustomRegex(_ pattern: String) -> Bool {
        guard !pattern.isEmpty && pattern.count <= 256 else { return false }
        // Detect nested quantifiers like (a+)+, (a*)*, (\w+){2,}, (.+)+
        let dangerous = #"\([^()]*[+*]\)[+*?]|\([^()]*[+*]\)\{\d|\([^()]*\{\d+,\d*\}\)[+*?]"#
        if let check = try? NSRegularExpression(pattern: dangerous, options: []),
           check.firstMatch(in: pattern, options: [], range: NSRange(location: 0, length: (pattern as NSString).length)) != nil {
            return false
        }
        return true
    }

    private static func compileCustomRegexes(_ patterns: [String]) -> [NSRegularExpression] {
        patterns.compactMap { raw in
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            if trimmed.count >= 3 && trimmed.hasPrefix("/") && trimmed.hasSuffix("/") {
                let inner = String(trimmed.dropFirst().dropLast())
                if isSafeCustomRegex(inner),
                   let re = try? NSRegularExpression(pattern: inner, options: [.caseInsensitive]) {
                    return re
                }
            }
            let escaped = NSRegularExpression.escapedPattern(for: trimmed)
            return try? NSRegularExpression(pattern: escaped, options: [.caseInsensitive])
        }
    }

    public static func detectMatches(
        in text: String,
        enabledKinds: Set<SensitiveInfoKind> = Set(SensitiveInfoKind.allCases),
        customPatterns: [String] = []
    ) -> [SensitiveMatch] {
        guard !text.isEmpty else { return [] }
        let nsText = text as NSString
        let fullRange = NSRange(location: 0, length: nsText.length)
        var rawMatches: [(NSRange, SensitiveInfoKind, String)] = []

        for rule in rules where enabledKinds.contains(rule.kind) {
            for hit in rule.regex.matches(in: text, options: [], range: fullRange) {
                let substr = nsText.substring(with: hit.range).trimmingCharacters(in: .whitespaces)
                if let validator = rule.validator, !validator(substr) { continue }
                rawMatches.append((hit.range, rule.kind, substr))
            }
        }

        if enabledKinds.contains(.custom) && !customPatterns.isEmpty {
            let safeLen = min(nsText.length, 4096)
            let customRange = NSRange(location: 0, length: safeLen)
            for re in compileCustomRegexes(customPatterns) {
                for hit in re.matches(in: text, options: [], range: customRange) where hit.range.length > 0 {
                    let substr = nsText.substring(with: hit.range).trimmingCharacters(in: .whitespaces)
                    if !substr.isEmpty {
                        rawMatches.append((hit.range, .custom, substr))
                    }
                }
            }
        }

        // Deduplicate overlapping ranges preferring higher-specificity earlier rules / longer matches
        rawMatches.sort { a, b in
            if a.0.location != b.0.location { return a.0.location < b.0.location }
            return a.0.length > b.0.length
        }

        var accepted: [SensitiveMatch] = []
        var occupiedEnd = -1
        for (nsRange, kind, matched) in rawMatches {
            if nsRange.location < occupiedEnd { continue }
            guard let swiftRange = Range(nsRange, in: text) else { continue }
            accepted.append(SensitiveMatch(kind: kind, matchedText: matched, range: swiftRange))
            occupiedEnd = nsRange.location + nsRange.length
        }
        return accepted
    }

    /// Detect sensitive tokens across OCR spans and estimate precise sub-box coordinates for each match.
    public static func detect(
        in spans: [OCRTextSpan],
        enabledKinds: Set<SensitiveInfoKind> = Set(SensitiveInfoKind.allCases),
        customPatterns: [String] = []
    ) -> [SensitiveFinding] {
        var findings: [SensitiveFinding] = []
        for span in spans {
            let matches = detectMatches(in: span.text, enabledKinds: enabledKinds, customPatterns: customPatterns)
            guard !matches.isEmpty else { continue }
            let totalChars = max(1, span.text.count)
            for m in matches {
                let startOffset = span.text.distance(from: span.text.startIndex, to: m.range.lowerBound)
                let matchChars = max(1, span.text.distance(from: m.range.lowerBound, to: m.range.upperBound))
                let fracStart = CGFloat(startOffset) / CGFloat(totalChars)
                let fracWidth = CGFloat(matchChars) / CGFloat(totalChars)

                // Slight horizontal & vertical padding so edge glyphs never peek through
                let padX: CGFloat = min(0.008, span.boundingBox.width * 0.04)
                let padY: CGFloat = min(0.006, span.boundingBox.height * 0.16)
                let subX = max(0, span.boundingBox.minX + span.boundingBox.width * fracStart - padX)
                let subW = min(1.0 - subX, span.boundingBox.width * fracWidth + padX * 2)
                let subY = max(0, span.boundingBox.minY - padY)
                let subH = min(1.0 - subY, span.boundingBox.height + padY * 2)

                findings.append(SensitiveFinding(
                    kind: m.kind,
                    matchedText: m.matchedText,
                    boundingBox: CGRect(x: subX, y: subY, width: subW, height: subH)
                ))
            }
        }
        return findings
    }

    /// Validates an 18-digit Chinese Resident Identity Card using ISO 7064:1983 MOD 11-2 checksum.
    public static func isValidChineseID(_ raw: String) -> Bool {
        let chars = Array(raw.uppercased())
        guard chars.count == 18 else { return false }
        let weights = [7, 9, 10, 5, 8, 4, 2, 1, 6, 3, 7, 9, 10, 5, 8, 4, 2]
        let checkMap: [Character] = ["1", "0", "X", "9", "8", "7", "6", "5", "4", "3", "2"]
        var sum = 0
        for i in 0..<17 {
            guard let digit = chars[i].wholeNumberValue else { return false }
            sum += digit * weights[i]
        }
        return chars[17] == checkMap[sum % 11]
    }

    public static func isValidLuhnCard(_ raw: String) -> Bool {
        let digits = raw.compactMap { $0.wholeNumberValue }
        guard digits.count >= 13 && digits.count <= 19 else { return false }
        // Avoid false positives on trivial all-same digit strings
        if Set(digits).count <= 1 { return false }
        var sum = 0
        for (idx, d) in digits.reversed().enumerated() {
            if idx % 2 == 1 {
                let doubled = d * 2
                sum += doubled > 9 ? doubled - 9 : doubled
            } else {
                sum += d
            }
        }
        return sum % 10 == 0
    }
}

/// Pure CoreGraphics / CoreImage offline redaction renderer for detected sensitive regions.
public enum PrivacyRedactorCore {
    public static func redact(
        cgImage: CGImage,
        findings: [SensitiveFinding],
        style: RedactionStyle = .mosaic
    ) -> CGImage? {
        guard !findings.isEmpty else { return cgImage }
        let w = cgImage.width
        let h = cgImage.height
        let cs = cgImage.colorSpace ?? CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        let fullRect = CGRect(x: 0, y: 0, width: w, height: h)
        ctx.draw(cgImage, in: fullRect)

        let ciContext = CIContext(options: [.useSoftwareRenderer: false])
        let baseCI = CIImage(cgImage: cgImage)

        for finding in findings {
            // Vision normalized coordinates already have bottom-left origin matching CGContext!
            let rx = max(0, floor(finding.boundingBox.minX * CGFloat(w)))
            let ry = max(0, floor(finding.boundingBox.minY * CGFloat(h)))
            let rw = min(CGFloat(w) - rx, ceil(finding.boundingBox.width * CGFloat(w)))
            let rh = min(CGFloat(h) - ry, ceil(finding.boundingBox.height * CGFloat(h)))
            guard rw >= 4, rh >= 4 else { continue }
            let targetRect = CGRect(x: rx, y: ry, width: rw, height: rh)

            switch style {
            case .solidBar:
                let path = CGPath(roundedRect: targetRect, cornerWidth: min(6, rh * 0.25), cornerHeight: min(6, rh * 0.25), transform: nil)
                ctx.saveGState()
                ctx.setFillColor(CGColor(srgbRed: 0.06, green: 0.09, blue: 0.16, alpha: 0.96))
                ctx.addPath(path)
                ctx.fillPath()
                ctx.restoreGState()

            case .mosaic:
                let scale = max(8.0, min(20.0, rh * 0.42))
                if let filter = CIFilter(name: "CIPixellate") {
                    filter.setValue(baseCI.clampedToExtent(), forKey: kCIInputImageKey)
                    filter.setValue(scale, forKey: kCIInputScaleKey)
                    if let out = filter.outputImage?.cropped(to: targetRect),
                       let patch = ciContext.createCGImage(out, from: targetRect) {
                        ctx.saveGState()
                        let clip = CGPath(roundedRect: targetRect, cornerWidth: 4, cornerHeight: 4, transform: nil)
                        ctx.addPath(clip)
                        ctx.clip()
                        ctx.draw(patch, in: targetRect)
                        ctx.restoreGState()
                    }
                }

            case .blur:
                let radius = max(8.0, min(22.0, rh * 0.45))
                if let filter = CIFilter(name: "CIGaussianBlur") {
                    filter.setValue(baseCI.clampedToExtent(), forKey: kCIInputImageKey)
                    filter.setValue(radius, forKey: kCIInputRadiusKey)
                    if let out = filter.outputImage?.cropped(to: targetRect),
                       let patch = ciContext.createCGImage(out, from: targetRect) {
                        ctx.saveGState()
                        let clip = CGPath(roundedRect: targetRect, cornerWidth: 4, cornerHeight: 4, transform: nil)
                        ctx.addPath(clip)
                        ctx.clip()
                        ctx.draw(patch, in: targetRect)
                        ctx.restoreGState()
                    }
                }
            }
        }

        return ctx.makeImage()
    }
}
