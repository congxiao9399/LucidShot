import Foundation
import AppKit
import LucidShotCore

struct DetectedBarcode: Identifiable, Codable, Sendable {
    let id: UUID
    let payload: String
    let symbology: String

    init(id: UUID = UUID(), payload: String, symbology: String) {
        self.id = id
        self.payload = payload
        self.symbology = symbology
    }

    var url: URL? {
        let trimmed = payload.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let u = URL(string: trimmed),
              let scheme = u.scheme?.lowercased(),
              ["http", "https", "mailto", "tel"].contains(scheme) else {
            return nil
        }
        return u
    }
}

struct ExtractedTableResult: Sendable {
    let rows: [[String]]
    let engineLabel: String

    var columnCount: Int {
        rows.map(\.count).max() ?? 0
    }

    /// 制表符分隔格式：直接粘贴进 Excel / Numbers / 飞书表格 / Google Sheets 自动分列
    var tsv: String {
        rows.map { row in
            row.map { $0.replacingOccurrences(of: "\t", with: " ").replacingOccurrences(of: "\n", with: " ") }
                .joined(separator: "\t")
        }.joined(separator: "\n")
    }

    /// 标准 CSV（带转义，导出时配 UTF-8 BOM 保证 Excel 打开中文不乱码）
    var csv: String {
        rows.map { row in
            row.map { cell in
                let escaped = cell.replacingOccurrences(of: "\"", with: "\"\"")
                if escaped.contains(",") || escaped.contains("\"") || escaped.contains("\n") {
                    return "\"\(escaped)\""
                }
                return escaped
            }.joined(separator: ",")
        }.joined(separator: "\r\n")
    }

    var markdown: String {
        let cols = max(1, columnCount)
        guard !rows.isEmpty else { return "" }
        func pad(_ r: [String]) -> [String] {
            let clean = r.map { $0.replacingOccurrences(of: "|", with: "\\|").replacingOccurrences(of: "\n", with: " ") }
            if clean.count >= cols { return Array(clean.prefix(cols)) }
            return clean + Array(repeating: "", count: cols - clean.count)
        }
        let header = "| " + pad(rows[0]).joined(separator: " | ") + " |"
        let sep = "| " + Array(repeating: "---", count: cols).joined(separator: " | ") + " |"
        let body = rows.dropFirst().map { "| " + pad($0).joined(separator: " | ") + " |" }
        return ([header, sep] + body).joined(separator: "\n")
    }
}

enum TableExtractionError: LocalizedError {
    case emptyResult

    var errorDescription: String? {
        switch self {
        case .emptyResult:
            return L10n.tr("No structured table detected in the screenshot.")
        }
    }
}

final class SmartDetectorService {
    // MARK: - 1. 离线二维码 / 条形码极速检测

    static func detectBarcodes(in image: NSImage) async -> [DetectedBarcode] {
        guard let cg = ScreenCaptureService.cgImage(from: image) else { return [] }
        return await VisionWorker.detectBarcodes(cgImage: cg)
    }

    // MARK: - 2. 表格结构化提取（DeepSeek 多模态优先 + 离线坐标重建兜底）

    @MainActor
    static func extractTable(from image: NSImage, useAI: Bool) async throws -> ExtractedTableResult {
        if useAI && AppSettings.shared.isAIConfigured {
            let prompt = """
            Extract the data table in this screenshot accurately as plain TSV (Tab-separated columns, newline-separated rows).
            Strict requirements:
            1. Each line represents one table row; separate columns with a single Tab (\\t);
            2. Keep empty cells as empty slots (consecutive Tabs) so every row aligns;
            3. Do not output Markdown code fences (no ```) or any explanations — output only raw TSV data.
            """
            let raw = try await AIVisionService.completeOnce(image: image, prompt: prompt)
            let rows = parseDelimitedTable(raw)
            guard !rows.isEmpty else { throw TableExtractionError.emptyResult }
            return ExtractedTableResult(rows: rows, engineLabel: L10n.tr("AI Vision Table Extraction ({model})", ["model": AppSettings.shared.aiModel]))
        }

        // 离线 Apple Vision 几何行列重建
        let ocr = try await OCRService.recognize(image: image)
        guard !ocr.blocks.isEmpty else { throw TableExtractionError.emptyResult }
        let rows = reconstructRowsFromOCR(ocr.blocks)
        guard !rows.isEmpty else { throw TableExtractionError.emptyResult }
        return ExtractedTableResult(rows: rows, engineLabel: L10n.tr("Offline Apple Vision Table Reconstruction"))
    }

