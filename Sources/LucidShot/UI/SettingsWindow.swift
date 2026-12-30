import Foundation
import AppKit
import SwiftUI
import ServiceManagement
import UniformTypeIdentifiers
import LucidShotCore

enum SettingsTab: Int, CaseIterable, Identifiable {
    case history = 0
    case general = 1
    case ai = 2
    case googleDrive = 3
    case permissions = 4

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .history:     return L10n.tr("History")
        case .general:     return L10n.tr("General")
        case .ai:          return L10n.tr("AI Models")
        case .googleDrive: return "Google Drive"
        case .permissions: return L10n.tr("Permissions")
        }
    }

    var icon: String {
        switch self {
        case .history:     return "photo.on.rectangle.angled"
        case .general:     return "slider.horizontal.3"
        case .ai:          return "sparkles"
        case .googleDrive: return "externaldrive.badge.icloud"
        case .permissions: return "lock.shield"
        }
    }
}

@MainActor
final class SettingsWindowState: ObservableObject {
    static let shared = SettingsWindowState()

    @Published var selectedTab: SettingsTab = .history
    @Published var historySearchQuery: String = ""
    @Published var launchAtLogin: Bool = (SMAppService.mainApp.status == .enabled)
    @Published var loginStatusNote: String = ""

    @Published var isTestingAI: Bool = false
    @Published var aiTestResult: String? = nil
    @Published var aiTestSucceeded: Bool = false

    @Published var isCheckingUpdate: Bool = false
    @Published var updateStatusMessage: String? = nil
    @Published var availableUpdateURL: URL? = nil

    @Published var isRecordingHotKey: Bool = false
    @Published var hotKeyNotice: String = ""
    private var hotKeyMonitor: Any?

    func beginHotKeyRecording() {
        stopHotKeyRecording()
        isRecordingHotKey = true
        hotKeyNotice = L10n.tr("Press new shortcut (include ⌘ / ⌥ / ⌃), or Esc to cancel")

        hotKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return event }
            if event.keyCode == 53 { // Esc 取消录制
                Task { @MainActor in self.stopHotKeyRecording() }
                return nil
            }
            let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
            let carbonMods = HotKeyFormatter.carbonModifiers(from: flags)
            // 至少包含 Command / Option / Control 之一，防止单键冲突正常打字
            let hasPrimaryMod = flags.contains(.command) || flags.contains(.option) || flags.contains(.control)
            guard hasPrimaryMod else {
                Task { @MainActor in
                    self.hotKeyNotice = L10n.tr("Please include a modifier key (⌘ / ⌥ / ⌃)")
                }
                return nil
            }
            let code = UInt32(event.keyCode)
            Task { @MainActor in
                let ok = AppSettings.shared.updateCaptureHotKey(keyCode: code, modifiers: carbonMods)
                self.stopHotKeyRecording()
                self.hotKeyNotice = ok
                    ? L10n.tr("Shortcut updated to {hotkey}", ["hotkey": AppSettings.shared.captureHotKeyDisplay])
                    : L10n.tr("This shortcut may be reserved by macOS — try another combination")
            }
            return nil
        }
    }

    func stopHotKeyRecording() {
        isRecordingHotKey = false
        if let monitor = hotKeyMonitor {
            NSEvent.removeMonitor(monitor)
            hotKeyMonitor = nil
        }
    }

    func refreshLoginStatus() {
        launchAtLogin = (SMAppService.mainApp.status == .enabled)
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
                loginStatusNote = L10n.tr("Launch at Login Enabled")
            } else {
                try SMAppService.mainApp.unregister()
                loginStatusNote = L10n.tr("Launch at Login Disabled")
            }
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        } catch {
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
            loginStatusNote = L10n.tr("Failed to update setting: {message}", ["message": error.localizedDescription])
        }
    }

    func checkForUpdates() {
        guard !isCheckingUpdate else { return }
        isCheckingUpdate = true
        updateStatusMessage = nil
        availableUpdateURL = nil
        let current = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.2.0"
        Task {
            do {
                let info = try await UpdateCheckerCore.checkLatest(currentVersion: current)
                if info.isUpdateAvailable {
                    self.updateStatusMessage = L10n.tr("New Version Available: v{version}", ["version": info.latestVersion])
                    self.availableUpdateURL = info.releaseURL
                } else {
                    self.updateStatusMessage = L10n.tr("LucidShot v{version} is the latest release.", ["version": info.currentVersion])
                }
                self.isCheckingUpdate = false
            } catch {
                self.updateStatusMessage = L10n.tr("Update Check Failed") + ": \(error.localizedDescription)"
                self.isCheckingUpdate = false
            }
        }
    }

    func runAIConnectionTest() {
        guard !isTestingAI else { return }
        isTestingAI = true
        aiTestResult = nil
        Task {
            do {
                let msg = try await AIVisionService.testConnection()
                self.aiTestSucceeded = true
                self.aiTestResult = msg
                self.isTestingAI = false
            } catch {
                self.aiTestSucceeded = false
                self.aiTestResult = error.localizedDescription
                self.isTestingAI = false
            }
        }
    }
}

