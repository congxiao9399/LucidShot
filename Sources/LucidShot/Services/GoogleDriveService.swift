import Foundation
import AppKit

struct GoogleDriveMountInfo {
    let accountLabel: String
    let driveRootURL: URL
}

enum GoogleDriveSaveError: LocalizedError {
    case notDetected
    case encodeFailed
    case writeFailed(String)

    var errorDescription: String? {
        switch self {
        case .notDetected:
            return "未检测到 Google Drive 本地挂载目录，请在设置中手动指定您的 Google Drive 文件夹。"
        case .encodeFailed:
            return "无法将截图编码为 PNG 图片。"
        case .writeFailed(let msg):
            return "写入 Google Drive 失败：\(msg)"
        }
    }
}

@MainActor
final class GoogleDriveService {
    /// 自动探测 macOS FileProvider 下的 Google Drive 桌面挂载目录
    static func detectGoogleDriveMount() -> GoogleDriveMountInfo? {
        let fm = FileManager.default
        let cloudStorage = fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/CloudStorage", isDirectory: true)

        guard let entries = try? fm.contentsOfDirectory(
            at: cloudStorage,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return nil
        }

        for entry in entries where entry.lastPathComponent.hasPrefix("GoogleDrive-") {
            let account = String(entry.lastPathComponent.dropFirst("GoogleDrive-".count))
            let candidates = ["我的云端硬盘", "My Drive"]
            for name in candidates {
                let candidateURL = entry.appendingPathComponent(name, isDirectory: true)
                var isDir: ObjCBool = false
                if fm.fileExists(atPath: candidateURL.path, isDirectory: &isDir), isDir.boolValue {
                    return GoogleDriveMountInfo(accountLabel: account, driveRootURL: candidateURL)
                }
            }
            return GoogleDriveMountInfo(accountLabel: account, driveRootURL: entry)
        }
        return nil
    }

    /// 解析当前生效的 Google Drive 截图目标根目录
    static func resolvedDestinationDirectory() -> URL? {
        let settings = AppSettings.shared
        let custom = settings.googleDriveCustomFolder.trimmingCharacters(in: .whitespacesAndNewlines)
        if !custom.isEmpty {
            return URL(fileURLWithPath: custom, isDirectory: true)
        }
        guard let mount = detectGoogleDriveMount() else {
            return nil
        }
        let sub = settings.googleDriveSubfolderName.trimmingCharacters(in: .whitespacesAndNewlines)
        if sub.isEmpty {
            return mount.driveRootURL
        }
        return mount.driveRootURL.appendingPathComponent(sub, isDirectory: true)
    }

    /// 一键保存高分 PNG 到 Google Drive（自动建目录，按月归档，实时云同步）
    static func saveScreenshotToGoogleDrive(_ image: NSImage, prefix: String = "LucidShot") throws -> URL {
        guard let baseDir = resolvedDestinationDirectory() else {
            throw GoogleDriveSaveError.notDetected
        }
        guard let pngData = ScreenCaptureService.pngData(from: image) else {
            throw GoogleDriveSaveError.encodeFailed
        }

        let fm = FileManager.default
        let now = Date()
        var targetDir = baseDir
        if AppSettings.shared.googleDriveOrganizeByMonth {
            let monthFmt = DateFormatter()
            monthFmt.dateFormat = "yyyy-MM"
            targetDir = baseDir.appendingPathComponent(monthFmt.string(from: now), isDirectory: true)
        }

        do {
            try fm.createDirectory(at: targetDir, withIntermediateDirectories: true)
        } catch {
            throw GoogleDriveSaveError.writeFailed(error.localizedDescription)
        }

        let tsFmt = DateFormatter()
        tsFmt.dateFormat = "yyyyMMdd_HHmmss"
        var fileURL = targetDir.appendingPathComponent("\(prefix)_\(tsFmt.string(from: now)).png")
        var counter = 1
        while fm.fileExists(atPath: fileURL.path) {
            fileURL = targetDir.appendingPathComponent("\(prefix)_\(tsFmt.string(from: now))_\(counter).png")
            counter += 1
        }

        do {
            try pngData.write(to: fileURL, options: .atomic)
        } catch {
            throw GoogleDriveSaveError.writeFailed(error.localizedDescription)
        }

        if AppSettings.shared.googleDriveCopyToClipboardToo {
            ScreenCaptureService.copyToPasteboard(image)
        }

        return fileURL
    }

    /// 异步调用 DeepSeek 为已存入 Google Drive 的截图生成语义化中文文件名并原位重命名
    static func renameWithAISemanticTitle(fileURL: URL, image: NSImage) async -> URL? {
        guard AppSettings.shared.googleDriveSmartAINaming,
              AppSettings.shared.isAIConfigured else {
            return nil
        }

        let prompt = """
        请用 4 到 14 个简体中文字准确概括这张截图的核心主题，作为归档文件名。
        严格要求：只输出纯文本标题本身，不要包含日期、扩展名、引号、标点符号、书名号或斜杠。
        """

        guard let rawTitle = try? await AIVisionService.completeOnce(image: image, prompt: prompt) else {
            return nil
        }

        let cleanTitle = sanitizeFilename(rawTitle)
        guard cleanTitle.count >= 2 else { return nil }

        let dateFmt = DateFormatter()
        dateFmt.dateFormat = "yyyy-MM-dd"
        let datePrefix = dateFmt.string(from: Date())
        let dir = fileURL.deletingLastPathComponent()
        let fm = FileManager.default

        var targetURL = dir.appendingPathComponent("\(datePrefix)_\(cleanTitle).png")
        var idx = 2
        while fm.fileExists(atPath: targetURL.path) {
            targetURL = dir.appendingPathComponent("\(datePrefix)_\(cleanTitle)_\(idx).png")
            idx += 1
        }

        do {
            try fm.moveItem(at: fileURL, to: targetURL)
            return targetURL
        } catch {
            return nil
        }
    }

