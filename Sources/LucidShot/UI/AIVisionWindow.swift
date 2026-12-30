import Foundation
import AppKit
import SwiftUI
import LucidShotCore

@MainActor
final class AIVisionWindowController {
    static func show(
        image: NSImage,
        initialPrompt: String? = nil,
        onPin: @escaping (NSImage) -> Void,
        onGoogleDrive: @escaping (NSImage) -> Void
    ) {
        let model = AIVisionViewModel(image: image)
        let view = AIVisionPanelView(
            model: model,
            onPin: { onPin(image) },
            onGoogleDrive: { onGoogleDrive(image) }
        )

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 700, height: 620),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "LucidShot · AI 识图助手"
        StudioWindowChrome.apply(to: window, floating: true)
        window.center()
        window.contentViewController = NSHostingController(rootView: view)

        WindowLifecycleRegistry.shared.register(window) {
            model.cancelStreaming()
        }

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)

        if let prompt = initialPrompt, AppSettings.shared.isAIConfigured {
            model.send(prompt: prompt)
        }
    }
}

private struct QuickPromptChip: Identifiable {
    let id = UUID()
    let icon: String
    let label: String
    let prompt: String
}

@MainActor
private final class AIVisionViewModel: ObservableObject {
    let image: NSImage
    @Published var messages: [AIChatMessage] = []
    @Published var inputText: String = ""
    @Published var isStreaming: Bool = false
    @Published var errorMessage: String?

    @Published var quickAPIKey: String = AppSettings.shared.aiAPIKey
    @Published var quickBaseURL: String = AppSettings.shared.aiBaseURL
    @Published var quickModel: String = AppSettings.shared.aiModel
    @Published var quickProvider: AIProviderKind = AppSettings.shared.aiProvider

    private var streamTask: Task<Void, Never>?

    let quickPrompts: [QuickPromptChip] = [
        QuickPromptChip(icon: "eye", label: "全面识别", prompt: "请清晰地识别并解读这张截图里的核心内容、关键信息与要点。"),
        QuickPromptChip(icon: "tablecells", label: "提取表格", prompt: "请将图片中的所有文字、数据或表格精准整理为干净的 Markdown 格式。"),
        QuickPromptChip(icon: "character.bubble", label: "语境翻译", prompt: "请将图片中的文字准确翻译为自然流畅的简体中文，保留专业术语和原有结构。"),
        QuickPromptChip(icon: "chevron.left.forwardslash.chevron.right", label: "代码排错", prompt: "请提取截图中的代码或报错信息，指出原因并给出可直接使用的修复方案。"),
        QuickPromptChip(icon: "list.bullet.rectangle", label: "提炼要点", prompt: "请用最精炼的 3-5 个要点总结这张图的核心结论。")
    ]

    init(image: NSImage) {
        self.image = image
    }

    func applyQuickConfig() {
        let s = AppSettings.shared
        s.aiProvider = quickProvider
        s.aiBaseURL = quickBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        s.aiModel = quickModel.trimmingCharacters(in: .whitespacesAndNewlines)
        s.aiAPIKey = quickAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        errorMessage = nil
        objectWillChange.send()
    }

    func applyPreset(_ preset: AIProfilePreset) {
        quickProvider = preset.provider
        quickBaseURL = preset.baseURL
        quickModel = preset.model
    }

