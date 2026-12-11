import AppKit
import MacKitCore

/// 앱이 앞으로 올 때마다 규칙 표의 입력기로 바꾼다(기본: Ghostty -> ABC).
final class AppInputRuleFeature: Feature {
    let id = "appInputRule"
    let title = "앱별 입력기 (Ghostty → ABC)"
    let requiredPermissions: Set<Permission> = []
    let status: FeatureStatus = .on(nil)

    private let rules = AppInputRule.defaults
    private var token: NSObjectProtocol?
    private var context: FeatureContext?

    func start(context: FeatureContext) {
        self.context = context
        token = context.appWatcher.observeActivation { [weak self] app in
            guard let self, let source = AppInputRule.inputSource(for: app.bundleIdentifier, in: self.rules) else { return }
            self.context?.inputSources.select(source)
        }
    }

    func stop(completion: @escaping () -> Void) {
        if let token { context?.appWatcher.removeObserver(token) }
        token = nil
        completion()
    }
}
