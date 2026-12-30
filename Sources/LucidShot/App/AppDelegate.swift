import Foundation
import AppKit
import LucidShotCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let statusMenu = NSMenu()
    private let captureController = CaptureOverlayController()
    private let scrollCaptureController = ScrollCaptureController()
    private let gifRecorderController = GifRecorderController()
    private let screenRecorderController = ScreenRecorderController()
    private let delayCaptureController = DelayCaptureController()

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        MemoryManager.configureLowMemoryDefaults()
        NSApp.setActivationPolicy(.accessory)
        StudioTheme.applyAppAppearance(AppSettings.shared.appearanceMode)

        setupMenuBar()
        setupPinCallbacks()
        registerGlobalHotKeys()

        let perms = PermissionManager.shared
        perms.refresh()
        if !perms.hasScreenRecording {
            SettingsWindowController.show(tab: .permissions)
            HUDToast.show(
                title: "欢迎使用 LucidShot",
                subtitle: "开启「屏幕录制」权限后即可随时按 \(AppSettings.shared.captureHotKeyDisplay) 截图",
                icon: "camera.viewfinder",
                accentColor: StudioTheme.nsAccent,
                duration: 5.5
            )
        } else {
            let hk = AppSettings.shared.captureHotKeyDisplay
            let driveNote = GoogleDriveService.detectGoogleDriveMount().map { "已连接 Google Drive (\($0.accountLabel))" } ?? "支持智能吸附 / 美化 / 画廊搜图 / AI"
            HUDToast.show(
                title: "LucidShot v\(appVersion) 已就绪",
                subtitle: "按下 \(hk) 截图 · \(driveNote)",
                icon: "sparkles",
                accentColor: StudioTheme.nsAccent,
                duration: 3.5
            )
        }

        // 启动提示条淡出后执行一次内核空闲页归还，保持超轻常驻
        MemoryManager.scheduleIdleReclaim(delay: 5.0)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        SettingsWindowController.show()
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationWillTerminate(_ notification: Notification) {
        HotKeyManager.shared.unregisterAll()
    }

    // MARK: - Menu Bar Setup

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let btn = statusItem.button {
            let img = NSImage(systemSymbolName: "camera.viewfinder", accessibilityDescription: "LucidShot")
            img?.isTemplate = true
            btn.image = img
            btn.toolTip = "LucidShot · 智能截图 / 多贴图 / 长图 / OCR / 翻译 / AI 识图 / 自动缩放录屏"
        }

        statusMenu.delegate = self
        statusItem.menu = statusMenu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let header = NSMenuItem(title: "LucidShot v\(appVersion) 智能截图工作台", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        menu.addItem(.separator())

        let hkLabel = AppSettings.shared.captureHotKeyDisplay.replacingOccurrences(of: " ", with: "")
        addMenuItem("开始截图", shortcut: hkLabel, symbol: "crop", action: #selector(menuCaptureStandard))
        addMenuItem("自动缩放录屏（MP4 + 可选配音字幕）", shortcut: "⌥⇧R", symbol: "video.fill", action: #selector(menuRecordScreen))
        addMenuItem("将剪贴板图片置顶贴图", shortcut: "", symbol: "pin.fill", action: #selector(menuPinClipboard))

        // 延时截图二级菜单
        let delayItem = NSMenuItem(title: "延时截图", action: nil, keyEquivalent: "")
        delayItem.image = NSImage(systemSymbolName: "timer", accessibilityDescription: "延时截图")
        let delaySub = NSMenu()
        let d3 = NSMenuItem(title: "3 秒后截图（适合下拉菜单 / 悬停提示）", action: #selector(menuDelay3), keyEquivalent: "")
        d3.target = self
        let d5 = NSMenuItem(title: "5 秒后截图", action: #selector(menuDelay5), keyEquivalent: "")
        d5.target = self
        delaySub.addItem(d3)
        delaySub.addItem(d5)
        delayItem.submenu = delaySub
        menu.addItem(delayItem)

        let galleryCount = HistoryStore.shared.entries.count
        let galleryLabel = galleryCount > 0 ? "历史截图画廊 · 搜图（\(galleryCount)）" : "历史截图画廊 · 搜图"
        addMenuItem(galleryLabel, shortcut: "", symbol: "photo.on.rectangle.angled", action: #selector(menuOpenGallery))
        if GifRecorderEngine.latestRecordedGifResult() != nil {
            addMenuItem("打开最近录制的 GIF 预览与导出", shortcut: "", symbol: "record.circle", action: #selector(menuOpenLatestGif))
        }

        menu.addItem(.separator())

        // 置顶贴图管理（鼠标穿透恢复 / 右侧小点停靠 / 一键整齐平铺 / 展开 / 关闭）
        let pinMgr = PinWindowManager.shared
        if pinMgr.pinCount > 0 {
            if pinMgr.hasClickThroughPins {
                addMenuItem("退出全部鼠标穿透", shortcut: "⌥⇧X", symbol: "hand.point.up.left.fill", action: #selector(menuExitClickThrough))
            }
            addMenuItem("小点右侧边缘整齐停靠（\(pinMgr.pinCount)）", shortcut: "", symbol: "sidebar.right", action: #selector(menuDockDotsRight))
            if pinMgr.pinCount >= 2 {
                addMenuItem("展开贴图一键整齐平铺", shortcut: "", symbol: "rectangle.grid.2x2", action: #selector(menuTileAllPins))
            }
            if pinMgr.hasCollapsedDots {
                addMenuItem("展开全部小点贴图", shortcut: "", symbol: "arrow.up.left.and.arrow.down.right", action: #selector(menuExpandAllPins))
            }
            addMenuItem("关闭所有置顶贴图", shortcut: "", symbol: "pin.slash", action: #selector(menuCloseAllPins))
            menu.addItem(.separator())
        }

        // 最近截图历史子菜单（直接读取持久化 HistoryStore，常驻零额外内存）
        let history = HistoryStore.shared.entries
        if !history.isEmpty {
            let historyItem = NSMenuItem(title: "最近截图记录（\(min(10, history.count))）", action: nil, keyEquivalent: "")
            historyItem.image = NSImage(systemSymbolName: "clock.arrow.circlepath", accessibilityDescription: nil)
            let sub = NSMenu()
            for (idx, record) in history.prefix(10).enumerated() {
                let title = "\(record.formattedTimeOnly) · \(record.sourceLabel)"
                let entry = NSMenuItem(title: title, action: nil, keyEquivalent: "")
                let itemActions = NSMenu()
                itemActions.addItem(makeHistoryAction("置顶贴图", tag: idx, selector: #selector(historyPin(_:))))
                itemActions.addItem(makeHistoryAction("一键美化出图", tag: idx, selector: #selector(historyBeautify(_:))))
                itemActions.addItem(makeHistoryAction("OCR 提取文字 / 扫码", tag: idx, selector: #selector(historyOCR(_:))))
                itemActions.addItem(makeHistoryAction("提取表格（Excel / CSV）", tag: idx, selector: #selector(historyTable(_:))))
                itemActions.addItem(makeHistoryAction("识图翻译", tag: idx, selector: #selector(historyTranslate(_:))))
                itemActions.addItem(makeHistoryAction("AI 识图问答", tag: idx, selector: #selector(historyAI(_:))))
                itemActions.addItem(makeHistoryAction("存入 Google Drive", tag: idx, selector: #selector(historyDrive(_:))))
                itemActions.addItem(makeHistoryAction("复制图片", tag: idx, selector: #selector(historyCopy(_:))))
                entry.submenu = itemActions
                sub.addItem(entry)
            }
            historyItem.submenu = sub
            menu.addItem(historyItem)
        }

        // Google Drive 快捷入口
        if let dest = GoogleDriveService.resolvedDestinationDirectory() {
            let driveItem = NSMenuItem(title: "打开 Google Drive 截图目录", action: #selector(menuOpenGoogleDriveFolder), keyEquivalent: "")
            driveItem.target = self
            driveItem.image = NSImage(systemSymbolName: "folder.badge.person.crop", accessibilityDescription: nil)
            driveItem.toolTip = dest.path
            menu.addItem(driveItem)
        }

        menu.addItem(.separator())
        addMenuItem("偏好设置与权限检查…", shortcut: "⌘,", symbol: "gearshape", action: #selector(menuOpenSettings))
        addMenuItem("退出 LucidShot", shortcut: "⌘Q", symbol: "power", action: #selector(menuQuit))
    }

    private func addMenuItem(_ title: String, shortcut: String, symbol: String, action: Selector) {
        let label = shortcut.isEmpty ? title : "\(title)    \(shortcut)"
        let item = NSMenuItem(title: label, action: action, keyEquivalent: "")
        item.target = self
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
        statusMenu.addItem(item)
    }

    private func makeHistoryAction(_ title: String, tag: Int, selector: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: "")
        item.target = self
        item.tag = tag
        return item
    }

    // MARK: - Global HotKeys & Pin Callbacks

    private func registerGlobalHotKeys() {
        HotKeyManager.shared.registerFromSettings { [weak self] action in
            guard let self = self else { return }
            switch action {
            case .captureStandard:
                self.startCapture(intent: .standard)
            case .exitPinClickThrough:
                PinWindowManager.shared.exitAllClickThrough()
            case .recordScreen:
                self.startFullOrLastScreenRecording()
            }
        }
    }

    private func setupPinCallbacks() {
        PinWindowManager.shared.callbacks = PinActionCallbacks(
            onBeautify: { [weak self] img in self?.openBeautify(img) },
            onOCR: { [weak self] img in self?.openOCR(img) },
            onTable: { img in SmartTableWindowController.show(image: img) },
            onTranslate: { [weak self] img in self?.openTranslate(img) },
            onAI: { [weak self] img in self?.openAI(img) },
            onGoogleDrive: { [weak self] img in self?.saveToGoogleDrive(img) },
            onSaveLocal: { [weak self] img in self?.saveToLocal(img) }
        )
    }

    // MARK: - Core Actions

    func startDelayedCapture(seconds: Int) {
        delayCaptureController.startCountdown(seconds: seconds) { [weak self] in
            self?.startCapture(intent: .standard)
        }
    }

    func startCapture(intent: CaptureIntent) {
        delayCaptureController.cancel()
        captureController.beginCapture(intent: intent) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .copy(let img):
                ScreenCaptureService.copyToPasteboard(img)
                AppSettings.shared.recordCapture(img, label: "已复制")
                HUDToast.show(title: "截图已复制到剪贴板", icon: "checkmark.circle.fill", accentColor: StudioTheme.nsAccent, duration: 2.2)

            case .pin(let img, let rect):
                AppSettings.shared.recordCapture(img, label: "置顶贴图")
                PinWindowManager.shared.pin(image: img, at: rect)

            case .beautify(let img):
                AppSettings.shared.recordCapture(img, label: "美化出图")
                self.openBeautify(img)

            case .scrollCapture(let display, let flippedRect, let initialCG):
                self.startScrollingCapture(display: display, flippedRect: flippedRect, initialCG: initialCG)

            case .recordGif(let display, let flippedRect):
                self.startGifRecording(display: display, flippedRect: flippedRect)

            case .recordVideo(let display, let flippedRect):
                self.startScreenRecording(
                    displayID: display.displayID,
                    screenFrame: display.screen.frame,
                    visibleFrame: display.screen.visibleFrame,
                    backingScale: display.backingScale,
                    flippedRect: flippedRect
                )

            case .ocr(let img):
                AppSettings.shared.recordCapture(img, label: "OCR 提字")
                self.openOCR(img)

            case .table(let img):
                AppSettings.shared.recordCapture(img, label: "提取表格")
                SmartTableWindowController.show(image: img)

            case .translate(let img):
                AppSettings.shared.recordCapture(img, label: "识图翻译")
                self.openTranslate(img)

            case .aiVision(let img):
                AppSettings.shared.recordCapture(img, label: "AI 识图")
                self.openAI(img)

            case .googleDrive(let img):
                self.saveToGoogleDrive(img)

            case .saveLocal(let img):
                self.saveToLocal(img)

            case .barcodeDetected(let code):
                self.handleDetectedBarcode(code)

            case .colorPicked(let hex):
                HUDToast.show(title: "已复制色号 \(hex)", icon: "eyedropper.halffull", accentColor: StudioTheme.nsAccent, duration: 2.2)

            case .cancel:
                break
            }
        }
    }

    private func startGifRecording(display: CapturedDisplay, flippedRect: CGRect) {
        gifRecorderController.start(display: display, flippedRect: flippedRect) { [weak self] result in
            guard let self = self, let gifResult = result else { return }
            GifPreviewWindowController.show(
                result: gifResult,
                onSaveGoogleDrive: { [weak self] url in
                    self?.saveGifToGoogleDrive(url)
                },
                onReRecord: { [weak self] in
                    self?.startGifRecording(display: display, flippedRect: flippedRect)
                }
            )
        }
    }

    private func startFullOrLastScreenRecording() {
        let mouseLoc = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { $0.frame.contains(mouseLoc) }) ?? NSScreen.main ?? NSScreen.screens.first
        guard let screen,
              let screenNum = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return
        }
        let displayID = CGDirectDisplayID(screenNum.uint32Value)
        let fullRect = CGRect(origin: .zero, size: screen.frame.size)
        startScreenRecording(
            displayID: displayID,
            screenFrame: screen.frame,
            visibleFrame: screen.visibleFrame,
            backingScale: screen.backingScaleFactor,
            flippedRect: fullRect
        )
    }

    private func startScreenRecording(
        displayID: CGDirectDisplayID,
        screenFrame: CGRect,
        visibleFrame: CGRect,
        backingScale: CGFloat,
        flippedRect: CGRect
    ) {
        screenRecorderController.start(
            displayID: displayID,
            screenFrame: screenFrame,
            visibleFrame: visibleFrame,
            backingScale: backingScale,
            flippedRect: flippedRect
        ) { [weak self] result in
            guard let self, let videoResult = result else { return }
            RecordingPreviewWindowController.show(
                result: videoResult,
                onSaveGoogleDrive: { [weak self] videoURL, srtURL in
                    self?.saveVideoToGoogleDrive(videoURL: videoURL, srtURL: srtURL)
                }
            )
        }
    }

    private func saveVideoToGoogleDrive(videoURL: URL, srtURL: URL?) {
        do {
            let destURL = try GoogleDriveService.saveRecordingToGoogleDrive(videoURL: videoURL, srtURL: srtURL)
            HUDToast.show(
                title: "录屏已保存到 Google Drive",
                subtitle: destURL.lastPathComponent,
                icon: "externaldrive.badge.checkmark",
                accentColor: .systemGreen,
                duration: 4.5,
                actionTitle: "在访达显示",
                onAction: {
                    NSWorkspace.shared.activateFileViewerSelecting([destURL])
                }
            )
        } catch {
            HUDToast.show(
                title: "录屏存入 Google Drive 失败",
                subtitle: error.localizedDescription,
                icon: "exclamationmark.triangle.fill",
                accentColor: .systemOrange,
                duration: 5.0,
                actionTitle: "打开设置",
                onAction: {
                    SettingsWindowController.show(tab: .googleDrive)
                }
            )
        }
    }

    private func saveGifToGoogleDrive(_ sourceURL: URL) {
        do {
            let destURL = try GoogleDriveService.saveGifToGoogleDrive(sourceURL: sourceURL)
            HUDToast.show(
                title: "GIF 已保存到 Google Drive",
                subtitle: destURL.lastPathComponent,
                icon: "externaldrive.badge.checkmark",
                accentColor: .systemGreen,
                duration: 4.5,
                actionTitle: "在访达显示",
                onAction: {
                    NSWorkspace.shared.activateFileViewerSelecting([destURL])
                }
            )
        } catch {
            HUDToast.show(
                title: "GIF 存入 Google Drive 失败",
                subtitle: error.localizedDescription,
                icon: "exclamationmark.triangle.fill",
                accentColor: .systemOrange,
                duration: 5.0,
                actionTitle: "打开设置",
                onAction: {
                    SettingsWindowController.show(tab: .googleDrive)
                }
            )
        }
    }

    private func startScrollingCapture(display: CapturedDisplay, flippedRect: CGRect, initialCG: CGImage) {
        scrollCaptureController.start(display: display, flippedRect: flippedRect, initialImage: initialCG) { [weak self] outcome in
            guard let self = self else { return }
            switch outcome {
            case .copy(let longImg):
                ScreenCaptureService.copyToPasteboard(longImg)
                AppSettings.shared.recordCapture(longImg, label: "滚动长图")
                HUDToast.show(title: "滚动长截图已复制到剪贴板", icon: "scroll.fill", accentColor: StudioTheme.nsAccent, duration: 2.8)
            case .pin(let longImg):
                AppSettings.shared.recordCapture(longImg, label: "长图贴图")
                PinWindowManager.shared.pin(image: longImg)
            case .googleDrive(let longImg):
                self.saveToGoogleDrive(longImg, prefix: "LucidShot_Long")
            case .aiSummary(let longImg):
                AppSettings.shared.recordCapture(longImg, label: "长图 AI 总结")
                AIVisionWindowController.show(
                    image: longImg,
                    initialPrompt: "这是一张滚动长截图，请系统性地提炼其中的核心信息、章节要点和关键结论。",
                    onPin: { img in PinWindowManager.shared.pin(image: img) },
                    onGoogleDrive: { [weak self] img in self?.saveToGoogleDrive(img, prefix: "LucidShot_Long") }
                )
            case .cancel:
                break
            }
        }
    }

    private func handleDetectedBarcode(_ code: DetectedBarcode) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(code.payload, forType: .string)
        if let url = code.url {
            NSWorkspace.shared.open(url)
            HUDToast.show(
                title: "已打开二维码链接并复制",
                subtitle: code.payload,
                icon: "qrcode.viewfinder",
                accentColor: StudioTheme.nsAccent,
                duration: 3.5
            )
        } else {
            HUDToast.show(
                title: "已识别并复制二维码内容",
                subtitle: code.payload,
                icon: "qrcode.viewfinder",
                accentColor: StudioTheme.nsAccent,
                duration: 3.5
            )
        }
    }

    private func openOCR(_ image: NSImage) {
        OCRResultWindowController.show(
            image: image,
            onTranslate: { [weak self] img in self?.openTranslate(img) },
            onAI: { [weak self] img in self?.openAI(img) },
            onPin: { img in PinWindowManager.shared.pin(image: img) },
            onGoogleDrive: { [weak self] img in self?.saveToGoogleDrive(img) }
        )
    }

    private func openTranslate(_ image: NSImage) {
        TranslationWindowController.show(
            image: image,
            onPin: { img in PinWindowManager.shared.pin(image: img) },
            onGoogleDrive: { [weak self] img in self?.saveToGoogleDrive(img, prefix: "LucidShot_Translated") },
            onAI: { [weak self] img in self?.openAI(img) }
        )
    }

    func openBeautify(_ image: NSImage) {
        BeautifyWindowController.show(
            image: image,
            onPin: { img in PinWindowManager.shared.pin(image: img) },
            onGoogleDrive: { [weak self] img in self?.saveToGoogleDrive(img, prefix: "LucidShot_Beauty") },
            onSaveLocal: { [weak self] img in self?.saveToLocal(img) }
        )
    }

    func openAIFromOutside(_ image: NSImage) {
        openAI(image)
    }

    private func openAI(_ image: NSImage) {
        AIVisionWindowController.show(
            image: image,
            onPin: { img in PinWindowManager.shared.pin(image: img) },
            onGoogleDrive: { [weak self] img in self?.saveToGoogleDrive(img) }
        )
    }

    private func saveToGoogleDrive(_ image: NSImage, prefix: String = "LucidShot") {
        do {
            let fileURL = try GoogleDriveService.saveScreenshotToGoogleDrive(image, prefix: prefix)
            AppSettings.shared.recordCapture(image, label: "Google Drive", savedURL: fileURL)
            let willAIName = AppSettings.shared.googleDriveSmartAINaming && AppSettings.shared.isAIConfigured
            let extra = AppSettings.shared.googleDriveCopyToClipboardToo ? "（已同时复制）" : ""
            HUDToast.show(
                title: "已保存到 Google Drive\(extra)",
                subtitle: willAIName ? "\(fileURL.lastPathComponent) · AI 正在生成语义文件名…" : fileURL.lastPathComponent,
                icon: "externaldrive.badge.checkmark",
                accentColor: .systemGreen,
                duration: willAIName ? 3.2 : 4.5,
                actionTitle: "在访达显示",
                onAction: {
                    NSWorkspace.shared.activateFileViewerSelecting([fileURL])
                }
            )

            if willAIName {
                Task { @MainActor in
                    if let renamedURL = await GoogleDriveService.renameWithAISemanticTitle(fileURL: fileURL, image: image) {
                        HUDToast.show(
                            title: "AI 已智能语义归档",
                            subtitle: renamedURL.lastPathComponent,
                            icon: "sparkles",
                            accentColor: .systemGreen,
                            duration: 4.2,
                            actionTitle: "在访达显示",
                            onAction: {
                                NSWorkspace.shared.activateFileViewerSelecting([renamedURL])
                            }
                        )
                    }
                }
            }
        } catch {
            HUDToast.show(
                title: "保存到 Google Drive 失败",
                subtitle: error.localizedDescription,
                icon: "exclamationmark.triangle.fill",
                accentColor: .systemOrange,
                duration: 5.0,
                actionTitle: "打开设置",
                onAction: {
                    SettingsWindowController.show(tab: .googleDrive)
                }
            )
        }
    }

    private func saveToLocal(_ image: NSImage) {
        if let url = GoogleDriveService.saveLocallyWithPanel(image) {
            AppSettings.shared.recordCapture(image, label: "本地保存", savedURL: url)
            HUDToast.show(
                title: "已保存到本地",
                subtitle: url.lastPathComponent,
                icon: "checkmark.circle.fill",
                accentColor: StudioTheme.nsAccent,
                actionTitle: "显示文件",
                onAction: {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }
            )
        }
    }

    // MARK: - Menu Selectors

    @objc private func menuCaptureStandard() { startCapture(intent: .standard) }
    @objc private func menuRecordScreen() { startFullOrLastScreenRecording() }
    @objc private func menuPinClipboard() {
        let pb = NSPasteboard.general
        if let img = NSImage(pasteboard: pb) {
            AppSettings.shared.recordCapture(img, label: "剪贴板贴图")
            PinWindowManager.shared.pin(image: img)
        } else {
            HUDToast.show(title: "剪贴板中暂无图片", subtitle: "先复制任意图片后，再点此处一键置顶", icon: "clipboard", accentColor: .systemOrange, duration: 2.5)
        }
    }
    @objc private func menuOpenGallery() { SettingsWindowController.show(tab: .history) }
    @objc private func menuOpenLatestGif() {
        guard let latest = GifRecorderEngine.latestRecordedGifResult() else {
            HUDToast.show(title: "暂无已录制的 GIF", icon: "record.circle", accentColor: .systemOrange, duration: 2.2)
            return
        }
        GifPreviewWindowController.show(
            result: latest,
            onSaveGoogleDrive: { [weak self] url in
                self?.saveGifToGoogleDrive(url)
            },
            onReRecord: nil
        )
    }
    @objc private func menuDelay3() { startDelayedCapture(seconds: 3) }
    @objc private func menuDelay5() { startDelayedCapture(seconds: 5) }
    @objc private func menuExitClickThrough() { PinWindowManager.shared.exitAllClickThrough() }
    @objc private func menuDockDotsRight() { PinWindowManager.shared.dockAllDotsToRightEdge() }
    @objc private func menuTileAllPins() { PinWindowManager.shared.tileAllPinsCleanly() }
    @objc private func menuCollapseAllPins() { PinWindowManager.shared.collapseAllToDots() }
    @objc private func menuExpandAllPins() { PinWindowManager.shared.expandAllFromDots() }
    @objc private func menuCloseAllPins() { PinWindowManager.shared.closeAllPins() }
    @objc private func menuOpenSettings() { SettingsWindowController.show(tab: .general) }
    @objc private func menuQuit() { NSApp.terminate(nil) }

    @objc private func menuOpenGoogleDriveFolder() {
        guard let dest = GoogleDriveService.resolvedDestinationDirectory() else { return }
        try? FileManager.default.createDirectory(at: dest, withIntermediateDirectories: true)
        NSWorkspace.shared.open(dest)
    }

    // History Actions（按需从磁盘加载原图，常驻零内存占用）
    private func historyImage(for sender: NSMenuItem) -> NSImage? {
        let idx = sender.tag
        let list = HistoryStore.shared.entries
        guard idx >= 0 && idx < list.count else { return nil }
        return HistoryStore.shared.fullImage(for: list[idx])
    }

    @objc private func historyPin(_ sender: NSMenuItem) {
        if let img = historyImage(for: sender) { PinWindowManager.shared.pin(image: img) }
    }
    @objc private func historyBeautify(_ sender: NSMenuItem) {
        if let img = historyImage(for: sender) { openBeautify(img) }
    }
    @objc private func historyOCR(_ sender: NSMenuItem) {
        if let img = historyImage(for: sender) { openOCR(img) }
    }
    @objc private func historyTable(_ sender: NSMenuItem) {
        if let img = historyImage(for: sender) { SmartTableWindowController.show(image: img) }
    }
    @objc private func historyTranslate(_ sender: NSMenuItem) {
        if let img = historyImage(for: sender) { openTranslate(img) }
    }
    @objc private func historyAI(_ sender: NSMenuItem) {
        if let img = historyImage(for: sender) { openAI(img) }
    }
    @objc private func historyDrive(_ sender: NSMenuItem) {
        if let img = historyImage(for: sender) { saveToGoogleDrive(img) }
    }
    @objc private func historyCopy(_ sender: NSMenuItem) {
        if let img = historyImage(for: sender) {
            ScreenCaptureService.copyToPasteboard(img)
            HUDToast.show(title: "已复制历史截图", icon: "doc.on.doc.fill", accentColor: StudioTheme.nsAccent, duration: 2.0)
        }
    }
}
