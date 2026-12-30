import Foundation
import AppKit
import LucidShotCore

struct CaptureHistoryItem: Identifiable {
    let id = UUID()
    let timestamp: Date
    let image: NSImage
    let sourceLabel: String
    var savedURL: URL?

    var formattedTime: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "HH:mm:ss"
        return fmt.string(from: timestamp)
    }
}

@MainActor
final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    static var presets: [AIProfilePreset] { AppSettingsStore.presets }

    private let store: AppSettingsStore

    // Interface language (defaults to English; applies immediately)
    @Published var appLanguage: AppLanguage {
        didSet {
            store.appLanguage = appLanguage
            L10n.setLanguage(appLanguage)
        }
    }

    // AI 配置（默认 DeepSeek 最新多模态模型 deepseek-flash）
    @Published var aiProvider: AIProviderKind {
        didSet { store.aiProvider = aiProvider }
    }
    @Published var aiBaseURL: String {
        didSet { store.aiBaseURL = aiBaseURL }
    }
    @Published var aiModel: String {
        didSet { store.aiModel = aiModel }
    }
    @Published var aiAPIKey: String {
        didSet { store.aiAPIKey = aiAPIKey }
    }

    // 翻译配置
    @Published var translationTarget: TranslationTargetLanguage {
        didSet { store.translationTarget = translationTarget }
    }
    @Published var translationEngine: TranslationEngineMode {
        didSet { store.translationEngine = translationEngine }
    }

    // Google Drive 配置
    @Published var googleDriveCustomFolder: String {
        didSet { store.googleDriveCustomFolder = googleDriveCustomFolder }
    }
    @Published var googleDriveSubfolderName: String {
        didSet { store.googleDriveSubfolderName = googleDriveSubfolderName }
    }
    @Published var googleDriveOrganizeByMonth: Bool {
        didSet { store.googleDriveOrganizeByMonth = googleDriveOrganizeByMonth }
    }
    @Published var googleDriveCopyToClipboardToo: Bool {
        didSet { store.googleDriveCopyToClipboardToo = googleDriveCopyToClipboardToo }
    }
    @Published var googleDriveSmartAINaming: Bool {
        didSet { store.googleDriveSmartAINaming = googleDriveSmartAINaming }
    }

    // 自定义全局截图快捷键（Carbon keyCode + modifiers，默认 Option + A）
    @Published var captureHotKeyCode: UInt32 {
        didSet { store.captureHotKeyCode = captureHotKeyCode }
    }
    @Published var captureHotKeyModifiers: UInt32 {
        didSet { store.captureHotKeyModifiers = captureHotKeyModifiers }
    }

    // 本地保存与体验
    @Published var localSaveFolder: String {
        didSet { store.localSaveFolder = localSaveFolder }
    }
    @Published var enableAutoSnap: Bool {
        didSet { store.enableAutoSnap = enableAutoSnap }
    }
    @Published var showMagnifier: Bool {
        didSet { store.showMagnifier = showMagnifier }
    }
    @Published var playCaptureSound: Bool {
        didSet { store.playCaptureSound = playCaptureSound }
    }
    @Published var appearanceMode: AppAppearanceMode {
        didSet {
            store.appearanceMode = appearanceMode
            StudioTheme.applyAppAppearance(appearanceMode)
        }
    }

    // 自动缩放录屏与可选 TTS 配音配置
    @Published var recFPS: Int {
        didSet { store.recFPS = recFPS }
    }
    @Published var recAutoZoomEnabled: Bool {
        didSet { store.recAutoZoomEnabled = recAutoZoomEnabled }
    }
    @Published var recZoomScale: Double {
        didSet { store.recZoomScale = recZoomScale }
    }
    @Published var recBackdropPreset: BeautifyBackgroundPreset {
        didSet { store.recBackdropPreset = recBackdropPreset }
    }
    @Published var recPadding: Double {
        didSet { store.recPadding = recPadding }
    }
    @Published var recCornerRadius: Double {
        didSet { store.recCornerRadius = recCornerRadius }
    }
    @Published var recShowCursor: Bool {
        didSet { store.recShowCursor = recShowCursor }
    }
    @Published var recCaptureSystemAudio: Bool {
        didSet { store.recCaptureSystemAudio = recCaptureSystemAudio }
    }
    @Published var recCaptureMicrophone: Bool {
        didSet { store.recCaptureMicrophone = recCaptureMicrophone }
    }
    @Published var recTTSServerURL: String {
        didSet { store.recTTSServerURL = recTTSServerURL }
    }
    @Published var recTTSPreset: String {
        didSet { store.recTTSPreset = recTTSPreset }
    }
    @Published var recDuckOriginalAudio: Bool {
        didSet { store.recDuckOriginalAudio = recDuckOriginalAudio }
    }

    // 上一次截图选区记忆（支持按 Q 一键精准复用）
    var lastCaptureDisplayID: CGDirectDisplayID? {
        get { store.lastCaptureDisplayID }
        set { store.lastCaptureDisplayID = newValue }
    }
    var lastCaptureFlippedRect: CGRect? {
        get { store.lastCaptureFlippedRect }
        set { store.lastCaptureFlippedRect = newValue }
    }

    private init(store: AppSettingsStore = .shared) {
        self.store = store
        self.appLanguage = store.appLanguage
        L10n.setLanguage(store.appLanguage)
        self.aiProvider = store.aiProvider
        self.aiBaseURL = store.aiBaseURL
        self.aiModel = store.aiModel
        self.aiAPIKey = store.aiAPIKey
        self.translationTarget = store.translationTarget
        self.translationEngine = store.translationEngine
        self.googleDriveCustomFolder = store.googleDriveCustomFolder
        self.googleDriveSubfolderName = store.googleDriveSubfolderName
        self.googleDriveOrganizeByMonth = store.googleDriveOrganizeByMonth
        self.googleDriveCopyToClipboardToo = store.googleDriveCopyToClipboardToo
        self.googleDriveSmartAINaming = store.googleDriveSmartAINaming
        self.captureHotKeyCode = store.captureHotKeyCode
        self.captureHotKeyModifiers = store.captureHotKeyModifiers
        self.localSaveFolder = store.localSaveFolder
        self.enableAutoSnap = store.enableAutoSnap
        self.showMagnifier = store.showMagnifier
        self.playCaptureSound = store.playCaptureSound
        self.appearanceMode = store.appearanceMode
        self.recFPS = store.recFPS
        self.recAutoZoomEnabled = store.recAutoZoomEnabled
        self.recZoomScale = store.recZoomScale
        self.recBackdropPreset = store.recBackdropPreset
        self.recPadding = store.recPadding
        self.recCornerRadius = store.recCornerRadius
        self.recShowCursor = store.recShowCursor
        self.recCaptureSystemAudio = store.recCaptureSystemAudio
        self.recCaptureMicrophone = store.recCaptureMicrophone
        self.recTTSServerURL = store.recTTSServerURL
        self.recTTSPreset = store.recTTSPreset
        self.recDuckOriginalAudio = store.recDuckOriginalAudio
    }

    func rememberLastSelection(displayID: CGDirectDisplayID, flippedRect: CGRect) {
        store.rememberLastSelection(displayID: displayID, flippedRect: flippedRect)
    }

    var captureHotKeyDisplay: String {
        HotKeyFormatter.displayString(keyCode: captureHotKeyCode, carbonModifiers: captureHotKeyModifiers)
    }

    func updateCaptureHotKey(keyCode: UInt32, modifiers: UInt32) -> Bool {
        captureHotKeyCode = keyCode
        captureHotKeyModifiers = modifiers
        return HotKeyManager.shared.registerCaptureHotKey(keyCode: keyCode, modifiers: modifiers)
    }

    func resetCaptureHotKey() {
        _ = updateCaptureHotKey(keyCode: 0, modifiers: 2048) // Option + A
    }

    var isAIConfigured: Bool {
        store.isAIConfigured
    }

    func applyPreset(_ preset: AIProfilePreset) {
        aiProvider = preset.provider
        aiBaseURL = preset.baseURL
        aiModel = preset.model
    }

    func recordCapture(_ image: NSImage, label: String, savedURL: URL? = nil) {
        HistoryStore.shared.addCapture(image: image, label: label, savedURL: savedURL)
    }
}
