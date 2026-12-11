import AppKit
import MacKitCore
import SwiftUI

enum KeySide { case from, to }

/// 키를 고르는 자리. 저장된 규칙의 한쪽이거나, 아직 추가하지 않은 새 규칙의 한쪽이다.
enum ChipTarget: Hashable {
    case rule(Int, KeySide)
    case draft(KeySide)
}

/// 설정 창이 편집하는 값. SwiftUI 의 @State 는 명령줄 도구가 매크로를 펼치지 못해서 쓸 수 없으므로
/// 창의 상태를 이 @Observable 객체에 담는다. 값은 설정 저장소가 원본이고, 바꿀 때마다 저장소와 기능에 알린다.
@Observable
final class SettingsModel {
    @ObservationIgnored let settings: SettingsStore
    @ObservationIgnored let registry: FeatureRegistry
    @ObservationIgnored let context: FeatureContext
    /// 스냅샷용. 기능을 시작하지 않았으므로 상태 문구와 최근 인식은 견본을 보여 준다.
    @ObservationIgnored let isPreview: Bool

    var page: SettingsPage
    var search = ""
    /// 기능 상태처럼 저장소 밖에서 바뀌는 값을 다시 그리게 하는 번호.
    var revision = 0

    var rules: [KeyRemapRule] = []
    var hud = HUDStyle()
    var appRules: [AppInputRule] = []
    var disabledApps: [String] = []
    var preset = TipTapPreset.original
    var edgeFilter = false
    var sources: [InputSourceInfo] = []
    var lastExternalApp: NSRunningApplication?

    var chooser: ChipTarget?
    var chooserSearch = ""
    var recording = false
    var recorderNotice: String?
    var ruleNotice: String?
    var drafting = false
    var draftFrom: HIDKey?
    var draftTo: HIDKey?

    @ObservationIgnored private var monitor: Any?
    @ObservationIgnored private var suspendedForRecording = false
    @ObservationIgnored private var activationToken: NSObjectProtocol?

    init(registry: FeatureRegistry, context: FeatureContext, page: SettingsPage = .general, isPreview: Bool = false) {
        self.registry = registry
        self.context = context
        self.settings = context.settings
        self.page = page
        self.isPreview = isPreview
        lastExternalApp = Self.external(context.appWatcher.frontmostApp)
        if !isPreview {
            activationToken = context.appWatcher.observeActivation { [weak self] app in
                if let app = Self.external(app) { self?.lastExternalApp = app }
            }
        }
        reload()
    }

    private static func external(_ app: NSRunningApplication?) -> NSRunningApplication? {
        guard let app, app.bundleIdentifier != Bundle.main.bundleIdentifier, app.bundleIdentifier != nil else { return nil }
        return app
    }

    var keyRemap: KeyRemapFeature? { registry.feature(KeyRemapFeature.self) }
    var tipTap: TipTapFeature? { registry.feature(TipTapFeature.self) }

    /// 저장소에서 다시 읽는다. 창을 열 때와 메뉴에서 값이 바뀌었을 수 있는 때 부른다.
    func reload() {
        rules = settings.keyRemapRules
        hud = settings.hudStyle
        appRules = settings.appInputRules
        disabledApps = settings.tipTapDisabledBundleIDs
        preset = settings.tipTapPreset
        edgeFilter = settings.tipTapEdgeFilter
        sources = context.inputSources.enabledSources()
        revision += 1
    }

    func go(to next: SettingsPage) {
        guard next != page else { return }
        closeChooser()
        drafting = false
        page = next
    }

    func windowClosed() {
        closeChooser()
        drafting = false
    }

    // MARK: 기능

    func statusText(_ feature: Feature) -> String {
        if isPreview { return registry.isEnabled(feature) ? "켜짐" : "꺼짐" }
        return registry.status(of: feature).text
    }

    func setEnabled(_ feature: Feature, _ on: Bool) {
        registry.setEnabled(feature, on)
        revision += 1
    }

    // MARK: 키 매핑

    /// 규칙 목록을 저장하고 적용한다. 같은 원본 키가 겹치면 거절한다.
    @discardableResult
    func setRules(_ new: [KeyRemapRule]) -> Bool {
        if let error = KeyRemapRules.issues(in: new).first(where: \.isError) {
            ruleNotice = error.message
            return false
        }
        ruleNotice = nil
        rules = new
        settings.keyRemapRules = new
        keyRemap?.rulesDidChange()
        return true
    }

    func deleteRule(at index: Int) {
        guard rules.indices.contains(index) else { return }
        var next = rules
        next.remove(at: index)
        setRules(next)
    }

    func resetRules() { setRules(KeyRemapRule.defaults) }

    func key(at target: ChipTarget) -> HIDKey? {
        switch target {
        case .rule(let i, let side):
            guard rules.indices.contains(i) else { return nil }
            return side == .from ? rules[i].from : rules[i].to
        case .draft(let side): return side == .from ? draftFrom : draftTo
        }
    }

    func choose(_ key: HIDKey, for target: ChipTarget) {
        switch target {
        case .rule(let i, let side):
            guard rules.indices.contains(i) else { return }
            var next = rules
            if side == .from { next[i].from = key } else { next[i].to = key }
            if setRules(next) { closeChooser() }
        case .draft(let side):
            if side == .from { draftFrom = key } else { draftTo = key }
            ruleNotice = nil
            closeChooser()
        }
    }

    var draftRule: KeyRemapRule? {
        guard let from = draftFrom, let to = draftTo else { return nil }
        return KeyRemapRule(from: from, to: to)
    }