@MainActor
final class SettingsWindowController {
    private static var window: NSWindow?

    static var isOpen: Bool {
        window != nil
    }

    static func show(tab: SettingsTab? = nil) {
        PermissionManager.shared.refresh()
        if let tab = tab {
            SettingsWindowState.shared.selectedTab = tab
        }
        if let existing = window {
            NSApp.activate(ignoringOtherApps: true)
            existing.makeKeyAndOrderFront(nil)
            return
        }

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 840, height: 580),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        win.title = "LucidShot"
        win.titleVisibility = .hidden
        win.minSize = NSSize(width: 760, height: 520)
        StudioWindowChrome.apply(to: win, floating: false)
        win.center()
        win.contentViewController = NSHostingController(rootView: SettingsRootView())

        window = win
        WindowLifecycleRegistry.shared.register(win) {
            SettingsWindowState.shared.stopHotKeyRecording()
            SettingsWindowController.window = nil
            HistoryStore.shared.purgeThumbnailMemoryCache()
        }

        NSApp.activate(ignoringOtherApps: true)
        win.makeKeyAndOrderFront(nil)
    }
}

// MARK: - Two-Column Obsidian Optical Studio Layout

struct SettingsRootView: View {
    @ObservedObject private var settings = AppSettings.shared
    @ObservedObject private var perms = PermissionManager.shared
    @ObservedObject private var winState = SettingsWindowState.shared
    @ObservedObject private var historyStore = HistoryStore.shared
    @ObservedObject private var stickerLib = StickerLibrary.shared

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle()
                .fill(StudioTheme.divider)
                .frame(width: 1)
            detailPane
        }
        .frame(minWidth: 760, minHeight: 520)
        .background(StudioTheme.canvasBG)
        .ignoresSafeArea(.container, edges: .top)
        .environment(\.layoutDirection, settings.appLanguage.isRightToLeft ? .rightToLeft : .leftToRight)
        .onAppear {
            winState.refreshLoginStatus()
            perms.refresh()
        }
    }

    // MARK: - Left Sidebar

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 品牌抬头区（避开红绿灯留出呼吸感）
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(StudioTheme.accent)
                        .frame(width: 28, height: 28)
                    Image(systemName: "viewfinder")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("LucidShot")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(StudioTheme.inkPrimary)
                    Text(L10n.tr("macOS Visual Capture Studio"))
                        .font(.system(size: 11))
                        .foregroundStyle(StudioTheme.inkMuted)
                }
            }
            .padding(.top, 38)
            .padding(.horizontal, 16)
            .padding(.bottom, 18)

            // 唯一主行动入口：开始截图 + 紧凑延时选项
            VStack(spacing: 6) {
                Button {
                    triggerCapture(delaySeconds: 0)
                } label: {
                    HStack {
                        Image(systemName: "crop")
                            .font(.system(size: 13, weight: .semibold))
                        Text(L10n.tr("Start Capture"))
                            .font(StudioTheme.fontBodyMedium)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Spacer()
                        Text(settings.captureHotKeyDisplay)
                            .font(StudioTheme.fontMonoCaption)
                            .fixedSize()
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 4))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(StudioTheme.accent, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
                .buttonStyle(.plain)

                HStack(spacing: 6) {
                    Button(L10n.tr("3s Delay")) { triggerCapture(delaySeconds: 3) }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                        .frame(maxWidth: .infinity)
                    Button(L10n.tr("5s Delay")) { triggerCapture(delaySeconds: 5) }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 18)

            // 导航菜单
            VStack(spacing: 3) {
                ForEach(SettingsTab.allCases) { tab in
                    sidebarNavRow(tab)
                }
            }
            .padding(.horizontal, 10)

            Spacer()

            Rectangle()
                .fill(StudioTheme.divider)
                .frame(height: 1)
                .padding(.horizontal, 14)

            HStack {
                let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
                Text("v\(appVersion) · \(settings.appearanceMode.displayName)")
                    .font(.system(size: 11))
                    .foregroundStyle(StudioTheme.inkMuted)
                    .lineLimit(1)
                Spacer()
                Circle()
                    .fill(perms.hasScreenRecording ? StudioTheme.success : StudioTheme.warning)
                    .frame(width: 7, height: 7)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .frame(width: 224)
        .background(
            ZStack {
                LightFrostBackdrop(cornerRadius: 0, material: .sidebar, blendingMode: .withinWindow)
                StudioTheme.sidebarBG.opacity(0.68)
            }
        )
    }

    private func sidebarNavRow(_ tab: SettingsTab) -> some View {
        let selected = (winState.selectedTab == tab)
        let needsAttention = (tab == .permissions && !perms.hasScreenRecording)

        return Button {
            winState.selectedTab = tab
        } label: {
            HStack(spacing: 9) {
                Image(systemName: tab.icon)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(selected ? StudioTheme.accent : StudioTheme.inkSecondary)
                    .frame(width: 18)
                Text(tab.title)
                    .font(StudioTheme.fontBodyMedium)
                    .foregroundStyle(selected ? StudioTheme.inkPrimary : StudioTheme.inkSecondary)
                Spacer()
                if tab == .history && !historyStore.entries.isEmpty {
                    Text("\(historyStore.entries.count)")
                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(StudioTheme.inkMuted)
                }
                if needsAttention {
                    Circle()
                        .fill(StudioTheme.warning)
                        .frame(width: 7, height: 7)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(selected ? StudioTheme.surfaceElevated : .clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Right Detail Pane

    private var detailPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                switch winState.selectedTab {
                case .history:
                    historyGalleryView
                case .general:
                    generalView
                case .ai:
                    aiView
                case .googleDrive:
                    googleDriveView
                case .permissions:
                    permissionsView
                }
            }
            .padding(.top, 34)
            .padding(.horizontal, 26)
            .padding(.bottom, 26)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(StudioTheme.canvasBG)
    }

    // MARK: - Tab 0: 可视化历史截图画廊（持久化最近 100 张 + 离线 OCR 全文搜图）

    private var historyGalleryView: some View {
        let filtered = historyStore.filteredEntries(query: winState.historySearchQuery)

        return VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .bottom) {
                StudioSectionHeader(
                    title: L10n.tr("Screenshot History"),
                    subtitle: L10n.tr("Keeps your latest 100 captures locally with offline OCR indexing for instant full-text search.")
                )
                Spacer()
                if !historyStore.entries.isEmpty {
                    Button(L10n.tr("Clear History")) {
                        historyStore.clearAll()
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                }
            }

            // 搜索框
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13))
                    .foregroundStyle(StudioTheme.inkMuted)
                TextField(L10n.tr("Search OCR text, error messages, or labels…"), text: $winState.historySearchQuery)
                    .textFieldStyle(.plain)
                    .font(StudioTheme.fontBody)
                    .foregroundStyle(StudioTheme.inkPrimary)
                if !winState.historySearchQuery.isEmpty {
                    Button {
                        winState.historySearchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(StudioTheme.inkMuted)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(StudioTheme.borderStrong, lineWidth: 1))

            if filtered.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: winState.historySearchQuery.isEmpty ? "photo.on.rectangle.angled" : "doc.text.magnifyingglass")
                        .font(.system(size: 30, weight: .light))
                        .foregroundStyle(StudioTheme.inkMuted)
                    Text(winState.historySearchQuery.isEmpty ? L10n.tr("No Captures Yet") : L10n.tr("No captures matching \"{query}\"", ["query": winState.historySearchQuery]))
                        .font(StudioTheme.fontBodyMedium)
                        .foregroundStyle(StudioTheme.inkSecondary)
                    Text(winState.historySearchQuery.isEmpty ? L10n.tr("Press {hotkey} to capture — all screenshots are archived and OCR-indexed automatically", ["hotkey": settings.captureHotKeyDisplay]) : L10n.tr("Try shorter keywords, or clear search to view all captures"))
                        .font(StudioTheme.fontCaption)
                        .foregroundStyle(StudioTheme.inkMuted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 72)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 14)], spacing: 14) {
                    ForEach(filtered) { entry in
                        historyCard(entry)
                    }
                }
            }
        }
    }

    private func historyCard(_ entry: PersistedHistoryEntry) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                StudioTheme.surfaceWell
                if let thumb = historyStore.thumbnail(for: entry) {
                    Image(nsImage: thumb)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: .infinity, maxHeight: 130)
                        .padding(6)
                }
            }
            .frame(height: 136)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            HStack {
                Text(entry.sourceLabel)
                    .font(StudioTheme.fontCaptionMedium)
                    .foregroundStyle(StudioTheme.inkPrimary)
                    .lineLimit(1)
                Spacer()
                Text("\(entry.formattedDateTime) · \(entry.pixelWidth)×\(entry.pixelHeight)")
                    .font(.system(size: 10.5).monospacedDigit())
                    .foregroundStyle(StudioTheme.inkMuted)
            }

            if !entry.ocrText.isEmpty {
                Text(entry.ocrText.replacingOccurrences(of: "\n", with: " "))
                    .font(.system(size: 11))
                    .foregroundStyle(StudioTheme.inkSecondary)
                    .lineLimit(2)
            } else {
                Text(entry.ocrIndexed ? L10n.tr("No Text Image") : L10n.tr("Indexing OCR text offline…"))
                    .font(.system(size: 11))
                    .foregroundStyle(StudioTheme.inkMuted)
                    .lineLimit(1)
            }

            HStack(spacing: 5) {
                historyMiniBtn(L10n.tr("Pin"), symbol: "pin.fill") {
                    if let img = historyStore.fullImage(for: entry) { PinWindowManager.shared.pin(image: img) }
                }
                historyMiniBtn(L10n.tr("Beautify"), symbol: "wand.and.stars") {
                    if let img = historyStore.fullImage(for: entry), let del = NSApp.delegate as? AppDelegate {
                        del.openBeautify(img)
                    }
                }
                historyMiniBtn(L10n.tr("Copy"), symbol: "doc.on.doc") {
                    if let img = historyStore.fullImage(for: entry) {
                        ScreenCaptureService.copyToPasteboard(img)
                        HUDToast.show(title: L10n.tr("History Screenshot Copied"), icon: "doc.on.doc.fill", accentColor: StudioTheme.nsAccent, duration: 2.0)
                    }
                }
                historyMiniBtn("AI", symbol: "sparkles") {
                    if let img = historyStore.fullImage(for: entry), let del = NSApp.delegate as? AppDelegate {
                        del.openAIFromOutside(img)
                    }
                }
                Spacer()
                Button {
                    historyStore.delete(id: entry.id)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11))
                        .foregroundStyle(StudioTheme.inkMuted)
                }
                .buttonStyle(.plain)
                .help(L10n.tr("Delete Entry"))
            }
        }
        .padding(10)
        .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
    }

    private func historyMiniBtn(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 3) {
                Image(systemName: symbol)
                    .font(.system(size: 10))
                Text(title)
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundStyle(StudioTheme.inkPrimary)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Tab 1: 通用与外观

    private var generalView: some View {
        VStack(alignment: .leading, spacing: 22) {
            StudioSectionHeader(
                title: L10n.tr("General & Pin Experience"),
                subtitle: L10n.tr("Remember just one global shortcut ({hotkey}), then press a single key or click the toolbar after selecting a region.", ["hotkey": settings.captureHotKeyDisplay])
            )

            // 自定义全局快捷键录制 + 核心单键速查
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.tr("Global Capture Shortcut"))
                            .font(StudioTheme.fontBodyMedium)
                            .foregroundStyle(StudioTheme.inkPrimary)
                        Text(winState.hotKeyNotice.isEmpty ? L10n.tr("Click the shortcut button on the right to record a custom hotkey") : winState.hotKeyNotice)
                            .font(StudioTheme.fontCaption)
                            .foregroundStyle(winState.isRecordingHotKey ? StudioTheme.accent : StudioTheme.inkSecondary)
                    }
                    Spacer()
                    Button {
                        if winState.isRecordingHotKey {
                            winState.stopHotKeyRecording()
                        } else {
                            winState.beginHotKeyRecording()
                        }
                    } label: {
                        Text(winState.isRecordingHotKey ? L10n.tr("Press keys…") : settings.captureHotKeyDisplay)
                            .font(StudioTheme.fontMonoCaption)
                            .foregroundStyle(winState.isRecordingHotKey ? .white : StudioTheme.inkPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 7)
                                    .fill(winState.isRecordingHotKey ? StudioTheme.accent : StudioTheme.surfaceWell)
                                    .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(winState.isRecordingHotKey ? StudioTheme.accent : StudioTheme.borderStrong, lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)

                    if settings.captureHotKeyCode != 0 || settings.captureHotKeyModifiers != 2048 {
                        Button(L10n.tr("Reset")) {
                            winState.stopHotKeyRecording()
                            settings.resetCaptureHotKey()
                            winState.hotKeyNotice = L10n.tr("Reset to Default ⌥ A")
                        }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

                rowDivider
                shortcutRow(label: L10n.tr("Post-Selection Action Keys"), detail: L10n.tr("Circle / Pin / Beautify / Redact / Scroll / GIF / Record / OCR / Table / Translate / AI / Drive"), key: "X · P · U · Z · W · I · Y · O · E · L · A · G")
                rowDivider
                shortcutRow(label: L10n.tr("Global Auto-Zoom Recording"), detail: L10n.tr("Start HD MP4 auto-zoom recording immediately (with optional TTS voiceover)"), key: "⌥⇧R")
                rowDivider
                shortcutRow(label: L10n.tr("Annotation & Sticker Keys"), detail: L10n.tr("Select / Rect / Circle / 5 Arrows / Brush / Highlighter / Steps / Text / 170+ Stickers / Mosaic / Blur"), key: "D · R · C · V · B · H · N · T · K · M · F")
                rowDivider
                shortcutRow(label: L10n.tr("Pin & Region Extras"), detail: L10n.tr("Press Q to reuse last region · Scroll to pick depth · Press M to dock dot / X click-through"), key: L10n.tr("Tile & Edge-Dock Supported"))
            }
            .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))

            VStack(alignment: .leading, spacing: 14) {
                Text(L10n.tr("Appearance & Preferences"))
                    .font(StudioTheme.fontBodyMedium)
                    .foregroundStyle(StudioTheme.inkSecondary)

                VStack(spacing: 0) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.tr("Interface Language"))
                                .font(StudioTheme.fontBodyMedium)
                                .foregroundStyle(StudioTheme.inkPrimary)
                            Text(L10n.tr("Choose display language (applies immediately)"))
                                .font(StudioTheme.fontCaption)
                                .foregroundStyle(StudioTheme.inkSecondary)
                        }
                        Spacer(minLength: 12)
                        Picker("", selection: $settings.appLanguage) {
                            ForEach(AppLanguage.allCases) { lang in
                                Text(lang.nativeName).tag(lang)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(width: 170)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)

                    rowDivider

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.tr("Appearance Theme"))
                                .font(StudioTheme.fontBodyMedium)
                                .foregroundStyle(StudioTheme.inkPrimary)
                            Text(L10n.tr("Choose Light Frost, Obsidian Dark, or follow system appearance"))
                                .font(StudioTheme.fontCaption)
                                .foregroundStyle(StudioTheme.inkSecondary)
                        }
                        Spacer(minLength: 12)
                        Picker("", selection: $settings.appearanceMode) {
                            ForEach(AppAppearanceMode.allCases) { mode in
                                Text(mode.displayName).tag(mode)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(width: 170)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)

                    rowDivider

                    toggleRow(
                        title: L10n.tr("Launch at Login"),
                        subtitle: L10n.tr("Start automatically in the menu bar when logging into macOS"),
                        isOn: Binding(
                            get: { winState.launchAtLogin },
                            set: { winState.setLaunchAtLogin($0) }
                        )
                    )
                    rowDivider
                    toggleRow(
                        title: L10n.tr("Enable Smart Snapping by Default"),
                        subtitle: L10n.tr("Automatically snap to windows and UI elements (press Tab during capture to switch)"),
                        isOn: $settings.enableAutoSnap
                    )
                    rowDivider
                    toggleRow(
                        title: L10n.tr("Show 8× Pixel Magnifier & Color Picker"),
                        subtitle: L10n.tr("Press C before locking a selection to copy the HEX color under cursor"),
                        isOn: $settings.showMagnifier
                    )
                    rowDivider
                    toggleRow(
                        title: L10n.tr("Capture Feedback Sound"),
                        subtitle: L10n.tr("Play a subtle feedback sound on capture or copy"),
                        isOn: $settings.playCaptureSound
                    )
                }
                .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))

                if !winState.loginStatusNote.isEmpty {
                    Text(winState.loginStatusNote)
                        .font(StudioTheme.fontCaption)
                        .foregroundStyle(StudioTheme.inkSecondary)
                }
            }

            // 自定义表情包与贴纸库管理
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.tr("Custom Stickers & Stamps"))
                            .font(StudioTheme.fontBodyMedium)
                            .foregroundStyle(StudioTheme.inkPrimary)
                        Text(L10n.tr("Import transparent PNG stickers, logos, or stamps and press K during capture to stamp ({count} saved)", ["count": "\(stickerLib.customStickers.count)"]))
                            .font(StudioTheme.fontCaption)
                            .foregroundStyle(StudioTheme.inkSecondary)
                    }
                    Spacer()
                    Button(L10n.tr("+ Import Stickers")) {
                        importCustomStickersFromSettings()
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                }

                if !stickerLib.customStickers.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(stickerLib.customStickers) { item in
                                ZStack(alignment: .topTrailing) {
                                    Image(nsImage: item.image)
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                        .frame(width: 48, height: 48)
                                        .padding(6)
                                        .background(StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 8))
                                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))

                                    Button {
                                        stickerLib.deleteCustomSticker(filename: item.filename)
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 13))
                                            .foregroundStyle(StudioTheme.inkMuted)
                                            .background(Circle().fill(StudioTheme.surfaceElevated))
                                    }
                                    .buttonStyle(.plain)
                                    .offset(x: 4, y: -4)
                                    .help(L10n.tr("Remove Custom Sticker"))
                                }
                                .padding(.top, 4)
                                .padding(.trailing, 4)
                            }
                        }
                    }
                }
            }
            .padding(14)
            .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))

            // 本地保存路径
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.tr("Default Local Save Folder"))
                        .font(StudioTheme.fontBodyMedium)
                        .foregroundStyle(StudioTheme.inkPrimary)
                    Text(settings.localSaveFolder)
                        .font(StudioTheme.fontMonoCaption)
                        .foregroundStyle(StudioTheme.inkSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer()
                Button(L10n.tr("Change Folder")) {
                    if let picked = pickFolder(initial: settings.localSaveFolder) {
                        settings.localSaveFolder = picked
                    }
                }
                .buttonStyle(StudioSecondaryButtonStyle(compact: true))
            }
            .padding(14)
            .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))

            // 版本与在线检查更新
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.tr("Software Updates"))
                            .font(StudioTheme.fontBodyMedium)
                            .foregroundStyle(StudioTheme.inkPrimary)
                        let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.2.0"
                        Text(L10n.tr("Current version: v{version} (Universal macOS)", ["version": ver]))
                            .font(StudioTheme.fontCaption)
                            .foregroundStyle(StudioTheme.inkSecondary)
                    }
                    Spacer()
                    if let url = winState.availableUpdateURL {
                        Button(L10n.tr("Download Release")) {
                            NSWorkspace.shared.open(url)
                        }
                        .buttonStyle(StudioPrimaryButtonStyle(compact: true))
                    }
                    Button {
                        winState.checkForUpdates()
                    } label: {
                        HStack(spacing: 5) {
                            if winState.isCheckingUpdate {
                                ProgressView().controlSize(.small)
                            }
                            Text(winState.isCheckingUpdate ? L10n.tr("Checking…") : L10n.tr("Check for Updates"))
                        }
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    .disabled(winState.isCheckingUpdate)
                }
                if let msg = winState.updateStatusMessage {
                    Text(msg)
                        .font(StudioTheme.fontCaption)
                        .foregroundStyle(winState.availableUpdateURL != nil ? StudioTheme.accent : StudioTheme.inkSecondary)
                }
            }
            .padding(14)
            .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
        }
    }

    // MARK: - Tab 2: AI 模型（DeepSeek 最新模型默认置顶）

    private var aiView: some View {
        VStack(alignment: .leading, spacing: 20) {
            StudioSectionHeader(
                title: L10n.tr("AI Vision & Translation Models"),
                subtitle: L10n.tr("Preconfigured with DeepSeek Flash — enter your API Key (or choose another provider) to start.")
            )

            // 预设选择网格（2 列清爽排版）
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(AppSettings.presets) { preset in
                    let isSelected = (settings.aiModel == preset.model && settings.aiBaseURL == preset.baseURL)
                    Button {
                        settings.applyPreset(preset)
                        winState.aiTestResult = nil
                    } label: {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(preset.name)
                                    .font(StudioTheme.fontBodyMedium)
                                    .foregroundStyle(StudioTheme.inkPrimary)
                                Text(preset.subtitle)
                                    .font(StudioTheme.fontCaption)
                                    .foregroundStyle(StudioTheme.inkSecondary)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 4)
                            if isSelected {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 15))
                                    .foregroundStyle(StudioTheme.accent)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(isSelected ? StudioTheme.accentSoft : StudioTheme.surfaceElevated)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(isSelected ? StudioTheme.accentBorder : StudioTheme.borderSubtle, lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // 连接参数输入面板
            VStack(alignment: .leading, spacing: 14) {
                labeledField(L10n.tr("API Protocol")) {
                    Picker("", selection: $settings.aiProvider) {
                        ForEach(AIProviderKind.allCases) { kind in
                            Text(kind.displayName).tag(kind)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                }

                HStack(spacing: 12) {
                    labeledField("API Base URL") {
                        TextField("https://api.deepseek.com", text: $settings.aiBaseURL)
                            .textFieldStyle(.plain)
                            .font(StudioTheme.fontMonoCaption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 7))
                            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
                    }
                    labeledField(L10n.tr("Model Name")) {
                        TextField("deepseek-flash", text: $settings.aiModel)
                            .textFieldStyle(.plain)
                            .font(StudioTheme.fontMonoCaption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 7))
                            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
                    }
                    .frame(width: 195)
                }

                labeledField(L10n.tr("API Key (stored locally with 0600 permissions; leave blank for Ollama)")) {
                    HStack(spacing: 8) {
                        SecureField("sk-...", text: $settings.aiAPIKey)
                            .textFieldStyle(.plain)
                            .font(StudioTheme.fontMonoCaption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 7))
                            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))

                        Button {
                            winState.runAIConnectionTest()
                        } label: {
                            HStack(spacing: 5) {
                                if winState.isTestingAI {
                                    ProgressView().controlSize(.small)
                                }
                                Text(winState.isTestingAI ? L10n.tr("Testing…") : L10n.tr("Test Connection"))
                            }
                        }
                        .buttonStyle(StudioPrimaryButtonStyle(compact: true))
                        .disabled(winState.isTestingAI)
                    }
                }

                if let testRes = winState.aiTestResult {
                    HStack(spacing: 6) {
                        Image(systemName: winState.aiTestSucceeded ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(winState.aiTestSucceeded ? StudioTheme.success : StudioTheme.warning)
                        Text(testRes)
                            .font(StudioTheme.fontCaption)
                            .foregroundStyle(winState.aiTestSucceeded ? StudioTheme.success : StudioTheme.warning)
                            .textSelection(.enabled)
                    }
                }
            }
            .padding(16)
            .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))

            // 翻译默认项
            HStack(spacing: 14) {
                labeledField(L10n.tr("Default Translation Target")) {
                    Picker("", selection: $settings.translationTarget) {
                        ForEach(TranslationTargetLanguage.allCases) { lang in
                            Text(lang.displayName).tag(lang)
                        }
                    }
                    .labelsHidden()
                }
                labeledField(L10n.tr("Default Translation Engine")) {
                    Picker("", selection: $settings.translationEngine) {
                        ForEach(TranslationEngineMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    .labelsHidden()
                }
            }
            .padding(16)
            .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
        }
    }

    // MARK: - Tab 3: Google Drive

    private var googleDriveView: some View {
        let detected = GoogleDriveService.detectGoogleDriveMount()
        let resolvedDir = GoogleDriveService.resolvedDestinationDirectory()

        return VStack(alignment: .leading, spacing: 20) {
            StudioSectionHeader(
                title: L10n.tr("Google Drive Archive"),
                subtitle: L10n.tr("Click Drive in the toolbar or press G after capture to archive Retina PNGs directly into Google Drive.")
            )

            // 挂载状态卡
            HStack(spacing: 14) {
                Image(systemName: detected != nil ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(detected != nil ? StudioTheme.success : StudioTheme.warning)
                VStack(alignment: .leading, spacing: 3) {
                    Text(detected != nil ? L10n.tr("Auto-connected: {account}", ["account": detected!.accountLabel]) : L10n.tr("Google Drive Desktop Not Detected"))
                        .font(StudioTheme.fontBodyMedium)
                        .foregroundStyle(StudioTheme.inkPrimary)
                    Text(detected?.driveRootURL.path ?? L10n.tr("Launch Google Drive for Desktop, or choose a custom sync folder below."))
                        .font(StudioTheme.fontMonoCaption)
                        .foregroundStyle(StudioTheme.inkSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer()
                if let dest = resolvedDir {
                    Button(L10n.tr("Open Folder")) {
                        try? FileManager.default.createDirectory(at: dest, withIntermediateDirectories: true)
                        NSWorkspace.shared.open(dest)
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                }
            }
            .padding(16)
            .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))

            // 规则配置
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.tr("Drive Subfolder Name"))
                            .font(StudioTheme.fontBodyMedium)
                            .foregroundStyle(StudioTheme.inkPrimary)
                        Text(L10n.tr("Created automatically under your Google Drive root folder"))
                            .font(StudioTheme.fontCaption)
                            .foregroundStyle(StudioTheme.inkSecondary)
                    }
                    Spacer()
                    TextField("LucidShot Captures", text: $settings.googleDriveSubfolderName)
                        .textFieldStyle(.plain)
                        .font(StudioTheme.fontBody)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .frame(width: 190)
                        .background(StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 7))
                        .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

                rowDivider

                toggleRow(
                    title: L10n.tr("AI Semantic Auto-Naming"),
                    subtitle: L10n.tr("Automatically renames files in the background (e.g., 2026-12-11_Topic.png) for easy search in Drive"),
                    isOn: $settings.googleDriveSmartAINaming
                )

                rowDivider

                toggleRow(
                    title: L10n.tr("Organize by Month (YYYY-MM)"),
                    subtitle: L10n.tr("e.g., LucidShot Captures/2026-12/2026-12-11_Q4_Revenue_Chart.png"),
                    isOn: $settings.googleDriveOrganizeByMonth
                )

                rowDivider

                toggleRow(
                    title: L10n.tr("Also copy to clipboard when saving to Drive"),
                    subtitle: L10n.tr("Paste immediately while Drive syncs silently in the background"),
                    isOn: $settings.googleDriveCopyToClipboardToo
                )

                rowDivider

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.tr("Custom Override Path (Optional)"))
                            .font(StudioTheme.fontBodyMedium)
                            .foregroundStyle(StudioTheme.inkPrimary)
                        Text(settings.googleDriveCustomFolder.isEmpty ? L10n.tr("Using auto-detected Google Drive directory") : settings.googleDriveCustomFolder)
                            .font(StudioTheme.fontMonoCaption)
                            .foregroundStyle(StudioTheme.inkSecondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    Spacer()
                    if !settings.googleDriveCustomFolder.isEmpty {
                        Button(L10n.tr("Reset")) {
                            settings.googleDriveCustomFolder = ""
                        }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    }
                    Button(L10n.tr("Choose Folder")) {
                        if let picked = pickFolder(initial: resolvedDir?.path ?? NSHomeDirectory()) {
                            settings.googleDriveCustomFolder = picked
                        }
                    }
                    .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
        }
    }

    // MARK: - Tab 4: 系统权限

    private var permissionsView: some View {
        VStack(alignment: .leading, spacing: 20) {
            StudioSectionHeader(
                title: L10n.tr("macOS Permissions"),
                subtitle: L10n.tr("Set LUCIDSHOT_SIGN_IDENTITY when building to preserve macOS permissions across rebuilds.")
            )

            VStack(spacing: 0) {
                permissionRow(
                    title: L10n.tr("Screen Recording Permission (Required)"),
                    subtitle: L10n.tr("Capture Retina screenshots, window lists, GIFs, and screen recordings."),
                    granted: perms.hasScreenRecording,
                    action: {
                        _ = perms.requestScreenRecordingIfNeeded()
                        perms.openScreenRecordingSettings()
                    }
                )
                rowDivider
                permissionRow(
                    title: L10n.tr("Accessibility Permission (Recommended)"),
                    subtitle: L10n.tr("Unlocks fine-grained snapping for buttons, sidebars, and UI cards."),
                    granted: perms.hasAccessibility,
                    action: {
                        perms.requestAccessibilityPrompt()
                        perms.openAccessibilitySettings()
                    }
                )
            }
            .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))

            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.tr("Still showing unauthorized after enabling in System Settings?"))
                    .font(StudioTheme.fontBodyMedium)
                    .foregroundStyle(StudioTheme.inkPrimary)
                Text(L10n.tr("1. After enabling Screen Recording in System Settings, click \"Relaunch LucidShot\" below to apply.\n2. If stale entries remain in the list, select and remove them with \"-\", then click \"+\" to add /Applications/LucidShot.app."))
                    .font(StudioTheme.fontCaption)
                    .foregroundStyle(StudioTheme.inkSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))

            HStack(spacing: 10) {
                Button(L10n.tr("Reveal App in Finder")) {
                    NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
                }
                .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                Spacer()

                Button(L10n.tr("Refresh Status")) {
                    perms.refresh()
                }
                .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                Button(L10n.tr("Relaunch LucidShot")) {
                    relaunchApp()
                }
                .buttonStyle(StudioPrimaryButtonStyle(compact: true))
            }
        }
    }

    // MARK: - Reusable Studio Rows

    private var rowDivider: some View {
        Rectangle()
            .fill(StudioTheme.divider)
            .frame(height: 1)
            .padding(.horizontal, 16)
    }

    private func shortcutRow(label: String, detail: String, key: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(StudioTheme.fontBodyMedium)
                    .foregroundStyle(StudioTheme.inkPrimary)
                Text(detail)
                    .font(StudioTheme.fontCaption)
                    .foregroundStyle(StudioTheme.inkSecondary)
            }
            Spacer(minLength: 12)
            Text(key)
                .font(StudioTheme.fontMonoCaption)
                .foregroundStyle(StudioTheme.inkPrimary)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
    }

    private func toggleRow(title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(StudioTheme.fontBodyMedium)
                    .foregroundStyle(StudioTheme.inkPrimary)
                Text(subtitle)
                    .font(StudioTheme.fontCaption)
                    .foregroundStyle(StudioTheme.inkSecondary)
            }
            Spacer(minLength: 12)
            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(StudioTheme.accent)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
    }

    private func labeledField<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(StudioTheme.fontCaptionMedium)
                .foregroundStyle(StudioTheme.inkSecondary)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func permissionRow(title: String, subtitle: String, granted: Bool, action: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            Image(systemName: granted ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .font(.system(size: 20))
                .foregroundStyle(granted ? StudioTheme.success : StudioTheme.warning)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(StudioTheme.fontBodyMedium)
                    .foregroundStyle(StudioTheme.inkPrimary)
                Text(subtitle)
                    .font(StudioTheme.fontCaption)
                    .foregroundStyle(StudioTheme.inkSecondary)
            }
            Spacer(minLength: 10)
            if granted {
                Text(L10n.tr("Granted"))
                    .font(StudioTheme.fontCaptionMedium)
                    .foregroundStyle(StudioTheme.success)
            } else {
                Button(L10n.tr("Open Settings"), action: action)
                    .buttonStyle(StudioPrimaryButtonStyle(compact: true))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
    }

    private func triggerCapture(delaySeconds: Int = 0) {
        winState.stopHotKeyRecording()
        NSApp.windows.first(where: { $0.title == "LucidShot" })?.orderOut(nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            if let delegate = NSApp.delegate as? AppDelegate {
                if delaySeconds > 0 {
                    delegate.startDelayedCapture(seconds: delaySeconds)
                } else {
                    delegate.startCapture(intent: .standard)
                }
            }
        }
    }

    private func importCustomStickersFromSettings() {
        let panel = NSOpenPanel()
        panel.title = L10n.tr("Import Custom Stickers / Transparent PNG Icons")
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.png, .jpeg, .gif, .webP, .tiff]
        if panel.runModal() == .OK {
            var count = 0
            for url in panel.urls {
                if stickerLib.importCustomSticker(from: url) != nil {
                    count += 1
                }
            }
            if count > 0 {
                HUDToast.show(title: L10n.tr("Imported {count} custom sticker(s)", ["count": "\(count)"]), subtitle: L10n.tr("Press K during capture or pin annotation to stamp stickers"), icon: "face.smiling.fill", accentColor: StudioTheme.nsAccent, duration: 2.2)
            }
        }
    }

    private func pickFolder(initial: String) -> String? {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.directoryURL = URL(fileURLWithPath: initial, isDirectory: true)
        return panel.runModal() == .OK ? panel.url?.path : nil
    }

    private func relaunchApp() {
        let bundlePath = Bundle.main.bundlePath
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        task.arguments = ["-c", "sleep 0.5 && open \"\(bundlePath)\""]
        try? task.run()
        NSApp.terminate(nil)
    }
}
