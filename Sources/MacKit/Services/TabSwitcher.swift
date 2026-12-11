import AppKit
import MacKitCore

/// 탭 전환 실행. 순서는 원본 그대로 Codex 단축키 -> 메뉴 항목 -> ⌃Tab / ⌃⇧Tab.
final class TabSwitcher {
    private let queue = DispatchQueue(label: "com.hongmono.mackit.tabswitcher")
    private let axMenu = AXMenuService()
    private let settings: SettingsStore

    init(settings: SettingsStore) {
        self.settings = settings
    }

    func moveTab(_ direction: TabDirection) {
        let app = NSWorkspace.shared.frontmostApplication
        let pid = app?.processIdentifier
        let strategy = TabStrategyTable.strategy(for: app?.bundleIdentifier)
        let keys = KeySender(delay: settings.tipTapTuning.keyEventDelay)
        let titles = TabMenuTitles.titles(for: direction, extra: settings.extraTabMenuTitles(for: direction))
        queue.async { [axMenu] in
            switch strategy {
            case .commandShiftBrackets:
                keys.commandShiftBracket(direction)
            case .menuThenControlTab:
                if let pid, axMenu.press(pid: pid, direction: direction, titles: titles) { return }
                keys.controlTab(direction)
            }
        }
    }

    /// 앱이 바뀌거나 메뉴가 달라졌을 수 있을 때 그 앱의 경로 캐시를 버린다.
    func invalidateMenuCache(pid: pid_t) {
        queue.async { [axMenu] in axMenu.invalidate(pid: pid) }
    }
}
