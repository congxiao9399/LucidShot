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
        case .history:     return "历史画廊"
        case .general:     return "通用与外观"
        case .ai:          return "AI 模型"
        case .googleDrive: return "Google Drive"
        case .permissions: return "系统权限"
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

    @Published var isRecordingHotKey: Bool = false
    @Published var hotKeyNotice: String = ""
    private var hotKeyMonitor: Any?

    func beginHotKeyRecording() {
        stopHotKeyRecording()
        isRecordingHotKey = true
        hotKeyNotice = "请按下新组合键（须含 ⌘ / ⌥ / ⌃），按 Esc 取消"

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
                    self.hotKeyNotice = "请配合 ⌘ / ⌥ / ⌃ 修饰键一起按下"
                }
                return nil
            }
            let code = UInt32(event.keyCode)
            Task { @MainActor in
                let ok = AppSettings.shared.updateCaptureHotKey(keyCode: code, modifiers: carbonMods)
                self.stopHotKeyRecording()
                self.hotKeyNotice = ok
                    ? "已更新快捷键为 \(AppSettings.shared.captureHotKeyDisplay)"
                    : "该快捷键可能已被系统占用，请尝试其他组合"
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
                loginStatusNote = "已开启开机自启动"
            } else {
                try SMAppService.mainApp.unregister()
                loginStatusNote = "已关闭开机自启动"
            }
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        } catch {
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
            loginStatusNote = "设置失败：\(error.localizedDescription)"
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

private struct SettingsRootView: View {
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
                    Text("Mac 智能截图工作台")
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
                        Text("开始截图")
                            .font(StudioTheme.fontBodyMedium)
                        Spacer()
                        Text(settings.captureHotKeyDisplay)
                            .font(StudioTheme.fontMonoCaption)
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
                    Button("3 秒延时") { triggerCapture(delaySeconds: 3) }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                        .frame(maxWidth: .infinity)
                    Button("5 秒延时") { triggerCapture(delaySeconds: 5) }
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
                Text("v3.2 · \(settings.appearanceMode.displayName)")
                    .font(.system(size: 11))
                    .foregroundStyle(StudioTheme.inkMuted)
                Spacer()
                Circle()
                    .fill(perms.hasScreenRecording ? StudioTheme.success : StudioTheme.warning)
                    .frame(width: 7, height: 7)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .frame(width: 204)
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
                    title: "历史截图画廊",
                    subtitle: "本地自动保留最近 100 张并离线建立 OCR 索引，输入图内任意文字即可秒搜。"
                )
                Spacer()
                if !historyStore.entries.isEmpty {
                    Button("清空历史") {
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
                TextField("搜索图片里的任意文字、报错关键词或标签…", text: $winState.historySearchQuery)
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
                    Text(winState.historySearchQuery.isEmpty ? "还没有历史截图记录" : "未找到包含「\(winState.historySearchQuery)」的截图")
                        .font(StudioTheme.fontBodyMedium)
                        .foregroundStyle(StudioTheme.inkSecondary)
                    Text(winState.historySearchQuery.isEmpty ? "按下 \(settings.captureHotKeyDisplay) 开始截图，所有截图将自动归档并索引" : "试试更短的关键词，或清空搜索查看全部")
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
                Text(entry.ocrIndexed ? "无文字图像" : "正在离线建立文字索引…")
                    .font(.system(size: 11))
                    .foregroundStyle(StudioTheme.inkMuted)
                    .lineLimit(1)
            }

            HStack(spacing: 5) {
                historyMiniBtn("置顶", symbol: "pin.fill") {
                    if let img = historyStore.fullImage(for: entry) { PinWindowManager.shared.pin(image: img) }
                }
                historyMiniBtn("美化", symbol: "wand.and.stars") {
                    if let img = historyStore.fullImage(for: entry), let del = NSApp.delegate as? AppDelegate {
                        del.openBeautify(img)
                    }
                }
                historyMiniBtn("复制", symbol: "doc.on.doc") {
                    if let img = historyStore.fullImage(for: entry) {
                        ScreenCaptureService.copyToPasteboard(img)
                        HUDToast.show(title: "已复制历史截图", icon: "doc.on.doc.fill", accentColor: StudioTheme.nsAccent, duration: 2.0)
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
                .help("删除此条历史")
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
                title: "通用与贴图体验",
                subtitle: "只需记住一个全局快捷键 \(settings.captureHotKeyDisplay)，截完选区后按单键或点工具栏执行任意功能。"
            )

            // 自定义全局快捷键录制 + 核心单键速查
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("全局唤起截图快捷键")
                            .font(StudioTheme.fontBodyMedium)
                            .foregroundStyle(StudioTheme.inkPrimary)
                        Text(winState.hotKeyNotice.isEmpty ? "点击右侧按键可自定义任意组合键" : winState.hotKeyNotice)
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
                        Text(winState.isRecordingHotKey ? "等待按键…" : settings.captureHotKeyDisplay)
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
                        Button("重置") {
                            winState.stopHotKeyRecording()
                            settings.resetCaptureHotKey()
                            winState.hotKeyNotice = "已恢复默认 ⌥ A"
                        }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

                rowDivider
                shortcutRow(label: "选区后功能单键", detail: "圆形选区 / 置顶 / 美化 / 长图 / GIF / 录屏 / 提字 / 表格 / 翻译 / AI / Drive", key: "X · P · U · W · I · Y · O · E · L · A · G")
                rowDivider
                shortcutRow(label: "全局自动缩放录屏", detail: "直接以默认/选区开启高清 MP4 自动缩放录屏（可选 TTS 配音同步）", key: "⌥⇧R")
                rowDivider
                shortcutRow(label: "标注与贴纸单键", detail: "点选 / 矩形 / 圆形 / 5种箭头 / 画笔 / 荧光笔 / 序号 / 文字 / 170+表情 / 模糊", key: "D · R · C · V · B · H · N · T · K · F")
                rowDivider
                shortcutRow(label: "贴图与选区进阶", detail: "悬停按 Q 复用上次选区 · 滚轮换层 · 贴图按 M 缩点 / X 穿透", key: "多图支持平铺与停靠")
            }
            .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: StudioTheme.radiusCard, style: .continuous).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))

            VStack(alignment: .leading, spacing: 14) {
                Text("外观与偏好开关")
                    .font(StudioTheme.fontBodyMedium)
                    .foregroundStyle(StudioTheme.inkSecondary)

                VStack(spacing: 0) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("应用外观主题")
                                .font(StudioTheme.fontBodyMedium)
                                .foregroundStyle(StudioTheme.inkPrimary)
                            Text("支持浅色磨砂、深空曜石或自动跟随 macOS 日夜外观")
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
                        .pickerStyle(.segmented)
                        .frame(width: 225)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)

                    rowDivider

                    toggleRow(
                        title: "开机自动启动",
                        subtitle: "登录 macOS 后自动常驻菜单栏",
                        isOn: Binding(
                            get: { winState.launchAtLogin },
                            set: { winState.setLaunchAtLogin($0) }
                        )
                    )
                    rowDivider
                    toggleRow(
                        title: "默认开启自动吸附",
                        subtitle: "悬停自动识别窗口与控件边框（截图中按 Tab 切换）",
                        isOn: $settings.enableAutoSnap
                    )
                    rowDivider
                    toggleRow(
                        title: "显示 8 倍像素放大镜与取色器",
                        subtitle: "未锁选区时按 C 直接复制指针处 HEX 色号",
                        isOn: $settings.showMagnifier
                    )
                    rowDivider
                    toggleRow(
                        title: "截图完成轻柔提示音",
                        subtitle: "完成捕获或复制时播放微弱反馈声",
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
                        Text("自定义表情包与贴纸库")
                            .font(StudioTheme.fontBodyMedium)
                            .foregroundStyle(StudioTheme.inkPrimary)
                        Text("支持导入 PNG 透明底表情包、Logo 或印章，截图后按 K 即可随时点击盖章（已存 \(stickerLib.customStickers.count) 张）")
                            .font(StudioTheme.fontCaption)
                            .foregroundStyle(StudioTheme.inkSecondary)
                    }
                    Spacer()
                    Button("+ 导入表情包") {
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
                                    .help("移除此自定义贴纸")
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
                    Text("默认本地保存目录")
                        .font(StudioTheme.fontBodyMedium)
                        .foregroundStyle(StudioTheme.inkPrimary)
                    Text(settings.localSaveFolder)
                        .font(StudioTheme.fontMonoCaption)
                        .foregroundStyle(StudioTheme.inkSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer()
                Button("更改目录") {
                    if let picked = pickFolder(initial: settings.localSaveFolder) {
                        settings.localSaveFolder = picked
                    }
                }
                .buttonStyle(StudioSecondaryButtonStyle(compact: true))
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
                title: "AI 识图与翻译模型",
                subtitle: "已默认预设 DeepSeek 最新原生多模态模型（deepseek-flash），填入 API Key 即可直接识图。"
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
                labeledField("接口协议") {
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
                    labeledField("模型名称") {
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

                labeledField("API Key（本地 0600 加密权限保存，Ollama 可留空）") {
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
                                Text(winState.isTestingAI ? "测试中" : "测试连通")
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
                labeledField("默认翻译目标语言") {
                    Picker("", selection: $settings.translationTarget) {
                        ForEach(TranslationTargetLanguage.allCases) { lang in
                            Text(lang.displayName).tag(lang)
                        }
                    }
                    .labelsHidden()
                }
                labeledField("默认翻译引擎") {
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
                title: "Google Drive 云端归档",
                subtitle: "截图后点击工具栏 Drive 或按 G，高分 PNG 自动写入您的云端硬盘并实时同步。"
            )

            // 挂载状态卡
            HStack(spacing: 14) {
                Image(systemName: detected != nil ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(detected != nil ? StudioTheme.success : StudioTheme.warning)
                VStack(alignment: .leading, spacing: 3) {
                    Text(detected != nil ? "已自动连接：\(detected!.accountLabel)" : "未检测到 Google Drive 本地挂载")
                        .font(StudioTheme.fontBodyMedium)
                        .foregroundStyle(StudioTheme.inkPrimary)
                    Text(detected?.driveRootURL.path ?? "请运行 Google Drive 桌面版，或在下方手动选择同步目录。")
                        .font(StudioTheme.fontMonoCaption)
                        .foregroundStyle(StudioTheme.inkSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer()
                if let dest = resolvedDir {
                    Button("打开目录") {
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
                        Text("云盘内保存子文件夹")
                            .font(StudioTheme.fontBodyMedium)
                            .foregroundStyle(StudioTheme.inkPrimary)
                        Text("自动创建在「我的云端硬盘」根目录下")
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
                    title: "AI 智能语义命名归档",
                    subtitle: "保存后后台自动命名为「2026-12-11_画面主题.png」，方便在云盘直接搜关键词找图",
                    isOn: $settings.googleDriveSmartAINaming
                )

                rowDivider

                toggleRow(
                    title: "按月份自动分子目录归档",
                    subtitle: "例如：LucidShot Captures/2026-12/2026-12-11_季度营收折线图.png",
                    isOn: $settings.googleDriveOrganizeByMonth
                )

                rowDivider

                toggleRow(
                    title: "存入云盘时同时复制到剪贴板",
                    subtitle: "方便直接粘贴发送，云端同步在后台无感完成",
                    isOn: $settings.googleDriveCopyToClipboardToo
                )

                rowDivider

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("自定义覆盖路径（可选）")
                            .font(StudioTheme.fontBodyMedium)
                            .foregroundStyle(StudioTheme.inkPrimary)
                        Text(settings.googleDriveCustomFolder.isEmpty ? "当前使用自动检测的 Google Drive 目录" : settings.googleDriveCustomFolder)
                            .font(StudioTheme.fontMonoCaption)
                            .foregroundStyle(StudioTheme.inkSecondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    Spacer()
                    if !settings.googleDriveCustomFolder.isEmpty {
                        Button("重置") {
                            settings.googleDriveCustomFolder = ""
                        }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    }
                    Button("选择目录") {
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
                title: "macOS 系统权限",
                subtitle: "构建时可通过 LUCIDSHOT_SIGN_IDENTITY 指定本地代码签名证书，避免重编后重复授权。"
            )

            VStack(spacing: 0) {
                permissionRow(
                    title: "屏幕录制权限（必需）",
                    subtitle: "捕获高清 Retina 画面与屏幕窗口列表。",
                    granted: perms.hasScreenRecording,
                    action: {
                        _ = perms.requestScreenRecordingIfNeeded()
                        perms.openScreenRecordingSettings()
                    }
                )
                rowDivider
                permissionRow(
                    title: "辅助功能权限（推荐）",
                    subtitle: "解锁按钮、侧边栏、网页卡片等 UI 子控件级精准吸附。",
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
                Text("如果系统设置里勾选后仍显示未授权")
                    .font(StudioTheme.fontBodyMedium)
                    .foregroundStyle(StudioTheme.inkPrimary)
                Text("1. macOS 的「屏幕录制」权限勾选后需点击下方「重启 LucidShot」才会生效。\n2. 若列表内残留旧条目，先选中旧条目点左下角「-」删除，再点「+」添加 /Applications/LucidShot.app。")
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
                Button("在访达中定位 App") {
                    NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
                }
                .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                Spacer()

                Button("刷新状态") {
                    perms.refresh()
                }
                .buttonStyle(StudioSecondaryButtonStyle(compact: true))

                Button("重启 LucidShot 生效") {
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
                Text("已授权")
                    .font(StudioTheme.fontCaptionMedium)
                    .foregroundStyle(StudioTheme.success)
            } else {
                Button("前往开启", action: action)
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
        panel.title = "导入本地表情包 / PNG 透明图标"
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
                HUDToast.show(title: "已导入 \(count) 张自定义贴纸", subtitle: "截图或贴图标注时按 K 即可使用", icon: "face.smiling.fill", accentColor: StudioTheme.nsAccent, duration: 2.2)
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
