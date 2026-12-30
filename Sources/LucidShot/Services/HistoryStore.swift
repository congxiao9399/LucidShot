import Foundation
import AppKit
import ImageIO
import UniformTypeIdentifiers
import LucidShotCore

/// 持久化本地截图历史库（零主线程阻塞后台编码写盘 + NSCache 自动内存回收 + 离线 Vision OCR 全文索引）
@MainActor
final class HistoryStore: ObservableObject {
    static let shared = HistoryStore()

    @Published private(set) var entries: [PersistedHistoryEntry] = []
    private let maxEntries = 100
    private let thumbCache: NSCache<NSString, NSImage> = {
        let c = NSCache<NSString, NSImage>()
        c.countLimit = 24
        c.totalCostLimit = 6 * 1024 * 1024 // 打开画廊时严格封顶 6MB，关窗即全部清空
        return c
    }()

    private let ioQueue = DispatchQueue(label: "io.github.congxiao9399.LucidShot.historyIO", qos: .utility)
    private let baseDir: URL
    private let indexURL: URL

    private init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        self.baseDir = appSupport.appendingPathComponent("LucidShot/History", isDirectory: true)
        self.indexURL = baseDir.appendingPathComponent("index.json")
        try? FileManager.default.createDirectory(at: baseDir, withIntermediateDirectories: true)
        loadFromDisk()
    }

    func loadFromDisk() {
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode([PersistedHistoryEntry].self, from: data) else {
            entries = []
            return
        }
        let fm = FileManager.default
        entries = decoded.filter { fm.fileExists(atPath: baseDir.appendingPathComponent($0.imageFilename).path) }
    }

    private func persistIndexAsync() {
        let snapshot = entries
        let url = indexURL
        ioQueue.async {
            if let data = try? JSONEncoder().encode(snapshot) {
                try? data.write(to: url, options: .atomic)
            }
        }
    }

    /// 关窗/空闲时立刻释放全部缩略图内存占用
    func purgeThumbnailMemoryCache() {
        thumbCache.removeAllObjects()
    }

    /// 零阻塞记录截图：纯 ImageIO 后台直写 PNG/缩略图 + 独立瞬态子进程离线 OCR，主进程常驻零增长
    func addCapture(image: NSImage, label: String, savedURL: URL? = nil) {
        guard let cg = ScreenCaptureService.cgImage(from: image) else { return }
        let id = UUID()
        let imgName = "\(id.uuidString).png"
        let thumbName = "\(id.uuidString)_thumb.jpg"
        let imgURL = baseDir.appendingPathComponent(imgName)
        let thumbURL = baseDir.appendingPathComponent(thumbName)
        let pw = cg.width
        let ph = cg.height

        let entry = PersistedHistoryEntry(
            id: id,
            timestamp: Date(),
            sourceLabel: label,
            imageFilename: imgName,
            thumbFilename: thumbName,
            pixelWidth: pw,
            pixelHeight: ph,
            ocrText: "",
            ocrIndexed: false,
            savedURLPath: savedURL?.path
        )

        ioQueue.async {
            autoreleasepool {
                // 1. 直接用 ImageIO 写盘原图 PNG（零 NSBitmapImageRep / NSImage 内存翻倍）
                if let pngDest = CGImageDestinationCreateWithURL(imgURL as CFURL, UTType.png.identifier as CFString, 1, nil) {
                    CGImageDestinationAddImage(pngDest, cg, nil)
                    _ = CGImageDestinationFinalize(pngDest)
                }

                // 2. 用 ImageIO 生成 <=460px 轻量缩略图写盘（画廊未打开时不解码进内存）
                if let src = CGImageSourceCreateWithURL(imgURL as CFURL, nil) {
                    let opts: [CFString: Any] = [
                        kCGImageSourceCreateThumbnailFromImageAlways: true,
                        kCGImageSourceCreateThumbnailWithTransform: true,
                        kCGImageSourceThumbnailMaxPixelSize: 460
                    ]
                    if let thumbCG = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary),
                       let jpgDest = CGImageDestinationCreateWithURL(thumbURL as CFURL, UTType.jpeg.identifier as CFString, 1, nil) {
                        CGImageDestinationAddImage(jpgDest, thumbCG, [kCGImageDestinationLossyCompressionQuality: 0.76] as CFDictionary)
                        _ = CGImageDestinationFinalize(jpgDest)
                    }
                }
            }

            Task { @MainActor in
                HistoryStore.shared.insertEntryOnMain(entry)
            }

            // 3. 串行调用独立瞬态 Vision 子进程对磁盘 PNG 建离线全文索引（主进程零加载 Vision/Espresso）
            Task.detached(priority: .utility) {
                let text = (try? await OCRService.recognize(fileURL: imgURL, serialForBackground: true).fullText) ?? ""
                await MainActor.run {
                    HistoryStore.shared.markOCRResult(id: id, text: text)
                }
            }
        }
    }

    private func insertEntryOnMain(_ entry: PersistedHistoryEntry) {
        entries.insert(entry, at: 0)
        pruneIfNeeded()
        persistIndexAsync()
    }

    private func markOCRResult(id: UUID, text: String) {
        guard let idx = entries.firstIndex(where: { $0.id == id }) else { return }
        entries[idx].ocrText = text
        entries[idx].ocrIndexed = true
        persistIndexAsync()
    }

    func thumbnail(for entry: PersistedHistoryEntry) -> NSImage? {
        let key = entry.id.uuidString as NSString
        if let cached = thumbCache.object(forKey: key) {
            return cached
        }
        let thumbURL = baseDir.appendingPathComponent(entry.thumbFilename)
        if let img = NSImage(contentsOf: thumbURL) {
            thumbCache.setObject(img, forKey: key)
            return img
        }
        let fullURL = baseDir.appendingPathComponent(entry.imageFilename)
        if let src = CGImageSourceCreateWithURL(fullURL as CFURL, nil) {
            let opts: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 460
            ]
            if let thumbCG = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) {
                let img = NSImage(cgImage: thumbCG, size: NSSize(width: thumbCG.width, height: thumbCG.height))
                let cost = thumbCG.width * thumbCG.height * 4
                thumbCache.setObject(img, forKey: key, cost: cost)
                return img
            }
        }
        return nil
    }

    func fullImage(for entry: PersistedHistoryEntry) -> NSImage? {
        let fullURL = baseDir.appendingPathComponent(entry.imageFilename)
        return NSImage(contentsOf: fullURL)
    }

    func filteredEntries(query: String) -> [PersistedHistoryEntry] {
        HistoryQueryCore.filter(entries, query: query)
    }

    func delete(id: UUID) {
        guard let idx = entries.firstIndex(where: { $0.id == id }) else { return }
        let removed = entries.remove(at: idx)
        thumbCache.removeObject(forKey: id.uuidString as NSString)
        let imgURL = baseDir.appendingPathComponent(removed.imageFilename)
        let thumbURL = baseDir.appendingPathComponent(removed.thumbFilename)
        ioQueue.async {
            try? FileManager.default.removeItem(at: imgURL)
            try? FileManager.default.removeItem(at: thumbURL)
        }
        persistIndexAsync()
    }

    func clearAll() {
        let all = entries
        entries.removeAll()
        thumbCache.removeAllObjects()
        let dir = baseDir
        ioQueue.async {
            for item in all {
                try? FileManager.default.removeItem(at: dir.appendingPathComponent(item.imageFilename))
                try? FileManager.default.removeItem(at: dir.appendingPathComponent(item.thumbFilename))
            }
        }
        persistIndexAsync()
    }

    private func pruneIfNeeded() {
        var toDelete: [PersistedHistoryEntry] = []
        while entries.count > maxEntries {
            let removed = entries.removeLast()
            thumbCache.removeObject(forKey: removed.id.uuidString as NSString)
            toDelete.append(removed)
        }
        if !toDelete.isEmpty {
            let dir = baseDir
            ioQueue.async {
                for item in toDelete {
                    try? FileManager.default.removeItem(at: dir.appendingPathComponent(item.imageFilename))
                    try? FileManager.default.removeItem(at: dir.appendingPathComponent(item.thumbFilename))
                }
            }
        }
    }
}
