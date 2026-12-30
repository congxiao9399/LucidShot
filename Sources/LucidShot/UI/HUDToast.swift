import Foundation
import AppKit
import SwiftUI

@MainActor
final class HUDToast {
    private static var activePanel: NSPanel?
    private static var dismissWorkItem: DispatchWorkItem?

    static func show(
        title: String,
        subtitle: String? = nil,
        icon: String = "checkmark.circle.fill",
        accentColor: NSColor = .systemGreen,
        duration: TimeInterval = 3.6,
        actionTitle: String? = nil,
        onAction: (() -> Void)? = nil
    ) {
        dismissWorkItem?.cancel()
        if let old = activePanel {
            activePanel = nil
            old.orderOut(nil)
            old.contentViewController = nil
            old.close()
        }

        let view = HUDToastView(
            title: title,
            subtitle: subtitle,
            icon: icon,
            accent: Color(nsColor: accentColor),
            actionTitle: actionTitle,
            onAction: {
                onAction?()
                dismiss()
            },
            onClose: { dismiss() }
        )

        let hosting = NSHostingController(rootView: LocalizedRootContainer { view })
        let size = hosting.sizeThatFits(in: CGSize(width: 380, height: 140))

        let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let origin = NSPoint(
            x: floor(visible.maxX - ceil(size.width) - 20),
            y: floor(visible.maxY - ceil(size.height) - 16)
        )
        let snappedSize = NSSize(width: ceil(size.width), height: ceil(size.height))

        let panel = NSPanel(
            contentRect: NSRect(origin: origin, size: snappedSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .statusBar
        panel.isReleasedWhenClosed = false
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentViewController = hosting
        panel.alphaValue = 0
        panel.orderFrontRegardless()

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.2
            panel.animator().alphaValue = 1
        }

        activePanel = panel

        let work = DispatchWorkItem {
            dismiss()
        }
        dismissWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: work)
    }

    static func dismiss() {
        dismissWorkItem?.cancel()
        dismissWorkItem = nil
        guard let panel = activePanel else { return }
        activePanel = nil
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.2
            panel.animator().alphaValue = 0
        }, completionHandler: {
            Task { @MainActor in
                panel.orderOut(nil)
                panel.contentViewController = nil
                panel.close()
            }
        })
    }
}

private struct HUDToastView: View {
    let title: String
    let subtitle: String?
    let icon: String
    let accent: Color
    let actionTitle: String?
    let onAction: () -> Void
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(accent)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(StudioTheme.inkPrimary)
                    .lineLimit(1)
                if let subtitle = subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(StudioTheme.inkSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 4)

            if let actionTitle = actionTitle {
                Button(actionTitle) {
                    onAction()
                }
                .buttonStyle(.plain)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(accent, in: RoundedRectangle(cornerRadius: 6))
            }

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(StudioTheme.inkMuted)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(minWidth: 260, maxWidth: 380)
        .background(AdaptiveFrostSurface(cornerRadius: 12))
    }
}
