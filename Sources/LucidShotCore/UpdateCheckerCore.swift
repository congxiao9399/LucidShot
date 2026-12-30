import Foundation

public struct AppUpdateInfo: Sendable, Equatable {
    public let currentVersion: String
    public let latestVersion: String
    public let releaseURL: URL
    public let releaseNotes: String
    public let isUpdateAvailable: Bool

    public init(
        currentVersion: String,
        latestVersion: String,
        releaseURL: URL,
        releaseNotes: String,
        isUpdateAvailable: Bool
    ) {
        self.currentVersion = currentVersion
        self.latestVersion = latestVersion
        self.releaseURL = releaseURL
        self.releaseNotes = releaseNotes
        self.isUpdateAvailable = isUpdateAvailable
    }
}

/// Zero-dependency GitHub Releases update checker with semantic version comparison.
public enum UpdateCheckerCore {
    public static let releasesEndpoint = URL(string: "https://api.github.com/repos/congxiao9399/LucidShot/releases/latest")!

    /// Compare two semver strings (`"1.2.0"` vs `"v1.1.0"`). Returns >0 if lhs > rhs, <0 if lhs < rhs, 0 if equal.
    public static func compareVersions(_ lhs: String, _ rhs: String) -> Int {
        func parse(_ v: String) -> [Int] {
            let trimmed = v.trimmingCharacters(in: .whitespacesAndNewlines)
            let noPrefix = trimmed.hasPrefix("v") || trimmed.hasPrefix("V") ? String(trimmed.dropFirst()) : trimmed
            let core = noPrefix.split(separator: "-", maxSplits: 1).first.map(String.init) ?? noPrefix
            return core.split(separator: ".").map { Int($0) ?? 0 }
        }
        let a = parse(lhs)
        let b = parse(rhs)
        let count = max(a.count, b.count)
        for i in 0..<count {
            let av = i < a.count ? a[i] : 0
            let bv = i < b.count ? b[i] : 0
            if av != bv { return av < bv ? -1 : 1 }
        }
        return 0
    }

    public static func checkLatest(currentVersion: String, session: URLSession = .shared) async throws -> AppUpdateInfo {
        var req = URLRequest(url: releasesEndpoint, timeoutInterval: 10)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.setValue("LucidShot/\(currentVersion)", forHTTPHeaderField: "User-Agent")

        let (data, resp) = try await session.data(for: req)
        if let http = resp as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw NSError(domain: "UpdateCheckerCore", code: http.statusCode, userInfo: [
                NSLocalizedDescriptionKey: "GitHub API HTTP \(http.statusCode)"
            ])
        }

        struct ReleaseDTO: Decodable {
            let tag_name: String
            let html_url: String
            let body: String?
        }

        let dto = try JSONDecoder().decode(ReleaseDTO.self, from: data)
        let cleanLatest = dto.tag_name.hasPrefix("v") ? String(dto.tag_name.dropFirst()) : dto.tag_name
        let url = URL(string: dto.html_url) ?? URL(string: "https://github.com/congxiao9399/LucidShot/releases/latest")!
        let hasUpdate = compareVersions(cleanLatest, currentVersion) > 0
        return AppUpdateInfo(
            currentVersion: currentVersion,
            latestVersion: cleanLatest,
            releaseURL: url,
            releaseNotes: dto.body ?? "",
            isUpdateAvailable: hasUpdate
        )
    }
}
