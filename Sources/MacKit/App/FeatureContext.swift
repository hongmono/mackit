import MacKitCore

/// 기능들이 공유하는 서비스 묶음.
struct FeatureContext {
    let settings: SettingsStore
    let permissions: PermissionService
    let appWatcher: AppWatcher
    let inputSources: InputSourceService
    let hud: HUDPresenter
    let hidutil: HidutilService
    let tabSwitcher: TabSwitcher
}
