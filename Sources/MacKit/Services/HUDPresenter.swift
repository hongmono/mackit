import AppKit
import MacKitCore

/// 입력 소스 HUD. 모양은 보일 때마다 설정에서 읽는다. 패널 하나를 재사용한다.
final class HUDPresenter {
    private let settings: SettingsStore
    private let panel: NSPanel
    private let content = NSView()
    private let label = NSTextField(labelWithString: "")
    private var hideToken = 0

    init(settings: SettingsStore) {
        self.settings = settings
        content.wantsLayer = true
        content.addSubview(label)

        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.contentView = content
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .screenSaver
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        panel.isReleasedWhenClosed = false
    }

    /// 입력 소스 id 의 문구를 설정한 모양으로 띄운다.
    func show(inputSource id: String, on screen: NSScreen) {
        let style = settings.hudStyle
        show(style.label(for: id), style: style, on: screen)
    }

    func show(_ text: String, style: HUDStyle, on screen: NSScreen) {
        hideToken += 1
        let token = hideToken

        // 진행 중인 페이드를 즉시 멈추고 불투명으로 되돌린다.
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0
            panel.animator().alphaValue = 1
        })

        label.font = .systemFont(ofSize: style.fontSize, weight: style.fontWeight.nsWeight)
        label.textColor = style.textColor.nsColor.withAlphaComponent(style.textOpacity)
        label.stringValue = text
        label.sizeToFit()
        content.layer?.backgroundColor = style.backgroundColor.nsColor.withAlphaComponent(style.backgroundOpacity).cgColor
        content.layer?.cornerRadius = style.cornerRadius

        let pad = style.padding
        let size = NSSize(width: label.frame.width + pad * 2, height: label.frame.height + pad * 2)
        label.frame.origin = NSPoint(x: pad, y: pad)
        panel.setFrame(NSRect(origin: origin(of: size, style.position, on: screen), size: size), display: true)
        panel.orderFrontRegardless()

        DispatchQueue.main.asyncAfter(deadline: .now() + style.displaySeconds) { [weak self] in
            guard let self, token == self.hideToken else { return }
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = style.fadeSeconds
                self.panel.animator().alphaValue = 0
            }, completionHandler: { [weak self] in
                guard let self, token == self.hideToken else { return }
                self.panel.orderOut(nil)
            })
        }
    }

    func hide() {
        hideToken += 1
        panel.orderOut(nil)
    }

    private func origin(of size: NSSize, _ position: HUDPosition, on screen: NSScreen) -> NSPoint {
        let x = screen.frame.midX - size.width / 2
        switch position {
        case .center: return NSPoint(x: x, y: screen.frame.midY - size.height / 2)
        case .top: return NSPoint(x: x, y: screen.visibleFrame.maxY - size.height - 80)
        case .bottom: return NSPoint(x: x, y: screen.visibleFrame.minY + 80)
        }
    }
}
