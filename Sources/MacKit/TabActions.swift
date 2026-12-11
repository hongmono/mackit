import AppKit
import ApplicationServices
import MacKitCore

/// 탭 전환 실행. 시스템 동작 순서: Codex 단축키 -> 메뉴 항목 -> ctrl(+shift)+tab.
final class TabActions {
    private static let codexBundleID = "com.openai.codex"
    private static let keyEventDelay: useconds_t = 10_000
    private static let menuTitles: [TabDirection: Set<String>] = [
        .left: ["이전 탭 선택", "이전 탭 보기", "Select Previous Tab", "Show Previous Tab"],
        .right: ["다음 탭 선택", "다음 탭 보기", "Select Next Tab", "Show Next Tab"],
    ]

    private enum Key {
        static let command: CGKeyCode = 55, shift: CGKeyCode = 56, control: CGKeyCode = 59
        static let tab: CGKeyCode = 48, leftBracket: CGKeyCode = 33, rightBracket: CGKeyCode = 30
    }

    private let queue = DispatchQueue(label: "com.hongmono.mackit.tabactions")

    func moveTab(_ direction: TabDirection) {
        let app = NSWorkspace.shared.frontmostApplication
        let bundleID = app?.bundleIdentifier
        let pid = app?.processIdentifier
        queue.async { [self] in
            if bundleID == Self.codexBundleID {
                keyStroke(modifiers: [(Key.command, .maskCommand), (Key.shift, .maskShift)],
                          key: direction == .left ? Key.leftBracket : Key.rightBracket)
                return
            }
            if let pid, selectFromMenu(pid: pid, titles: Self.menuTitles[direction] ?? []) { return }
            if direction == .left {
                keyStroke(modifiers: [(Key.control, .maskControl), (Key.shift, .maskShift)], key: Key.tab)
            } else {
                keyStroke(modifiers: [(Key.control, .maskControl)], key: Key.tab)
            }
        }
    }

    /// 일부 브라우저는 modifier key-up 에서 탭 이동을 확정하므로 실제 키보드 순서로 보낸다.
    private func keyStroke(modifiers: [(CGKeyCode, CGEventFlags)], key: CGKeyCode) {
        let source = CGEventSource(stateID: .hidSystemState)
        var flags: CGEventFlags = []

        func post(_ event: CGEvent?, flags: CGEventFlags, type: CGEventType? = nil) {
            guard let event else { return }
            event.flags = flags
            if let type { event.type = type }
            event.post(tap: .cgSessionEventTap)
            usleep(Self.keyEventDelay)
        }

        for (code, flag) in modifiers {
            flags.insert(flag)
            post(CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: true), flags: flags, type: .flagsChanged)
        }
        post(CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: true), flags: flags)
        post(CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: false), flags: flags)
        for (code, flag) in modifiers.reversed() {
            flags.remove(flag)
            post(CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: false), flags: flags, type: .flagsChanged)
        }
    }

    private func selectFromMenu(pid: pid_t, titles: Set<String>) -> Bool {
        guard AXIsProcessTrusted() else { return false }
        let app = AXUIElementCreateApplication(pid)
        var bar: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXMenuBarAttribute as CFString, &bar) == .success,
              let bar else { return false }
        return press(in: bar as! AXUIElement, titles: titles, depth: 0)
    }

    private func press(in element: AXUIElement, titles: Set<String>, depth: Int) -> Bool {
        guard depth < 5 else { return false }
        var children: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &children) == .success,
              let items = children as? [AXUIElement] else { return false }
        for item in items {
            if let title = string(item, kAXTitleAttribute), titles.contains(title), bool(item, kAXEnabledAttribute) {
                return AXUIElementPerformAction(item, kAXPressAction as CFString) == .success
            }
            if press(in: item, titles: titles, depth: depth + 1) { return true }
        }
        return false
    }

    private func string(_ el: AXUIElement, _ attr: String) -> String? {
        var v: CFTypeRef?
        guard AXUIElementCopyAttributeValue(el, attr as CFString, &v) == .success else { return nil }
        return v as? String
    }

    private func bool(_ el: AXUIElement, _ attr: String) -> Bool {
        var v: CFTypeRef?
        guard AXUIElementCopyAttributeValue(el, attr as CFString, &v) == .success else { return false }
        return (v as? Bool) ?? false
    }
}