    func startDraft() {
        drafting = true
        draftFrom = nil
        draftTo = nil
        ruleNotice = nil
    }

    func cancelDraft() {
        drafting = false
        ruleNotice = nil
        closeChooser()
    }

    func commitDraft() {
        guard let rule = draftRule else { return }
        if setRules(rules + [rule]) { drafting = false }
    }

    func openChooser(_ target: ChipTarget) {
        closeChooser()
        chooser = target
    }

    func closeChooser() {
        stopRecording()
        chooser = nil
        chooserSearch = ""
        recorderNotice = nil
    }

    // MARK: 키 녹음

    /// 물리 키가 그대로 들어오도록 내 매핑을 빼고, 빼기가 끝나면 키 입력을 기다린다.
    func startRecording() {
        guard !recording, chooser != nil else { return }
        recording = true
        recorderNotice = nil
        guard let keyRemap else { installMonitor(); return }
        suspendedForRecording = true
        keyRemap.setSuspended(true) { [weak self] in self?.installMonitor() }
    }

    /// 어떤 경로로 끝나든(고름, Esc, 팝오버 닫힘, 페이지 이동, 창 닫힘) 매핑을 되돌린다.
    func stopRecording() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        recording = false
        if suspendedForRecording {
            suspendedForRecording = false
            keyRemap?.setSuspended(false)
        }
    }

    private func installMonitor() {
        guard recording, monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            self?.recorded(event)
            return nil
        }
    }

    private func recorded(_ event: NSEvent) {
        guard let target = chooser else { stopRecording(); return }
        if event.type == .keyDown {
            if event.isARepeat { return }
            let plain = event.modifierFlags.intersection([.command, .option, .control, .shift]).isEmpty
            if event.keyCode == 0x35, plain { stopRecording(); return }
        } else {
            // 수정키는 누를 때와 뗄 때 모두 오므로 자기 비트가 켜진 누름만 받는다(Caps Lock 은 누름만 온다).
            let down = KeyCatalog.deviceMask(forKeyCode: event.keyCode).map { UInt64(event.modifierFlags.rawValue) & $0 != 0 }
            guard event.keyCode == KeyCatalog.capsLockKeyCode || down == true else { return }
        }
        guard let key = KeyCatalog.key(forKeyCode: event.keyCode) else {
            recorderNotice = "이 키는 매핑으로 표현할 수 없습니다 (fn 등). 목록에서 고르세요"
            return
        }
        stopRecording()
        choose(key, for: target)
    }

    // MARK: HUD

    func hudBinding<T>(_ keyPath: WritableKeyPath<HUDStyle, T>) -> Binding<T> {
        Binding(get: { self.hud[keyPath: keyPath] }, set: { value in
            var next = self.hud
            next[keyPath: keyPath] = value
            self.setHUD(next)
        })
    }

    func setHUD(_ style: HUDStyle) {
        hud = style
        settings.hudStyle = style
    }

    func setLabel(_ text: String, for id: String) {
        var next = hud
        next.setLabel(text, for: id)
        setHUD(next)
    }

    /// 설정한 모양 그대로 실제 HUD 를 띄운다.
    func previewHUD() {
        context.hud.show(hud.label(for: InputSourceID.korean), style: hud, on: FocusedScreen.current())
    }

    // MARK: 앱별 입력기

    func setAppRules(_ next: [AppInputRule]) {
        appRules = next
        settings.appInputRules = next
    }

    func setInputSource(_ id: String, forApp bundleID: String) {
        setAppRules(AppInputRule.upserting(AppInputRule(bundleID: bundleID, inputSourceID: id), into: appRules))
    }

    func addAppRule(_ bundleID: String) {
        guard !appRules.contains(where: { $0.bundleID == bundleID }) else { return }
        setInputSource(InputSourceID.english, forApp: bundleID)
    }

    func removeAppRule(_ bundleID: String) {
        setAppRules(appRules.filter { $0.bundleID != bundleID })
    }

    // MARK: TipTap

    func setPreset(_ value: TipTapPreset) {
        preset = value
        settings.tipTapPreset = value
        tipTap?.applyTuning()
    }

    func setEdgeFilter(_ on: Bool) {
        edgeFilter = on
        settings.tipTapEdgeFilter = on
        tipTap?.applyTuning()
    }

    func setTipTapDisabled(_ disabled: Bool, for bundleID: String) {
        settings.setTipTapDisabled(disabled, for: bundleID)
        disabledApps = settings.tipTapDisabledBundleIDs
        tipTap?.resetRecognizer()
    }

    var recentRecognitions: [TipTapFeature.Recognized] {
        if isPreview {
            let now = Date()
            return [
                .init(date: now, direction: .right, appName: "Ghostty"),
                .init(date: now.addingTimeInterval(-9), direction: .left, appName: "Safari"),
                .init(date: now.addingTimeInterval(-31), direction: .right, appName: "Safari"),
            ]
        }
        return tipTap?.recent ?? []
    }

    // MARK: 앱 목록

    /// 메뉴바 앱이 아닌 실행 중 앱(MacKit 제외), 이름순.
    func runningApps(excluding bundleIDs: [String]) -> [NSRunningApplication] {
        NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && $0.bundleIdentifier != nil
                && $0.bundleIdentifier != Bundle.main.bundleIdentifier && !bundleIDs.contains($0.bundleIdentifier ?? "") }
            .sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }
    }
}
