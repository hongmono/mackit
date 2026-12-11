import AppKit

private final class MenuAction: NSObject {
    let handler: () -> Void
    init(_ handler: @escaping () -> Void) { self.handler = handler }
    @objc func fire() { handler() }
}

extension NSMenuItem {
    /// 클로저를 실행하는 메뉴 항목. 클로저 보관 객체는 항목이 들고 있다.
    static func action(_ title: String, key: String = "", checked: Bool = false, enabled: Bool = true,
                       handler: @escaping () -> Void) -> NSMenuItem {
        let target = MenuAction(handler)
        let item = NSMenuItem(title: title, action: #selector(MenuAction.fire), keyEquivalent: key)
        item.target = target
        item.representedObject = target
        item.state = checked ? .on : .off
        item.isEnabled = enabled
        return item
    }

    static func label(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }
}
