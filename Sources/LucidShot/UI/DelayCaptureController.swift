import Foundation
import AppKit
import SwiftUI
import LucidShotCore

/// 延时截图倒计时浮窗（支持 3 秒 / 5 秒，方便先点开下拉菜单或悬停提示再自动冻结画面）
@MainActor
final class DelayCaptureController {
    private var panel: NSPanel?
    private var task: Task<Void, Never>?

    func startCountdown(seconds: Int, onComplete: @escaping () -> Void) {
        cancel()

        let vm = DelayCountdownViewModel(total: seconds)
        let view = DelayCountdownOrbView(model: vm, onCancel: { [weak self] in
            self?.cancel()
        })

        let hosting = NSHostingController(rootView: LocalizedRootContainer { view })
        let size = CGSize(width: 156, height: 64)
        let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let origin = NSPoint(x: visible.maxX - size.width - 20, y: visible.maxY - size.height - 16)

        let p = NSPanel(
            contentRect: NSRect(origin: origin, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p.level = .statusBar
        p.isReleasedWhenClosed = false
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        p.contentViewController = hosting
        p.orderFrontRegardless()
        self.panel = p

        task = Task { @MainActor [weak self] in
            for remaining in stride(from: seconds, through: 1, by: -1) {
                guard !Task.isCancelled else { return }
                vm.remaining = remaining
                NSSound(named: NSSound.Name("Tink"))?.play()
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
            guard !Task.isCancelled else { return }
            self?.dismissPanelOnly()
            // 给窗口 80ms 彻底退场，避免倒计时胶囊被拍进截图
            try? await Task.sleep(nanoseconds: 80_000_000)
            guard !Task.isCancelled else { return }
            onComplete()
        }
    }

    func cancel() {
        task?.cancel()
        task = nil
        dismissPanelOnly()
    }

    private func dismissPanelOnly() {
        if let p = panel {
            p.orderOut(nil)
            p.close()
        }
        panel = nil
    }
}

@MainActor
private final class DelayCountdownViewModel: ObservableObject {
    let total: Int
    @Published var remaining: Int

    init(total: Int) {
        self.total = total
        self.remaining = total
    }
}

private struct DelayCountdownOrbView: View {
    @ObservedObject var model: DelayCountdownViewModel
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(StudioTheme.borderStrong, lineWidth: 2.5)
                    .frame(width: 34, height: 34)
                Circle()
                    .trim(from: 0, to: CGFloat(model.remaining) / CGFloat(max(1, model.total)))
                    .stroke(StudioTheme.accent, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 34, height: 34)
                    .animation(.easeOut(duration: 0.25), value: model.remaining)
                Text("\(model.remaining)")
                    .font(.system(size: 16, weight: .bold).monospacedDigit())
                    .foregroundStyle(StudioTheme.inkPrimary)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.tr("Delayed Capture"))
                    .font(StudioTheme.fontBodyMedium)
                    .foregroundStyle(StudioTheme.inkPrimary)
                Text(L10n.tr("Click to Cancel"))
                    .font(StudioTheme.fontCaption)
                    .foregroundStyle(StudioTheme.inkSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(width: 156, height: 64)
        .background(AdaptiveFrostSurface(cornerRadius: 14))
        .contentShape(Rectangle())
        .onTapGesture { onCancel() }
    }
}
