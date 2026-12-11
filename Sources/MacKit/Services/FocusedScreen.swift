import AppKit
import ApplicationServices

/// 포커스 창이 있는 화면. AX 로 못 읽으면 NSScreen.main.
enum FocusedScreen {
    static func current() -> NSScreen {
        let fallback = NSScreen.main ?? NSScreen.screens[0]
        guard AXIsProcessTrusted(), let frame = focusedWindowFrame() else { return fallback }
        // AX 좌표는 주 화면 왼쪽 위가 원점이고 y 가 아래로 늘어난다. Cocoa 는 왼쪽 아래 원점이다.
        let primaryHeight = NSScreen.screens[0].frame.height
        let center = NSPoint(x: frame.midX, y: primaryHeight - frame.midY)
        return NSScreen.screens.first { $0.frame.contains(center) } ?? fallback
    }

    private static func focusedWindowFrame() -> CGRect? {
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, 0.2)
        guard let app = element(system, kAXFocusedApplicationAttribute),
              let window = element(app, kAXFocusedWindowAttribute),
              let pos = axValue(window, kAXPositionAttribute, .cgPoint, CGPoint.self),
              let size = axValue(window, kAXSizeAttribute, .cgSize, CGSize.self) else { return nil }
        return CGRect(origin: pos, size: size)
    }

    private static func element(_ parent: AXUIElement, _ attribute: String) -> AXUIElement? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(parent, attribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    private static func axValue<T>(_ el: AXUIElement, _ attribute: String, _ type: AXValueType, _: T.Type) -> T? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(el, attribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        let result = UnsafeMutablePointer<T>.allocate(capacity: 1)
        defer { result.deallocate() }
        guard AXValueGetValue(value as! AXValue, type, result) else { return nil }
        return result.pointee
    }
}
