import AppKit
import MacKitCore

/// 키 보내기. 일부 브라우저는 modifier key-up 에서 탭 이동을 확정하므로 실제 키보드 순서로 보낸다.
struct KeySender {
    private enum Key {
        static let command: CGKeyCode = 55, shift: CGKeyCode = 56, control: CGKeyCode = 59
        static let tab: CGKeyCode = 48, leftBracket: CGKeyCode = 33, rightBracket: CGKeyCode = 30
    }

    /// 키 이벤트 사이 간격(초)
    var delay: Double

    func commandShiftBracket(_ direction: TabDirection) {
        stroke(modifiers: [(Key.command, .maskCommand), (Key.shift, .maskShift)],
               key: direction == .left ? Key.leftBracket : Key.rightBracket)
    }

    func controlTab(_ direction: TabDirection) {
        if direction == .left {
            stroke(modifiers: [(Key.control, .maskControl), (Key.shift, .maskShift)], key: Key.tab)
        } else {
            stroke(modifiers: [(Key.control, .maskControl)], key: Key.tab)
        }
    }

    private func stroke(modifiers: [(CGKeyCode, CGEventFlags)], key: CGKeyCode) {
        let source = CGEventSource(stateID: .hidSystemState)
        var flags: CGEventFlags = []
        let pause = useconds_t(delay * 1_000_000)

        func post(_ event: CGEvent?, flags: CGEventFlags, type: CGEventType? = nil) {
            guard let event else { return }
            event.flags = flags
            if let type { event.type = type }
            event.post(tap: .cgSessionEventTap)
            usleep(pause)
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
}
