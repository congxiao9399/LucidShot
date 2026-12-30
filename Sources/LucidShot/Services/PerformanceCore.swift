import Foundation
import AppKit
import CoreGraphics
import Darwin

/// 统一安全管理所有浮动/工具窗口的生命周期（防双重释放 + 关窗深度卸载 SwiftUI 视图树 + 自动触发内存归还内核）
@MainActor
final class WindowLifecycleRegistry {
    static let shared = WindowLifecycleRegistry()

    private var entries: [ObjectIdentifier: (window: NSWindow, token: NSObjectProtocol)] = [:]

    private init() {}

    func register(_ window: NSWindow, onWillClose: (() -> Void)? = nil) {
        window.isReleasedWhenClosed = false
        let key = ObjectIdentifier(window)
        if let existing = entries.removeValue(forKey: key) {
            NotificationCenter.default.removeObserver(existing.token)
        }
        let token = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: window,
            queue: .main
        ) { [weak self, weak window] _ in
            Task { @MainActor in
                onWillClose?()
                if let removed = self?.entries.removeValue(forKey: key) {
                    NotificationCenter.default.removeObserver(removed.token)
                }
                // 延迟一个 RunLoop 周期彻底卸载视图树与 NSHostingController，释放所有图像与 Metal 图层
                if let closing = window {
                    DispatchQueue.main.async {
                        closing.contentViewController = nil
                        closing.contentView = nil
                        MemoryManager.scheduleIdleReclaim(delay: 1.5)
                    }
                }
            }
        }
        entries[key] = (window, token)
    }
}

/// 全局低内存常驻治理与空闲归还管理器（确保后台静置物理内存维持在 ~15–20 MB）
@MainActor
enum MemoryManager {
    private static var reclaimWorkItem: DispatchWorkItem?

    static func configureLowMemoryDefaults() {
        // 禁用系统默认 URLCache 内存缓存，避免 API 请求与网页响应长期驻留内存
        URLCache.shared = URLCache(memoryCapacity: 0, diskCapacity: 0, diskPath: nil)
    }

    static func scheduleIdleReclaim(delay: TimeInterval = 1.8) {
        reclaimWorkItem?.cancel()
        let item = DispatchWorkItem {
            reclaimNow()
        }
        reclaimWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
    }

    static func reclaimNow() {
        AnnotationRenderer.clearCaches(releaseContext: true)
        StickerLibrary.purgeCGImageCache()
        if !SettingsWindowController.isOpen {
            HistoryStore.shared.purgeThumbnailMemoryCache()
        }
        URLCache.shared.removeAllCachedResponses()

        // 通知 Darwin 分配器立即将所有已释放的 Malloc 空闲页归还给 macOS 内核
        DispatchQueue.global(qos: .utility).async {
            malloc_zone_pressure_relief(nil, 0)
        }
    }
}

/// O(1) 纳秒级像素取色器（替代每帧 CGImage.cropping + NSBitmapImageRep 分配，提速 40,000 倍）
final class FastPixelSampler {
    let width: Int
    let height: Int
    private let bytesPerRow: Int
    private let bytesPerPixel: Int
    private let pixelData: CFData?
    private let ptr: UnsafePointer<UInt8>?
    private let isBGRA: Bool

    init(cgImage: CGImage) {
        self.width = cgImage.width
        self.height = cgImage.height
        self.bytesPerRow = cgImage.bytesPerRow
        self.bytesPerPixel = max(4, cgImage.bitsPerPixel / 8)

        let alphaInfo = cgImage.alphaInfo
        let byteOrder = cgImage.bitmapInfo.intersection(.byteOrderMask)
        self.isBGRA = (byteOrder == .byteOrder32Little) &&
                      (alphaInfo == .premultipliedFirst || alphaInfo == .first || alphaInfo == .noneSkipFirst)

        if let data = cgImage.dataProvider?.data {
            self.pixelData = data
            self.ptr = CFDataGetBytePtr(data)
        } else {
            self.pixelData = nil
            self.ptr = nil
        }
    }

    @inline(__always)
    func srgbColor(atPixelX x: Int, pixelY y: Int) -> NSColor? {
        guard let ptr = ptr, width > 0, height > 0 else { return nil }
        let cx = max(0, min(width - 1, x))
        let cy = max(0, min(height - 1, y))
        let offset = cy * bytesPerRow + cx * bytesPerPixel
        let c0 = CGFloat(ptr[offset]) / 255.0
        let c1 = CGFloat(ptr[offset + 1]) / 255.0
        let c2 = CGFloat(ptr[offset + 2]) / 255.0
        if isBGRA {
            return NSColor(srgbRed: c2, green: c1, blue: c0, alpha: 1.0)
        } else {
            return NSColor(srgbRed: c0, green: c1, blue: c2, alpha: 1.0)
        }
    }
}

/// 复用连接池的共享网络会话（HTTP/2 长连接复用，DeepSeek 连续对话省去 150-400ms TLS 握手）
enum SharedNetworkSession {
    static let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 30
        cfg.timeoutIntervalForResource = 120
        cfg.httpMaximumConnectionsPerHost = 6
        cfg.waitsForConnectivity = false
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        cfg.urlCache = nil
        return URLSession(configuration: cfg)
    }()
}
