import AppKit
import MacKitCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var registry: FeatureRegistry!
    private var menu: MenuController!
    private var permissions: PermissionService!
    private var settingsWindow: SettingsWindowController!
    private var signalSources: [DispatchSourceSignal] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        let snapshot = Snapshot.request(from: CommandLine.arguments)
        let settings = snapshot == nil ? SettingsStore() : Snapshot.makeStore()
        permissions = PermissionService()
        let context = FeatureContext(
            settings: settings, permissions: permissions, appWatcher: AppWatcher(),
            inputSources: InputSourceService(), hud: HUDPresenter(settings: settings), hidutil: HidutilService(),
            tabSwitcher: TabSwitcher(settings: settings))
        registry = FeatureRegistry(features: [
            KeyRemapFeature(), InputSourceHUDFeature(), AppInputRuleFeature(), TipTapFeature(),
        ], context: context)

        if let snapshot {
            Snapshot.run(snapshot, model: SettingsModel(registry: registry, context: context, isPreview: true))
            return
        }

        settingsWindow = SettingsWindowController(model: SettingsModel(registry: registry, context: context))
        menu = MenuController(registry: registry, permissions: permissions) { [weak self] in self?.settingsWindow.show() }
        installMainMenu()

        permissions.start()
        registry.startAll()

        for sig in [SIGTERM, SIGINT] {
            signal(sig, SIG_IGN)
            let src = DispatchSource.makeSignalSource(signal: sig, queue: .main)
            src.setEventHandler { [weak self] in self?.terminateFromSignal() }
            src.resume()
            signalSources.append(src)
        }
        log.info("MacKit started, accessibility trusted=\(self.permissions.isTrusted, privacy: .public)")
    }

    /// 앱을 다시 열면(Finder, Spotlight) 창이 없는 메뉴바 앱이라 설정을 보여 준다.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settingsWindow?.show()
        return false
    }

    /// 메뉴바 앱은 주 메뉴가 없어 설정 창의 글자 입력칸에서 ⌘C, ⌘V 같은 편집 단축키가 듣지 않는다. 편집 메뉴만 둔다.
    private func installMainMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(NSMenuItem(title: "MacKit 종료", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        appItem.submenu = appMenu
        main.addItem(appItem)

        let editItem = NSMenuItem()
        let edit = NSMenu(title: "편집")
        for (title, action, key) in [
            ("실행 취소", Selector(("undo:")), "z"), ("다시 실행", Selector(("redo:")), "Z"),
            ("오려두기", #selector(NSText.cut(_:)), "x"), ("복사", #selector(NSText.copy(_:)), "c"),
            ("붙여넣기", #selector(NSText.paste(_:)), "v"), ("전체 선택", #selector(NSText.selectAll(_:)), "a"),
        ] {
            edit.addItem(NSMenuItem(title: title, action: action, keyEquivalent: key))
        }
        editItem.submenu = edit
        main.addItem(editItem)

        let windowItem = NSMenuItem()
        let window = NSMenu(title: "윈도우")
        window.addItem(NSMenuItem(title: "닫기", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"))
        windowItem.submenu = window
        main.addItem(windowItem)
        NSApp.mainMenu = main
    }

    /// 신호로 받은 종료는 NSApp.terminate가 끝나지 않는 경우가 있어 정리 후 직접 끝낸다.
    private func terminateFromSignal() {
        registry.stopAll { exit(0) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { exit(0) }
    }

    /// 매핑 제거가 백그라운드 큐에서 끝날 때까지 종료를 미룬다. 3초 안에 안 끝나면 그냥 종료한다.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        var replied = false
        let reply = {
            guard !replied else { return }
            replied = true
            NSApp.reply(toApplicationShouldTerminate: true)
        }
        registry.stopAll(completion: reply)
        DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: reply)
        return .terminateLater
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
