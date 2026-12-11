import AppKit
import MacKitCore

/// `MacKit --snapshot <page> <out.png> [dark]` 는 설정 창 한 페이지를 PNG 로 쓰고 끝낸다.
/// 기능도 hidutil 도 시작하지 않고, 설정은 따로 만든 임시 저장소를 쓰므로 실제 설정을 건드리지 않는다.
/// 화면 기록 권한 없이 창 내용만 그린다.
enum Snapshot {
    struct Request {
        let page: SettingsPage
        let path: String
        let dark: Bool
    }

    static func request(from arguments: [String]) -> Request? {
        guard let i = arguments.firstIndex(of: "--snapshot"), arguments.count > i + 2,
              let page = SettingsPage(rawValue: arguments[i + 1]) else { return nil }
        return Request(page: page, path: arguments[i + 2], dark: arguments.count > i + 3 && arguments[i + 3] == "dark")
    }

    static let suite = "com.hongmono.mackit.snapshot"

    /// 견본 설정을 담은 임시 UserDefaults.
    static func makeStore() -> SettingsStore {
        UserDefaults().removePersistentDomain(forName: suite)
        let defaults = UserDefaults(suiteName: suite)!
        let store = SettingsStore(defaults: defaults)
        store.keyRemapRules = KeyRemapRule.defaults + [KeyRemapRule(from: HIDKey(usage: 0x39), to: HIDKey(usage: 0xE0))]
        store.tipTapDisabledBundleIDs = ["com.apple.finder"]
        store.tipTapEdgeFilter = true
        return store
    }

    static func run(_ request: Request, model: SettingsModel) {
        model.page = request.page
        let window = SettingsWindowController.makeWindow(model: model)
        window.appearance = NSAppearance(named: request.dark ? .darkAqua : .aqua)
        // 긴 페이지가 한 장에 다 보이도록 키운다.
        window.allowsOversize = true
        window.setFrame(NSRect(x: 80, y: -200, width: 780, height: request.page == .hud ? 1300 : request.page == .tipTap ? 900 : 700), display: true)
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            var code: Int32 = 1
            if let view = window.contentView?.superview, let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                view.cacheDisplay(in: view.bounds, to: rep)
                if (try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: request.path))) != nil {
                    code = 0
                }
            }
            UserDefaults().removePersistentDomain(forName: suite)
            exit(code)
        }
    }
}