    func send(prompt rawPrompt: String? = nil) {
        let prompt = (rawPrompt ?? inputText).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, !isStreaming else { return }

        if !AppSettings.shared.isAIConfigured {
            errorMessage = AIVisionError.notConfigured.localizedDescription
            return
        }

        if rawPrompt == nil {
            inputText = ""
        }
        errorMessage = nil
        messages.append(AIChatMessage(role: "user", content: prompt))
        let historySnapshot = messages
        messages.append(AIChatMessage(role: "assistant", content: "", reasoning: ""))
        let assistantIndex = messages.count - 1
        isStreaming = true

        streamTask?.cancel()
        streamTask = Task { [weak self] in
            guard let self = self else { return }
            do {
                try await AIVisionService.streamChat(
                    image: self.image,
                    history: historySnapshot,
                    onChunk: { [weak self] chunk in
                        guard let self = self, assistantIndex < self.messages.count else { return }
                        self.messages[assistantIndex].content += chunk
                    },
                    onReasoningChunk: { [weak self] rChunk in
                        guard let self = self, assistantIndex < self.messages.count else { return }
                        self.messages[assistantIndex].reasoning += rChunk
                    }
                )
                self.isStreaming = false
            } catch {
                self.isStreaming = false
                if !Task.isCancelled {
                    if assistantIndex < self.messages.count &&
                       self.messages[assistantIndex].content.isEmpty &&
                       self.messages[assistantIndex].reasoning.isEmpty {
                        self.messages.remove(at: assistantIndex)
                    }
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func cancelStreaming() {
        streamTask?.cancel()
        streamTask = nil
        isStreaming = false
    }
}

private struct AIVisionPanelView: View {
    @ObservedObject var model: AIVisionViewModel
    @ObservedObject private var settings = AppSettings.shared
    let onPin: () -> Void
    let onGoogleDrive: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // 顶部光学预览栏
            HStack(spacing: 14) {
                Image(nsImage: model.image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 96, height: 60)
                    .background(StudioTheme.surfaceWell)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(StudioTheme.borderSubtle, lineWidth: 1)
                    )

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text("AI 识图多轮对话")
                            .font(StudioTheme.fontHeading)
                            .foregroundStyle(StudioTheme.inkPrimary)
                        Spacer()
                        Text(settings.isAIConfigured ? settings.aiModel : "待填入 API Key")
                            .font(StudioTheme.fontMonoCaption)
                            .foregroundStyle(settings.isAIConfigured ? StudioTheme.inkSecondary : StudioTheme.warning)
                    }

                    HStack(spacing: 8) {
                        Button("提取表格") { SmartTableWindowController.show(image: model.image) }
                            .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                        Button("置顶贴图") { onPin() }
                            .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                        Button("存 Google Drive") { onGoogleDrive() }
                            .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                        Button("复制原图") {
                            ScreenCaptureService.copyToPasteboard(model.image)
                            HUDToast.show(title: "已复制原图", icon: "doc.on.doc.fill", accentColor: StudioTheme.nsAccent)
                        }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: true))
                    }
                }
            }
            .padding(.top, 34)
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
            .background(StudioTheme.sidebarBG)

            Rectangle().fill(StudioTheme.divider).frame(height: 1)

            if !settings.isAIConfigured {
                inlineQuickSetupCard
            } else {
                // 快捷指令条
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(model.quickPrompts) { chip in
                            Button {
                                model.send(prompt: chip.prompt)
                            } label: {
                                Label(chip.label, systemImage: chip.icon)
                                    .font(StudioTheme.fontCaptionMedium)
                                    .foregroundStyle(StudioTheme.inkPrimary)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(StudioTheme.surfaceElevated, in: Capsule())
                                    .overlay(Capsule().strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .disabled(model.isStreaming)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                }
                .background(StudioTheme.canvasBG)

                Rectangle().fill(StudioTheme.divider).frame(height: 1)

                // 对话主体
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 14) {
                            if model.messages.isEmpty {
                                VStack(spacing: 8) {
                                    Image(systemName: "sparkles")
                                        .font(.system(size: 26, weight: .light))
                                        .foregroundStyle(StudioTheme.accent)
                                    Text("选择上方快捷指令，或在下方输入问题")
                                        .font(StudioTheme.fontBody)
                                        .foregroundStyle(StudioTheme.inkSecondary)
                                    Text("当前模型：\(settings.aiModel)")
                                        .font(StudioTheme.fontMonoCaption)
                                        .foregroundStyle(StudioTheme.inkMuted)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.top, 90)
                            }

                            ForEach(model.messages) { msg in
                                messageBubble(msg)
                                    .id(msg.id)
                            }

                            if let err = model.errorMessage {
                                HStack(alignment: .top, spacing: 8) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundStyle(StudioTheme.warning)
                                    Text(err)
                                        .font(StudioTheme.fontCaption)
                                        .foregroundStyle(StudioTheme.warning)
                                        .textSelection(.enabled)
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(StudioTheme.warning.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
                            }
                        }
                        .padding(18)
                    }
                    .background(StudioTheme.canvasBG)
                    .onChange(of: model.messages.last?.content) { _, _ in
                        if let lastID = model.messages.last?.id {
                            proxy.scrollTo(lastID, anchor: .bottom)
                        }
                    }
                }

                Rectangle().fill(StudioTheme.divider).frame(height: 1)

                // 底部输入栏
                HStack(spacing: 10) {
                    TextField("针对这张截图继续提问（回车发送）…", text: $model.inputText)
                        .textFieldStyle(.plain)
                        .font(StudioTheme.fontBody)
                        .foregroundStyle(StudioTheme.inkPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
                        .onSubmit {
                            model.send()
                        }

                    if model.isStreaming {
                        Button("停止") {
                            model.cancelStreaming()
                        }
                        .buttonStyle(StudioSecondaryButtonStyle(compact: false))
                    } else {
                        Button("发送") {
                            model.send()
                        }
                        .buttonStyle(StudioPrimaryButtonStyle(compact: false))
                        .disabled(model.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                .padding(14)
                .background(StudioTheme.sidebarBG)
            }
        }
        .frame(minWidth: 580, minHeight: 500)
        .background(StudioTheme.canvasBG)
        .ignoresSafeArea(.container, edges: .top)
    }

    private func messageBubble(_ msg: AIChatMessage) -> some View {
        let isUser = msg.role == "user"
        return HStack {
            if isUser { Spacer(minLength: 60) }
            VStack(alignment: .leading, spacing: 8) {
                if !isUser && !msg.reasoning.isEmpty {
                    DisclosureGroup {
                        Text(msg.reasoning)
                            .font(StudioTheme.fontCaption)
                            .foregroundStyle(StudioTheme.inkSecondary)
                            .lineSpacing(3)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 4)
                    } label: {
                        Text("深度思考过程")
                            .font(StudioTheme.fontCaptionMedium)
                            .foregroundStyle(StudioTheme.inkMuted)
                    }
                    .padding(10)
                    .background(StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 8))
                }

                if msg.content.isEmpty && msg.reasoning.isEmpty && !isUser {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("正在识图分析…")
                            .font(StudioTheme.fontCaption)
                            .foregroundStyle(StudioTheme.inkSecondary)
                    }
                } else if isUser {
                    Text(msg.content)
                        .font(StudioTheme.fontBody)
                        .foregroundStyle(.white)
                        .textSelection(.enabled)
                } else if !msg.content.isEmpty {
                    Text(markdownAttributed(msg.content))
                        .font(StudioTheme.fontBody)
                        .foregroundStyle(StudioTheme.inkPrimary)
                        .lineSpacing(4)
                        .textSelection(.enabled)
                }

                if !isUser && !msg.content.isEmpty {
                    HStack {
                        Spacer()
                        Button("复制回答") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(msg.content, forType: .string)
                            HUDToast.show(title: "已复制 AI 回答", icon: "doc.on.doc.fill", accentColor: StudioTheme.nsAccent)
                        }
                        .buttonStyle(.plain)
                        .font(StudioTheme.fontCaptionMedium)
                        .foregroundStyle(StudioTheme.inkMuted)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isUser ? StudioTheme.accent : StudioTheme.surfaceElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(isUser ? .clear : StudioTheme.borderSubtle, lineWidth: 1)
                    )
            )
            .frame(maxWidth: isUser ? 440 : 600, alignment: isUser ? .trailing : .leading)

            if !isUser { Spacer(minLength: 24) }
        }
    }

    private func markdownAttributed(_ text: String) -> AttributedString {
        if let attr = try? AttributedString(
            markdown: text,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return attr
        }
        return AttributedString(text)
    }

    private var inlineQuickSetupCard: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                StudioSectionHeader(
                    title: "填入 DeepSeek API Key 开始识图",
                    subtitle: "已默认配置 DeepSeek 最新多模态模型 deepseek-flash（也可切换其他模型）。"
                )

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(AppSettings.presets) { preset in
                            let selected = (model.quickModel == preset.model && model.quickBaseURL == preset.baseURL)
                            Button(preset.name) {
                                model.applyPreset(preset)
                            }
                            .buttonStyle(selected ? AnyButtonStyle(StudioPrimaryButtonStyle(compact: true)) : AnyButtonStyle(StudioSecondaryButtonStyle(compact: true)))
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    TextField("API Base URL", text: $model.quickBaseURL)
                        .textFieldStyle(.plain)
                        .font(StudioTheme.fontMonoCaption)
                        .padding(.horizontal, 10).padding(.vertical, 8)
                        .background(StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))

                    TextField("模型名称（如 deepseek-flash）", text: $model.quickModel)
                        .textFieldStyle(.plain)
                        .font(StudioTheme.fontMonoCaption)
                        .padding(.horizontal, 10).padding(.vertical, 8)
                        .background(StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))

                    SecureField("粘贴您的 DeepSeek API Key (sk-...)", text: $model.quickAPIKey)
                        .textFieldStyle(.plain)
                        .font(StudioTheme.fontMonoCaption)
                        .padding(.horizontal, 10).padding(.vertical, 8)
                        .background(StudioTheme.surfaceWell, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))
                        .onSubmit {
                            model.applyQuickConfig()
                        }
                }
                .padding(16)
                .background(StudioTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: StudioTheme.radiusCard))
                .overlay(RoundedRectangle(cornerRadius: StudioTheme.radiusCard).strokeBorder(StudioTheme.borderSubtle, lineWidth: 1))

                HStack {
                    Spacer()
                    Button("保存并立即开始识图") {
                        model.applyQuickConfig()
                    }
                    .buttonStyle(StudioPrimaryButtonStyle(compact: false))
                }
            }
            .padding(24)
        }
        .background(StudioTheme.canvasBG)
    }
}

private struct AnyButtonStyle: ButtonStyle {
    private let makeBodyClosure: (Configuration) -> AnyView

    init<S: ButtonStyle>(_ style: S) {
        self.makeBodyClosure = { config in AnyView(style.makeBody(configuration: config)) }
    }

    func makeBody(configuration: Configuration) -> some View {
        makeBodyClosure(configuration)
    }
}
