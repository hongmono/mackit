import AppKit
import SwiftUI

/// 스냅샷에서만 화면보다 큰 창을 허용한다.
final class SettingsWindow: NSWindow {
    var allowsOversize = false

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        allowsOversize ? frameRect : super.constrainFrameRect(frameRect, to: screen)
    }
}

/// 설정 창 하나를 만들고 앞으로 가져온다. 메뉴바 앱이라 열 때 앱을 활성화한다.
final class SettingsWindowController: NSObject, NSWindowDelegate {
    private let model: SettingsModel
    private var window: NSWindow?

    init(model: SettingsModel) {
        self.model = model
    }

    func show() {
        model.reload()
        if window == nil {
            let window = Self.makeWindow(model: model)
            window.delegate = self
            self.window = window
        }
        if let window { place(window) }
        // 메뉴바 앱의 activate 는 macOS 14 부터 요청일 뿐이라 방금 닫힌 메뉴에 밀릴 수 있다. 앞으로 직접 올린다.
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
        window?.orderFrontRegardless()
        DispatchQueue.main.async { [weak self] in
            NSApp.activate()
            self?.window?.makeKeyAndOrderFront(nil)
            self?.window?.makeFirstResponder(nil)
        }
    }

    func windowWillClose(_ notification: Notification) {
        model.windowClosed()
    }

    static func makeWindow(model: SettingsModel) -> SettingsWindow {
        let window = SettingsWindow(contentViewController: NSHostingController(rootView: SettingsView(model: model)))
        window.title = "MacKit 설정"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        // 페이지가 신호등 단추 밑까지 사이드바와 제목 줄을 직접 그린다. 빈 툴바는 제목 줄 높이를 시스템 설정과 맞춘다.
        window.toolbar = NSToolbar()
        window.toolbarStyle = .unified
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
        window.setContentSize(NSSize(width: 780, height: 560))
        window.isReleasedWhenClosed = false
        return window
    }

    /// 화면이 여러 개면 마우스가 있는 화면 가운데에 연다. 이미 거기 있으면 그대로 둔다.
    private func place(_ window: NSWindow) {
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main else { return }
        if window.isVisible, window.screen == screen { return }
        let area = screen.visibleFrame, size = window.frame.size
        let y = min(area.maxY - size.height, area.midY - size.height / 2)
        window.setFrameOrigin(NSPoint(x: area.midX - size.width / 2, y: max(area.minY, y)))
    }
}
