import AppKit
import MacKitCore

/// 입력기가 바뀌면 포커스 창이 있는 화면에 HUD 를 띄운다. 같은 입력기 반복은 무시한다.
final class InputSourceHUDFeature: Feature {
    let id = "inputSourceHUD"
    let title = "입력 소스 HUD"
    let requiredPermissions: Set<Permission> = []
    let status: FeatureStatus = .on(nil)

    private var token: NSObjectProtocol?
    private var lastShownID: String?
    private var context: FeatureContext?

    func start(context: FeatureContext) {
        self.context = context
        lastShownID = nil
        token = context.inputSources.observeChanges { [weak self] in self?.inputSourceChanged() }
    }

    func stop(completion: @escaping () -> Void) {
        if let token { context?.inputSources.removeObserver(token) }
        token = nil
        context?.hud.hide()
        completion()
    }

    private func inputSourceChanged() {
        guard let context, let id = context.inputSources.currentID(), id != lastShownID else { return }
        lastShownID = id
        context.hud.show(InputSourceLabel.text(for: id), on: FocusedScreen.current())
    }
}