    private static func parseDelimitedTable(_ raw: String) -> [[String]] {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```") {
            let lines = cleaned.components(separatedBy: .newlines)
            cleaned = lines.dropFirst().drop(while: { $0.trimmingCharacters(in: .whitespaces).isEmpty })
                .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("```") }
                .joined(separator: "\n")
        }

        let lines = cleaned.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "\r")) }
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }

        // 兼容模型偶尔返回 Markdown 管道表格或 Tab 表格
        if lines.allSatisfy({ $0.contains("|") }) && lines.count >= 2 {
            var rows: [[String]] = []
            for line in lines {
                let stripped = line.trimmingCharacters(in: .whitespaces)
                    .trimmingCharacters(in: CharacterSet(charactersIn: "|"))
                let cells = stripped.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
                // 跳过 Markdown 分割行 ---
                if cells.allSatisfy({ $0.allSatisfy({ ch in ch == "-" || ch == ":" || ch == " " }) }) {
                    continue
                }
                rows.append(cells)
            }
            return rows
        }

        return lines.map { line in
            if line.contains("\t") {
                return line.components(separatedBy: "\t").map { $0.trimmingCharacters(in: .whitespaces) }
            }
            return line.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        }
    }

    private static func reconstructRowsFromOCR(_ blocks: [OCRBlock]) -> [[String]] {
        // 1. 按 Y 中心聚类成行
        let sortedByY = blocks.sorted { $0.boundingBox.midY > $1.boundingBox.midY }
        var rowGroups: [[OCRBlock]] = []

        for blk in sortedByY {
            if let lastIdx = rowGroups.indices.last {
                let avgY = rowGroups[lastIdx].map(\.boundingBox.midY).reduce(0, +) / CGFloat(rowGroups[lastIdx].count)
                let avgH = rowGroups[lastIdx].map(\.boundingBox.height).reduce(0, +) / CGFloat(rowGroups[lastIdx].count)
                if abs(blk.boundingBox.midY - avgY) <= max(0.014, avgH * 0.6) {
                    rowGroups[lastIdx].append(blk)
                    continue
                }
            }
            rowGroups.append([blk])
        }

        // 每行按 X 排序
        rowGroups = rowGroups.map { $0.sorted { $0.boundingBox.minX < $1.boundingBox.minX } }

        // 2. 收集列锚点（X 起始坐标聚类）
        let allX = blocks.map(\.boundingBox.minX).sorted()
        var colAnchors: [CGFloat] = []
        for x in allX {
            if let last = colAnchors.last, abs(x - last) < 0.055 {
                continue
            }
            colAnchors.append(x)
        }
        guard !colAnchors.isEmpty else { return [] }

        // 3. 将每行文本落入最近列槽
        return rowGroups.map { group in
            var cells = Array(repeating: "", count: colAnchors.count)
            for blk in group {
                let bestCol = colAnchors.enumerated().min(by: { abs($0.element - blk.boundingBox.minX) < abs($1.element - blk.boundingBox.minX) })?.offset ?? 0
                if cells[bestCol].isEmpty {
                    cells[bestCol] = blk.text
                } else {
                    cells[bestCol] += " " + blk.text
                }
            }
            return cells
        }
    }
}
