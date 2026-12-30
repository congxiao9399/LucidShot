import Foundation

public struct PersistedHistoryEntry: Identifiable, Codable, Sendable, Equatable {
    public let id: UUID
    public let timestamp: Date
    public let sourceLabel: String
    public let imageFilename: String
    public let thumbFilename: String
    public let pixelWidth: Int
    public let pixelHeight: Int
    public var ocrText: String
    public var ocrIndexed: Bool
    public var savedURLPath: String?

    public init(
        id: UUID,
        timestamp: Date,
        sourceLabel: String,
        imageFilename: String,
        thumbFilename: String,
        pixelWidth: Int,
        pixelHeight: Int,
        ocrText: String,
        ocrIndexed: Bool,
        savedURLPath: String? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.sourceLabel = sourceLabel
        self.imageFilename = imageFilename
        self.thumbFilename = thumbFilename
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.ocrText = ocrText
        self.ocrIndexed = ocrIndexed
        self.savedURLPath = savedURLPath
    }

    public var formattedDateTime: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "MM-dd HH:mm"
        return fmt.string(from: timestamp)
    }

    public var formattedTimeOnly: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "HH:mm:ss"
        return fmt.string(from: timestamp)
    }
}

public enum HistoryQueryCore {
    public static func filter(_ entries: [PersistedHistoryEntry], query: String) -> [PersistedHistoryEntry] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return entries }
        let tokens = q.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        return entries.filter { entry in
            let haystack = "\(entry.ocrText) \(entry.sourceLabel) \(entry.formattedDateTime)".lowercased()
            return tokens.allSatisfy { haystack.contains($0) }
        }
    }

    public static func decodeIndex(from data: Data) throws -> [PersistedHistoryEntry] {
        try JSONDecoder().decode([PersistedHistoryEntry].self, from: data)
    }

    public static func encodeIndex(_ entries: [PersistedHistoryEntry]) throws -> Data {
        try JSONEncoder().encode(entries)
    }
}
