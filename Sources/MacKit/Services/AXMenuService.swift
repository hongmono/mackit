import ApplicationServices
import MacKitCore

/// 앱 메뉴에서 제목이 맞는 항목을 눌러 준다. 찾은 경로를 pid·방향별로 캐시하고, 실패하면 버린다.
/// 큐 하나에서만 부른다(TabSwitcher 의 직렬 큐).
final class AXMenuService {
    private struct Key: Hashable {
        var pid: pid_t
        var direction: TabDirection
    }

    private static let timeout: Float = 0.2
    private static let maxDepth = 5
    private var cache: [Key: [Int]] = [:]

    func invalidate(pid: pid_t) {
        cache = cache.filter { $0.key.pid != pid }
    }

    func press(pid: pid_t, direction: TabDirection, titles: Set<String>) -> Bool {
        guard AXIsProcessTrusted() else { return false }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, Self.timeout)
        var bar: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXMenuBarAttribute as CFString, &bar) == .success,
              let bar else {
            cache[Key(pid: pid, direction: direction)] = nil
            return false
        }
        let menuBar = bar as! AXUIElement
        let key = Key(pid: pid, direction: direction)

        if let path = cache[key] {
            if let item = resolve(path, from: menuBar), matches(item, titles),
               AXUIElementPerformAction(item, kAXPressAction as CFString) == .success {
                return true
            }
            cache[key] = nil
        }
        guard let (item, path) = search(menuBar, titles: titles, path: [], depth: 0) else { return false }
        guard AXUIElementPerformAction(item, kAXPressAction as CFString) == .success else { return false }
        cache[key] = path
        return true
    }

    private func resolve(_ path: [Int], from root: AXUIElement) -> AXUIElement? {
        var element = root
        for index in path {
            guard let children = children(of: element), children.indices.contains(index) else { return nil }
            element = children[index]
        }
        return element
    }

    private func search(_ element: AXUIElement, titles: Set<String>, path: [Int], depth: Int) -> (AXUIElement, [Int])? {
        guard depth < Self.maxDepth, let items = children(of: element) else { return nil }
        for (index, item) in items.enumerated() {
            if matches(item, titles) { return (item, path + [index]) }
            if let found = search(item, titles: titles, path: path + [index], depth: depth + 1) { return found }
        }
        return nil
    }

    private func matches(_ item: AXUIElement, _ titles: Set<String>) -> Bool {
        guard let title = string(item, kAXTitleAttribute), titles.contains(title) else { return false }
        return bool(item, kAXEnabledAttribute)
    }

    private func children(of element: AXUIElement) -> [AXUIElement]? {
        var children: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &children) == .success else { return nil }
        return children as? [AXUIElement]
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
