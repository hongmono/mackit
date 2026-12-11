import AppKit

/// 원본 hs.alert 모양(검정 75%, 글자 흰색 75%, 40pt, 0.5초 뒤 1초 페이드)의 HUD. 패널 하나를 재사용한다.
final class HUDPresenter {
    private let panel: NSPanel
    private let content = NSView()
    private let label = NSTextField(labelWithString: "")
    private var hideToken = 0

    init() {
        label.font = .systemFont(ofSize: 40)
        label.textColor = NSColor(white: 0.75, alpha: 0.75)
        content.wantsLayer = true
        content.layer?.backgroundColor = NSColor(white: 0, alpha: 0.75).cgColor
        content.layer?.cornerRadius = 27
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

    func show(_ text: String, on screen: NSScreen) {
        hideToken += 1
        let token = hideToken

        // 진행 중인 페이드를 즉시 멈추고 불투명으로 되돌린다.
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0
            panel.animator().alphaValue = 1
        })

        label.stringValue = text
        label.sizeToFit()
        let pad: CGFloat = 20
        let size = NSSize(width: label.frame.width + pad * 2, height: label.frame.height + pad * 2)
        label.frame.origin = NSPoint(x: pad, y: pad)
        let origin = NSPoint(x: screen.frame.midX - size.width / 2, y: screen.frame.midY - size.height / 2)
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        panel.orderFrontRegardless()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self, token == self.hideToken else { return }
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 1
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
}
