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
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.3.1"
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
                title: L10n.tr("Welcome to LucidShot"),
                subtitle: L10n.tr("Enable Screen Recording permission, then press {hotkey} anytime to capture", ["hotkey": AppSettings.shared.captureHotKeyDisplay]),
                icon: "camera.viewfinder",
                accentColor: StudioTheme.nsAccent,
                duration: 5.5
            )
        } else {
            let hk = AppSettings.shared.captureHotKeyDisplay
            let driveNote = GoogleDriveService.detectGoogleDriveMount().map { L10n.tr("Connected to Google Drive ({account})", ["account": $0.accountLabel]) } ?? L10n.tr("Smart Snap · Beautify · OCR Search · AI Vision")
            HUDToast.show(
                title: L10n.tr("LucidShot v{version} Ready", ["version": appVersion]),
                subtitle: L10n.tr("Press {hotkey} to capture · {note}", ["hotkey": hk, "note": driveNote]),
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
            btn.toolTip = L10n.tr("LucidShot · Smart Capture / Pin / Scroll / OCR / Translate / AI Vision / Auto-Zoom Recording")
        }

        statusMenu.delegate = self
        statusItem.menu = statusMenu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        statusItem.button?.toolTip = L10n.tr("LucidShot · Smart Capture / Pin / Scroll / OCR / Translate / AI Vision / Auto-Zoom Recording")

        let header = NSMenuItem(title: L10n.tr("LucidShot v{version} Visual Capture Studio", ["version": appVersion]), action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        menu.addItem(.separator())

        let hkLabel = AppSettings.shared.captureHotKeyDisplay.replacingOccurrences(of: " ", with: "")
        addMenuItem(L10n.tr("Start Capture"), shortcut: hkLabel, symbol: "crop", action: #selector(menuCaptureStandard))
        addMenuItem(L10n.tr("Auto-Zoom Screen Recording (MP4)"), shortcut: "⌥⇧R", symbol: "video.fill", action: #selector(menuRecordScreen))
        addMenuItem(L10n.tr("Pin Clipboard Image"), shortcut: "", symbol: "pin.fill", action: #selector(menuPinClipboard))

        // 延时截图二级菜单
        let delayItem = NSMenuItem(title: L10n.tr("Delayed Capture"), action: nil, keyEquivalent: "")
        delayItem.image = NSImage(systemSymbolName: "timer", accessibilityDescription: L10n.tr("Delayed Capture"))
        let delaySub = NSMenu()
        let d3 = NSMenuItem(title: L10n.tr("Capture in 3s (great for menus & tooltips)"), action: #selector(menuDelay3), keyEquivalent: "")
        d3.target = self
        let d5 = NSMenuItem(title: L10n.tr("Capture in 5s"), action: #selector(menuDelay5), keyEquivalent: "")
        d5.target = self
        delaySub.addItem(d3)
        delaySub.addItem(d5)
        delayItem.submenu = delaySub
        menu.addItem(delayItem)

        let galleryCount = HistoryStore.shared.entries.count
        let galleryLabel = galleryCount > 0 ? L10n.tr("Screenshot History & Search ({count})", ["count": "\(galleryCount)"]) : L10n.tr("Screenshot History & Search")
        addMenuItem(galleryLabel, shortcut: "", symbol: "photo.on.rectangle.angled", action: #selector(menuOpenGallery))
        if GifRecorderEngine.latestRecordedGifResult() != nil {
            addMenuItem(L10n.tr("Open Latest Recorded GIF"), shortcut: "", symbol: "record.circle", action: #selector(menuOpenLatestGif))
        }

        menu.addItem(.separator())

        // 置顶贴图管理（鼠标穿透恢复 / 右侧小点停靠 / 一键整齐平铺 / 展开 / 关闭）
        let pinMgr = PinWindowManager.shared
        if pinMgr.pinCount > 0 {
            if pinMgr.hasClickThroughPins {
                addMenuItem(L10n.tr("Exit All Click-Through Pins"), shortcut: "⌥⇧X", symbol: "hand.point.up.left.fill", action: #selector(menuExitClickThrough))
            }
            addMenuItem(L10n.tr("Dock Collapsed Dots to Right Edge ({count})", ["count": "\(pinMgr.pinCount)"]), shortcut: "", symbol: "sidebar.right", action: #selector(menuDockDotsRight))
            if pinMgr.pinCount >= 2 {
                addMenuItem(L10n.tr("Auto-Tile Expanded Pins"), shortcut: "", symbol: "rectangle.grid.2x2", action: #selector(menuTileAllPins))
            }
            if pinMgr.hasCollapsedDots {
                addMenuItem(L10n.tr("Expand All Collapsed Dots"), shortcut: "", symbol: "arrow.up.left.and.arrow.down.right", action: #selector(menuExpandAllPins))
            }
            addMenuItem(L10n.tr("Close All Pinned Windows"), shortcut: "", symbol: "pin.slash", action: #selector(menuCloseAllPins))
            menu.addItem(.separator())
        }

        // 最近截图历史子菜单（直接读取持久化 HistoryStore，常驻零额外内存）
        let history = HistoryStore.shared.entries
        if !history.isEmpty {
            let historyItem = NSMenuItem(title: L10n.tr("Recent Captures ({count})", ["count": "\(min(10, history.count))"]), action: nil, keyEquivalent: "")
            historyItem.image = NSImage(systemSymbolName: "clock.arrow.circlepath", accessibilityDescription: nil)
            let sub = NSMenu()
            for (idx, record) in history.prefix(10).enumerated() {
                let title = "\(record.formattedTimeOnly) · \(record.sourceLabel)"
                let entry = NSMenuItem(title: title, action: nil, keyEquivalent: "")
                let itemActions = NSMenu()
                itemActions.addItem(makeHistoryAction(L10n.tr("Pin"), tag: idx, selector: #selector(historyPin(_:))))
                itemActions.addItem(makeHistoryAction(L10n.tr("Beautify Screenshot"), tag: idx, selector: #selector(historyBeautify(_:))))
                itemActions.addItem(makeHistoryAction(L10n.tr("Auto-Redact Sensitive Info"), tag: idx, selector: #selector(historyRedact(_:))))
                itemActions.addItem(makeHistoryAction(L10n.tr("OCR Text & QR Scan"), tag: idx, selector: #selector(historyOCR(_:))))
                itemActions.addItem(makeHistoryAction(L10n.tr("Extract Table (Excel / CSV)"), tag: idx, selector: #selector(historyTable(_:))))
                itemActions.addItem(makeHistoryAction(L10n.tr("Translate Image"), tag: idx, selector: #selector(historyTranslate(_:))))
                itemActions.addItem(makeHistoryAction(L10n.tr("AI Vision Q&A"), tag: idx, selector: #selector(historyAI(_:))))
                itemActions.addItem(makeHistoryAction(L10n.tr("Save to Google Drive"), tag: idx, selector: #selector(historyDrive(_:))))
                itemActions.addItem(makeHistoryAction(L10n.tr("Copy Image"), tag: idx, selector: #selector(historyCopy(_:))))
                entry.submenu = itemActions
                sub.addItem(entry)
            }
            historyItem.submenu = sub
            menu.addItem(historyItem)
        }

        // Google Drive 快捷入口
        if let dest = GoogleDriveService.resolvedDestinationDirectory() {
            let driveItem = NSMenuItem(title: L10n.tr("Open Google Drive Captures Folder"), action: #selector(menuOpenGoogleDriveFolder), keyEquivalent: "")
            driveItem.target = self
            driveItem.image = NSImage(systemSymbolName: "folder.badge.person.crop", accessibilityDescription: nil)
            driveItem.toolTip = dest.path
            menu.addItem(driveItem)
        }

        // Language quick switcher submenu
        let langItem = NSMenuItem(title: "\(L10n.tr("Language")) (\(AppSettings.shared.appLanguage.nativeName))", action: nil, keyEquivalent: "")
        langItem.image = NSImage(systemSymbolName: "globe", accessibilityDescription: L10n.tr("Language"))
        let langSub = NSMenu()
        for lang in AppLanguage.allCases {
            let item = NSMenuItem(title: lang.nativeName, action: #selector(menuSelectLanguage(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = lang.rawValue
            item.state = (lang == AppSettings.shared.appLanguage) ? .on : .off
            langSub.addItem(item)
        }
        langItem.submenu = langSub
        menu.addItem(langItem)

        menu.addItem(.separator())
        addMenuItem(L10n.tr("Check for Updates…"), shortcut: "", symbol: "arrow.triangle.2.circlepath", action: #selector(menuCheckForUpdates))
        addMenuItem(L10n.tr("Preferences & Permissions…"), shortcut: "⌘,", symbol: "gearshape", action: #selector(menuOpenSettings))
        addMenuItem(L10n.tr("Quit LucidShot"), shortcut: "⌘Q", symbol: "power", action: #selector(menuQuit))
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
        let conflicts = HotKeyManager.shared.registerFromSettings { [weak self] action in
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
        if !conflicts.isEmpty {
            let keys = conflicts.joined(separator: ", ")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                HUDToast.show(
                    title: L10n.tr("Shortcut Conflict Detected"),
                    subtitle: L10n.tr("{keys} is already used by another app. Rebind it in Settings → General.", ["keys": keys]),
                    icon: "exclamationmark.triangle.fill",
                    accentColor: NSColor.systemOrange,
                    duration: 5.0
                )
            }
        }
    }

    private func setupPinCallbacks() {
        PinWindowManager.shared.callbacks = PinActionCallbacks(
            onBeautify: { [weak self] img in self?.openBeautify(img) },
            onRedact: { [weak self] img in self?.openRedact(img) },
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
                AppSettings.shared.recordCapture(img, label: L10n.tr("Copied"))
                HUDToast.show(title: L10n.tr("Screenshot Copied to Clipboard"), icon: "checkmark.circle.fill", accentColor: StudioTheme.nsAccent, duration: 2.2)

            case .pin(let img, let rect):
                AppSettings.shared.recordCapture(img, label: L10n.tr("Pin"))
                PinWindowManager.shared.pin(image: img, at: rect)

            case .beautify(let img):
                AppSettings.shared.recordCapture(img, label: L10n.tr("Beautify"))
                self.openBeautify(img)

            case .redact(let img):
                AppSettings.shared.recordCapture(img, label: L10n.tr("Redact"))
                self.openRedact(img)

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
                AppSettings.shared.recordCapture(img, label: L10n.tr("OCR Text"))
                self.openOCR(img)

            case .table(let img):
                AppSettings.shared.recordCapture(img, label: L10n.tr("Extract Table"))
                SmartTableWindowController.show(image: img)

            case .translate(let img):
                AppSettings.shared.recordCapture(img, label: L10n.tr("Translate Image"))
                self.openTranslate(img)

            case .aiVision(let img):
                AppSettings.shared.recordCapture(img, label: L10n.tr("AI Vision"))
                self.openAI(img)

            case .googleDrive(let img):
                self.saveToGoogleDrive(img)

            case .saveLocal(let img):
                self.saveToLocal(img)

            case .barcodeDetected(let code):
                self.handleDetectedBarcode(code)

            case .colorPicked(let hex):
                HUDToast.show(title: L10n.tr("Copied HEX {hex}", ["hex": hex]), icon: "eyedropper.halffull", accentColor: StudioTheme.nsAccent, duration: 2.2)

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
                title: L10n.tr("Recording Saved to Google Drive"),
                subtitle: destURL.lastPathComponent,
                icon: "externaldrive.badge.checkmark",
                accentColor: .systemGreen,
                duration: 4.5,
                actionTitle: L10n.tr("Show in Finder"),
                onAction: {
                    NSWorkspace.shared.activateFileViewerSelecting([destURL])
                }
            )
        } catch {
            HUDToast.show(
                title: L10n.tr("Failed to Save Recording to Google Drive"),
                subtitle: error.localizedDescription,
                icon: "exclamationmark.triangle.fill",
                accentColor: .systemOrange,
                duration: 5.0,
                actionTitle: L10n.tr("Open Settings"),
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
                title: L10n.tr("GIF Saved to Google Drive"),
                subtitle: destURL.lastPathComponent,
                icon: "externaldrive.badge.checkmark",
                accentColor: .systemGreen,
                duration: 4.5,
                actionTitle: L10n.tr("Show in Finder"),
                onAction: {
                    NSWorkspace.shared.activateFileViewerSelecting([destURL])
                }
            )
        } catch {
            HUDToast.show(
                title: L10n.tr("Failed to Save GIF to Google Drive"),
                subtitle: error.localizedDescription,
                icon: "exclamationmark.triangle.fill",
                accentColor: .systemOrange,
                duration: 5.0,
                actionTitle: L10n.tr("Open Settings"),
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
                AppSettings.shared.recordCapture(longImg, label: L10n.tr("Scroll"))
                HUDToast.show(title: L10n.tr("Scrolling Screenshot Copied"), icon: "scroll.fill", accentColor: StudioTheme.nsAccent, duration: 2.8)
            case .pin(let longImg):
                AppSettings.shared.recordCapture(longImg, label: L10n.tr("Scroll Pin"))
                PinWindowManager.shared.pin(image: longImg)
            case .googleDrive(let longImg):
                self.saveToGoogleDrive(longImg, prefix: "LucidShot_Long")
            case .aiSummary(let longImg):
                AppSettings.shared.recordCapture(longImg, label: L10n.tr("Scroll AI Summary"))
                AIVisionWindowController.show(
                    image: longImg,
                    initialPrompt: L10n.tr("This is a scrolling long screenshot. Systematically summarize its main sections, key points, and conclusions."),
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
                title: L10n.tr("Opened & Copied QR Link"),
                subtitle: code.payload,
                icon: "qrcode.viewfinder",
                accentColor: StudioTheme.nsAccent,
                duration: 3.5
            )
        } else {
            HUDToast.show(
                title: L10n.tr("QR Code Detected & Copied"),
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

    func openRedact(_ image: NSImage) {
        PrivacyRedactWindowController.show(
            image: image,
            onPin: { img in PinWindowManager.shared.pin(image: img) },
            onBeautify: { [weak self] img in self?.openBeautify(img) },
            onGoogleDrive: { [weak self] img in self?.saveToGoogleDrive(img, prefix: "LucidShot_Redacted") },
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
            let extra = AppSettings.shared.googleDriveCopyToClipboardToo ? L10n.tr(" (Also Copied)") : ""
            HUDToast.show(
                title: L10n.tr("Saved to Google Drive{extra}", ["extra": extra]),
                subtitle: willAIName ? L10n.tr("{file} · Generating AI semantic filename…", ["file": fileURL.lastPathComponent]) : fileURL.lastPathComponent,
                icon: "externaldrive.badge.checkmark",
                accentColor: .systemGreen,
                duration: willAIName ? 3.2 : 4.5,
                actionTitle: L10n.tr("Show in Finder"),
                onAction: {
                    NSWorkspace.shared.activateFileViewerSelecting([fileURL])
                }
            )

            if willAIName {
                Task { @MainActor in
                    if let renamedURL = await GoogleDriveService.renameWithAISemanticTitle(fileURL: fileURL, image: image) {
                        HUDToast.show(
                            title: L10n.tr("AI Semantic Archive Complete"),
                            subtitle: renamedURL.lastPathComponent,
                            icon: "sparkles",
                            accentColor: .systemGreen,
                            duration: 4.2,
                            actionTitle: L10n.tr("Show in Finder"),
                            onAction: {
                                NSWorkspace.shared.activateFileViewerSelecting([renamedURL])
                            }
                        )
                    }
                }
            }
        } catch {
            HUDToast.show(
                title: L10n.tr("Failed to Save to Google Drive"),
                subtitle: error.localizedDescription,
                icon: "exclamationmark.triangle.fill",
                accentColor: .systemOrange,
                duration: 5.0,
                actionTitle: L10n.tr("Open Settings"),
                onAction: {
                    SettingsWindowController.show(tab: .googleDrive)
                }
            )
        }
    }

    private func saveToLocal(_ image: NSImage) {
        if let url = GoogleDriveService.saveLocallyWithPanel(image) {
            AppSettings.shared.recordCapture(image, label: L10n.tr("Save Local"), savedURL: url)
            HUDToast.show(
                title: L10n.tr("Saved Locally"),
                subtitle: url.lastPathComponent,
                icon: "checkmark.circle.fill",
                accentColor: StudioTheme.nsAccent,
                actionTitle: L10n.tr("Reveal File"),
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
            AppSettings.shared.recordCapture(img, label: L10n.tr("Clipboard Pin"))
            PinWindowManager.shared.pin(image: img)
        } else {
            HUDToast.show(title: L10n.tr("No Image in Clipboard"), subtitle: L10n.tr("Copy any image first, then click here to pin it on screen"), icon: "clipboard", accentColor: .systemOrange, duration: 2.5)
        }
    }
    @objc private func menuOpenGallery() { SettingsWindowController.show(tab: .history) }
    @objc private func menuOpenLatestGif() {
        guard let latest = GifRecorderEngine.latestRecordedGifResult() else {
            HUDToast.show(title: L10n.tr("No Recorded GIF Yet"), icon: "record.circle", accentColor: .systemOrange, duration: 2.2)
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
    @objc private func menuCheckForUpdates() {
        let current = appVersion
        Task { @MainActor in
            do {
                let info = try await UpdateCheckerCore.checkLatest(currentVersion: current)
                if info.isUpdateAvailable {
                    HUDToast.show(
                        title: L10n.tr("New Version Available: v{version}", ["version": info.latestVersion]),
                        subtitle: L10n.tr("You are running v{current}. Click to open the release page.", ["current": info.currentVersion]),
                        icon: "arrow.down.circle.fill",
                        accentColor: StudioTheme.nsAccent,
                        duration: 7.0,
                        actionTitle: L10n.tr("Download Release"),
                        onAction: { NSWorkspace.shared.open(info.releaseURL) }
                    )
                } else {
                    HUDToast.show(
                        title: L10n.tr("You're Up to Date"),
                        subtitle: L10n.tr("LucidShot v{version} is the latest release.", ["version": info.currentVersion]),
                        icon: "checkmark.circle.fill",
                        accentColor: .systemGreen,
                        duration: 3.2
                    )
                }
            } catch {
                HUDToast.show(
                    title: L10n.tr("Update Check Failed"),
                    subtitle: error.localizedDescription,
                    icon: "exclamationmark.triangle.fill",
                    accentColor: .systemOrange,
                    duration: 4.0
                )
            }
        }
    }
    @objc private func menuOpenSettings() { SettingsWindowController.show(tab: .general) }
    @objc private func menuQuit() { NSApp.terminate(nil) }

    @objc private func menuSelectLanguage(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let lang = AppLanguage(rawValue: raw) else { return }
        AppSettings.shared.appLanguage = lang
    }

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
    @objc private func historyRedact(_ sender: NSMenuItem) {
        if let img = historyImage(for: sender) { openRedact(img) }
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
            HUDToast.show(title: L10n.tr("History Screenshot Copied"), icon: "doc.on.doc.fill", accentColor: StudioTheme.nsAccent, duration: 2.0)
        }
    }
}
