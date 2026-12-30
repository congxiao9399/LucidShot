import Foundation
import AppKit
import CoreGraphics

enum StickerKind: Equatable, Hashable {
    case emoji(String)
    case symbol(String)
    case customImage(String) // 保存在 Application Support/LucidShot/Stickers/ 下的文件名
}

struct CustomStickerItem: Identifiable, Equatable {
    let id: String // filename
    let filename: String
    let image: NSImage
}

enum EmojiSubCategory: Int, CaseIterable, Identifiable {
    case popular = 0
    case emotion = 1
    case gesture = 2
    case symbol  = 3
    case work    = 4

    var id: Int { rawValue }
    var title: String {
        switch self {
        case .popular: return "常用"
        case .emotion: return "情绪"
        case .gesture: return "手势"
        case .symbol:  return "标记"
        case .work:    return "办公"
        }
    }
}

/// 表情包 / 矢量标识 / 自定义 PNG 贴纸库（支持导入本地透明底表情包并永久保存）
@MainActor
final class StickerLibrary: ObservableObject {
    static let shared = StickerLibrary()

    /// 5 大分类共 170 个高频精选 Emoji（每类 30～40 个，10 列平铺一屏全览无需左右滑动）
    let emojiGroups: [EmojiSubCategory: [String]] = [
        .popular: [
            "😂", "🤣", "🔥", "👍", "🎉", "❤️", "👀", "💡", "🚀", "🙏",
            "😎", "🤔", "😱", "✅", "❌", "⚠️", "📌", "⭐", "💯", "👏",
            "🫶", "🤯", "🥳", "😅", "🫡", "🥺", "😭", "😡", "🤩", "🤡",
            "👇", "👉", "👆", "💬", "🎯", "🏆", "💰", "🎁", "✨", "🐾"
        ],
        .emotion: [
            "😀", "😄", "😁", "😆", "🥹", "😊", "😇", "🙂", "🙃", "😉",
            "😌", "😍", "🥰", "😘", "😜", "🤪", "😝", "🧐", "🤓", "😏",
            "😒", "😞", "😔", "😟", "😕", "🙁", "😣", "😖", "😫", "😩",
            "😤", "😠", "🤬", "😳", "🥵", "🥶", "🫠", "🤫", "🤭", "😴"
        ],
        .gesture: [
            "👍", "👎", "👌", "🤌", "🤏", "✌️", "🤞", "🫰", "🤟", "🤘",
            "🤙", "👈", "👉", "👆", "👇", "☝️", "✋", "🤚", "🖐️", "🖖",
            "👋", "👏", "🙌", "🫶", "👐", "🤲", "🤝", "🙏", "💪", "✍️"
        ],
        .symbol: [
            "✅", "☑️", "✔️", "❌", "❎", "🚫", "⛔", "⚠️", "❗", "❓",
            "‼️", "⁉️", "💯", "🔥", "⚡", "💥", "💫", "✨", "🌟", "⭐",
            "🎯", "📌", "📍", "🚩", "🏷️", "💡", "🔔", "📣", "💬", "💭"
        ],
        .work: [
            "💻", "📱", "⌨️", "🖥️", "🖱️", "📊", "📈", "📉", "📋", "📝",
            "📁", "📂", "🔍", "🔎", "🔒", "🔑", "🛠️", "⚙️", "🧪", "🤖",
            "☕", "🍵", "🍺", "🎂", "🍕", "🚗", "✈️", "🏠", "⏰", "⏳"
        ]
    ]

    func emojis(for category: EmojiSubCategory) -> [String] {
        emojiGroups[category] ?? builtInEmojis
    }

    var builtInEmojis: [String] {
        emojiGroups[.popular] ?? []
    }

