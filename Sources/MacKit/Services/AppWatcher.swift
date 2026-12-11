import AppKit
import MacKitCore

final class AppWatcher: AppWatching {
    var frontmostBundleID: String? { NSWorkspace.shared.frontmostApplication?.bundleIdentifier }
    var frontmostApp: NSRunningApplication? { NSWorkspace.shared.frontmostApplication }

    /// 앱이 앞으로 올 때마다 handler 를 부른다. 돌려받은 토큰을 removeObserver 에 넘겨 해제한다.
    func observeActivation(_ handler: @escaping (NSRunningApplication) -> Void) -> NSObjectProtocol {
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            handler(app)
        }
    }

    func removeObserver(_ token: NSObjectProtocol) {
        NSWorkspace.shared.notificationCenter.removeObserver(token)
    }
}