    private static func sanitizeFilename(_ raw: String) -> String {
        let firstLine = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .newlines)
            .first ?? ""
        let forbidden = CharacterSet(charactersIn: "/\\:*?\"<>|'`~@#%^&+={}[]()（）《》「」【】.,，。!！?？;；\t\r\n")
        let parts = firstLine.components(separatedBy: forbidden).filter { !$0.isEmpty }
        var joined = parts.joined(separator: "_")
        if joined.lowercased().hasSuffix(".png") {
            joined = String(joined.dropLast(4))
        }
        return String(joined.prefix(26)).trimmingCharacters(in: CharacterSet(charactersIn: "_- "))
    }

    /// 保存录制好的动态 GIF 文件直接进入 Google Drive（自动按月归档并同步云端）
    static func saveGifToGoogleDrive(sourceURL: URL) throws -> URL {
        guard let baseDir = resolvedDestinationDirectory() else {
            throw GoogleDriveSaveError.notDetected
        }
        let fm = FileManager.default
        let now = Date()
        var targetDir = baseDir
        if AppSettings.shared.googleDriveOrganizeByMonth {
            let monthFmt = DateFormatter()
            monthFmt.dateFormat = "yyyy-MM"
            targetDir = baseDir.appendingPathComponent(monthFmt.string(from: now), isDirectory: true)
        }
        do {
            try fm.createDirectory(at: targetDir, withIntermediateDirectories: true)
        } catch {
            throw GoogleDriveSaveError.writeFailed(error.localizedDescription)
        }

        let tsFmt = DateFormatter()
        tsFmt.dateFormat = "yyyyMMdd_HHmmss"
        var destURL = targetDir.appendingPathComponent("LucidShot_GIF_\(tsFmt.string(from: now)).gif")
        var counter = 1
        while fm.fileExists(atPath: destURL.path) {
            destURL = targetDir.appendingPathComponent("LucidShot_GIF_\(tsFmt.string(from: now))_\(counter).gif")
            counter += 1
        }

        do {
            try fm.copyItem(at: sourceURL, to: destURL)
        } catch {
            throw GoogleDriveSaveError.writeFailed(error.localizedDescription)
        }
        return destURL
    }

    /// 保存录制完成的 MP4（及可选伴随 SRT 字幕）直接进入 Google Drive
    static func saveRecordingToGoogleDrive(videoURL: URL, srtURL: URL? = nil) throws -> URL {
        guard let baseDir = resolvedDestinationDirectory() else {
            throw GoogleDriveSaveError.notDetected
        }
        let fm = FileManager.default
        let now = Date()
        var targetDir = baseDir
        if AppSettings.shared.googleDriveOrganizeByMonth {
            let monthFmt = DateFormatter()
            monthFmt.dateFormat = "yyyy-MM"
            targetDir = baseDir.appendingPathComponent(monthFmt.string(from: now), isDirectory: true)
        }
        do {
            try fm.createDirectory(at: targetDir, withIntermediateDirectories: true)
        } catch {
            throw GoogleDriveSaveError.writeFailed(error.localizedDescription)
        }

        let tsFmt = DateFormatter()
        tsFmt.dateFormat = "yyyyMMdd_HHmmss"
        let stem = "LucidShot_Rec_\(tsFmt.string(from: now))"
        var destURL = targetDir.appendingPathComponent("\(stem).mp4")
        var counter = 1
        while fm.fileExists(atPath: destURL.path) {
            destURL = targetDir.appendingPathComponent("\(stem)_\(counter).mp4")
            counter += 1
        }

        do {
            try fm.copyItem(at: videoURL, to: destURL)
            if let srt = srtURL, fm.isReadableFile(atPath: srt.path) {
                let srtDest = destURL.deletingPathExtension().appendingPathExtension("srt")
                try? fm.removeItem(at: srtDest)
                try fm.copyItem(at: srt, to: srtDest)
            }
        } catch {
            throw GoogleDriveSaveError.writeFailed(error.localizedDescription)
        }
        return destURL
    }

    /// 保存到本地文件（弹出原生保存对话框，默认指向本地截图文件夹）
    static func saveLocallyWithPanel(_ image: NSImage) -> URL? {
        guard let pngData = ScreenCaptureService.pngData(from: image) else { return nil }

        let dirURL = URL(fileURLWithPath: AppSettings.shared.localSaveFolder, isDirectory: true)
        try? FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)

        let tsFmt = DateFormatter()
        tsFmt.dateFormat = "yyyyMMdd_HHmmss"

        let panel = NSSavePanel()
        panel.title = "保存截图到本地"
        panel.directoryURL = dirURL
        panel.nameFieldStringValue = "LucidShot_\(tsFmt.string(from: Date())).png"
        panel.allowedContentTypes = [.png]
        panel.canCreateDirectories = true

        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let dest = panel.url else {
            return nil
        }

        do {
            try pngData.write(to: dest, options: .atomic)
            return dest
        } catch {
            HUDToast.show(title: "保存失败", subtitle: error.localizedDescription, icon: "xmark.octagon.fill", accentColor: .systemRed)
            return nil
        }
    }
}
