import AppKit
import MacKitCore

/// 앱이 앞으로 올 때마다 설정한 규칙의 입력기로 바꾼다(기본: Ghostty -> ABC). 규칙은 이벤트 때마다 설정에서 읽는다.
final class AppInputRuleFeature: Feature {
    let id = "appInputRule"
    let title = "앱별 입력기"
    let requiredPermissions: Set<Permission> = []
    let status: FeatureStatus = .on(nil)

    private var token: NSObjectProtocol?
    private var context: FeatureContext?

    func start(context: FeatureContext) {
        self.context = context
        token = context.appWatcher.observeActivation { [weak self] app in
            guard let self, let context = self.context,
                  let source = AppInputRule.inputSource(for: app.bundleIdentifier, in: context.settings.appInputRules) else { return }
            context.inputSources.select(source)
        }
    }

    func stop(completion: @escaping () -> Void) {
        if let token { context?.appWatcher.removeObserver(token) }
        token = nil
        completion()
    }
}
