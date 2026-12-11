import AppKit
import MacKitCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var registry: FeatureRegistry!
    private var menu: MenuController!
    private var permissions: PermissionService!
    private var signalSources: [DispatchSourceSignal] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        let settings = SettingsStore()
        permissions = PermissionService()
        let context = FeatureContext(
            settings: settings, permissions: permissions, appWatcher: AppWatcher(),
            inputSources: InputSourceService(), hud: HUDPresenter(settings: settings), hidutil: HidutilService(),
            tabSwitcher: TabSwitcher(settings: settings))
        registry = FeatureRegistry(features: [
            KeyRemapFeature(), InputSourceHUDFeature(), AppInputRuleFeature(), TipTapFeature(),
        ], context: context)
        menu = MenuController(registry: registry, permissions: permissions)

        permissions.start()
        registry.startAll()

        for sig in [SIGTERM, SIGINT] {
            signal(sig, SIG_IGN)
            let src = DispatchSource.makeSignalSource(signal: sig, queue: .main)
            src.setEventHandler { NSApp.terminate(nil) }
            src.resume()
            signalSources.append(src)
        }
        log.info("MacKit started, accessibility trusted=\(self.permissions.isTrusted, privacy: .public)")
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
