import AppKit

/// 메뉴바 항목. 메뉴는 열릴 때마다 현재 상태로 새로 만든다.
final class MenuController: NSObject, NSMenuDelegate {
    private let statusItem: NSStatusItem
    private let registry: FeatureRegistry
    private let permissions: PermissionService
    private let openSettings: () -> Void

    init(registry: FeatureRegistry, permissions: PermissionService, openSettings: @escaping () -> Void) {
        self.registry = registry
        self.permissions = permissions
        self.openSettings = openSettings
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        statusItem.button?.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "MacKit")
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        menu.addItem(.label("손쉬운 사용 권한: \(permissions.isTrusted ? "허용됨" : "필요")"))
        for feature in registry.features {
            menu.addItem(.label("\(feature.title): \(registry.status(of: feature).text)"))
        }
        if !permissions.isTrusted {
            menu.addItem(.action("손쉬운 사용 권한 열기") { [permissions] in permissions.openSettings() })
        }
        menu.addItem(.separator())
        menu.addItem(.action("설정…", key: ",") { [openSettings] in openSettings() })
        menu.addItem(.separator())

        for feature in registry.features {
            menu.addItem(.action(feature.title, checked: registry.isEnabled(feature)) { [registry] in
                registry.setEnabled(feature, !registry.isEnabled(feature))
            })
        }
        for feature in registry.features where registry.isRunning(feature) {
            for item in feature.menuItems() { menu.addItem(item) }
        }
        menu.addItem(.separator())

        if !NSRunningApplication.runningApplications(withBundleIdentifier: "org.hammerspoon.Hammerspoon").isEmpty {
            menu.addItem(.label("경고: Hammerspoon 실행 중 (탭이 두 번 이동할 수 있음)"))
        }
        let login = NSMenuItem.action(
            LoginItemService.isInApplications ? "로그인 시 실행" : "로그인 시 실행 (/Applications 에서만)",
            checked: LoginItemService.isEnabled, enabled: LoginItemService.isInApplications
        ) { LoginItemService.toggle() }
        menu.addItem(login)
        menu.addItem(.action("로그 폴더 열기") {
            try? FileManager.default.createDirectory(at: LogLocation.directory, withIntermediateDirectories: true)
            NSWorkspace.shared.open(LogLocation.directory)
        })
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "종료", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }
}
