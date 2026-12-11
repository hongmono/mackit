import AppKit
import Carbon

/// 입력 소스 변경 HUD 와 Ghostty 활성화 시 ABC 전환.
final class InputSourceFeature {
    static let english = "com.apple.keylayout.ABC"
    static let korean = "com.apple.inputmethod.Korean.2SetKorean"

    private var lastShownID: String?
    private var panel: NSPanel?
    private var hideToken = 0

    func start() {
        DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
            object: nil, queue: .main, suspensionBehavior: .deliverImmediately
        ) { [weak self] _ in self?.inputSourceChanged() }

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            if app.localizedName == "Ghostty" || app.bundleIdentifier == "com.mitchellh.ghostty" {
                self?.select(Self.english)
            }
        }
    }

    static func currentID() -> String? {
        let src = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        guard let raw = TISGetInputSourceProperty(src, kTISPropertyInputSourceID) else { return nil }
        return Unmanaged<CFString>.fromOpaque(raw).takeUnretainedValue() as String
    }

    private func select(_ id: String) {
        let filter = [kTISPropertyInputSourceID as String: id] as CFDictionary
        guard let list = TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource],
              let src = list.first else {
            log.error("input source not found: \(id)")
            return
        }
        let status = TISSelectInputSource(src)
        log.info("select \(id) status=\(status)")
    }

    private func inputSourceChanged() {
        guard let id = Self.currentID() else { return }
        if id == lastShownID { return }
        lastShownID = id
        let text: String
        switch id {
        case Self.korean: text = " 🇰🇷 가나다 "
        case Self.english: text = " 🇺🇸 ABC "
        default: text = id
        }
        showHUD(text)
    }

    private func showHUD(_ text: String) {
        hideToken += 1
        let token = hideToken
        panel?.orderOut(nil)

        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: 40)
        label.textColor = NSColor(white: 0.75, alpha: 0.75)
        label.sizeToFit()

        let pad: CGFloat = 20
        let size = NSSize(width: label.frame.width + pad * 2, height: label.frame.height + pad * 2)
        let content = NSView(frame: NSRect(origin: .zero, size: size))
        content.wantsLayer = true
        content.layer?.backgroundColor = NSColor(white: 0, alpha: 0.75).cgColor
        content.layer?.cornerRadius = 27
        label.frame.origin = NSPoint(x: pad, y: pad)
        content.addSubview(label)

        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main ?? NSScreen.screens[0]
        let origin = NSPoint(x: screen.frame.midX - size.width / 2, y: screen.frame.midY - size.height / 2)

        let p = NSPanel(contentRect: NSRect(origin: origin, size: size),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.contentView = content
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = .screenSaver
        p.ignoresMouseEvents = true
        p.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        p.isReleasedWhenClosed = false
        p.alphaValue = 1
        p.orderFrontRegardless()
        panel = p

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self, token == self.hideToken else { return }
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 1
                p.animator().alphaValue = 0
            }, completionHandler: { [weak self] in
                guard let self, token == self.hideToken else { return }
                p.orderOut(nil)
            })
        }
    }
}