    /// 高清矢量标识 / 状态图标（20 个 SF Symbols，2 行 × 10 列一屏全览，随调色板颜色染色）
    let builtInSymbols: [(name: String, label: String)] = [
        ("checkmark.seal.fill", "认证通过"),
        ("xmark.octagon.fill", "禁止/错误"),
        ("exclamationmark.triangle.fill", "警告提醒"),
        ("star.fill", "重点星标"),
        ("flame.fill", "热门焦点"),
        ("bolt.fill", "极速/高亮"),
        ("hand.thumbsup.fill", "点赞推荐"),
        ("crown.fill", "冠军/核心"),
        ("flag.fill", "标记旗帜"),
        ("tag.fill", "标签分类"),
        ("lock.fill", "隐私锁定"),
        ("bell.fill", "通知提醒"),
        ("heart.fill", "喜欢收藏"),
        ("sparkles", "AI/亮点"),
        ("magnifyingglass", "放大检查"),
        ("questionmark.circle.fill", "疑问批注"),
        ("pin.fill", "重点置顶"),
        ("eye.fill", "注意查看"),
        ("lightbulb.fill", "灵感提示"),
        ("paperplane.fill", "发送分享")
    ]

    @Published private(set) var customStickers: [CustomStickerItem] = []

    private let stickersDir: URL
    private nonisolated(unsafe) static var cgCache: [String: CGImage] = [:]
    private nonisolated static let cacheLock = NSLock()

    private init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        self.stickersDir = appSupport.appendingPathComponent("LucidShot/Stickers", isDirectory: true)
        try? FileManager.default.createDirectory(at: stickersDir, withIntermediateDirectories: true)
        reloadCustomStickers()
    }

    /// 截图/空闲时清理离屏贴纸 CGImage 缓存（需要绘制时自动按需重新加载）
    nonisolated static func purgeCGImageCache() {
        cacheLock.withLock {
            cgCache.removeAll()
        }
    }

    func reloadCustomStickers() {
        let fm = FileManager.default
        guard let urls = try? fm.contentsOfDirectory(
            at: stickersDir,
            includingPropertiesForKeys: [.creationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            customStickers = []
            return
        }

        let allowed = Set(["png", "jpg", "jpeg", "webp", "gif", "tiff"])
        let sorted = urls
            .filter { allowed.contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }

        var list: [CustomStickerItem] = []
        for u in sorted {
            if let img = NSImage(contentsOf: u) {
                list.append(CustomStickerItem(id: u.lastPathComponent, filename: u.lastPathComponent, image: img))
            }
        }
        customStickers = list
    }

    /// 导入本地表情包/图标图片并持久化
    @discardableResult
    func importCustomSticker(from sourceURL: URL) -> CustomStickerItem? {
        guard let img = NSImage(contentsOf: sourceURL),
              let png = ScreenCaptureService.pngData(from: img) else {
            return nil
        }
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyyMMdd_HHmmss"
        let name = "sticker_\(fmt.string(from: Date()))_\(UUID().uuidString.prefix(5)).png"
        let dest = stickersDir.appendingPathComponent(name)
        do {
            try png.write(to: dest, options: .atomic)
            reloadCustomStickers()
            return customStickers.first(where: { $0.filename == name })
        } catch {
            return nil
        }
    }

    func deleteCustomSticker(filename: String) {
        let target = stickersDir.appendingPathComponent(filename)
        try? FileManager.default.removeItem(at: target)
        Self.cacheLock.withLock {
            _ = Self.cgCache.removeValue(forKey: filename)
        }
        customStickers.removeAll(where: { $0.filename == filename })
    }

    /// 供 AnnotationRenderer 在任意绘制上下文快速获取自定义贴纸高清 CGImage
    nonisolated static func cachedCGImage(named filename: String) -> CGImage? {
        if let hit = cacheLock.withLock({ cgCache[filename] }) {
            return hit
        }

        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let url = appSupport.appendingPathComponent("LucidShot/Stickers", isDirectory: true).appendingPathComponent(filename)
        guard let img = NSImage(contentsOf: url),
              let cg = ScreenCaptureService.cgImage(from: img) else {
            return nil
        }
        cacheLock.withLock {
            cgCache[filename] = cg
        }
        return cg
    }
}
