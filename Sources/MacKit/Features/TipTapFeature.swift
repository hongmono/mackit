import AppKit
import MacKitCore

/// TipTap 탭 전환. TouchSource -> (끄기 목록 거르기) -> TipTapRecognizer -> TabSwitcher.
final class TipTapFeature: Feature {
    let id = "tipTap"
    let title = "TipTap 탭 전환"
    let requiredPermissions: Set<Permission> = [.accessibility]
    private(set) var status: FeatureStatus = .off

    struct Recognized {
        var date: Date
        var direction: TabDirection
        var appName: String
    }

    private var context: FeatureContext?
    private var source: TouchSource?
    private var recognizer: TipTapRecognizer?
    private var recorder: TraceRecorder?
    private(set) var recent: [Recognized] = []
    private var observers: [(center: NotificationCenter, token: NSObjectProtocol)] = []
    private var activationToken: NSObjectProtocol?

    func start(context: FeatureContext) {
        self.context = context
        let settings = context.settings
        let recognizer = TipTapRecognizer(tuning: settings.tipTapTuning)
        let pipeline = TipTapPipeline(
            recognizer: recognizer, appWatcher: context.appWatcher,
            disabledBundleIDs: { Set(settings.tipTapDisabledBundleIDs) },
            onRecognized: { [weak self] direction in self?.recognized(direction) })
        self.recognizer = recognizer

        let source = EventTapService()
        source.onTouches = { [weak self] samples in
            self?.recorder?.append(samples)
            pipeline.handle(samples)
        }
        source.onInterrupted = { [weak self] in self?.recognizer?.reset() }
        self.source = source
        status = source.start() ? .on(nil) : .failed("이벤트 탭을 만들 수 없음")

        let resetOnNotification: (NotificationCenter, [NSNotification.Name]) -> Void = { [weak self] center, names in
            for name in names {
                let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                    self?.recognizer?.reset()
                }
                self?.observers.append((center, token))
            }
        }
        resetOnNotification(NSWorkspace.shared.notificationCenter, [
            NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification,
            NSWorkspace.sessionDidResignActiveNotification, NSWorkspace.sessionDidBecomeActiveNotification,
            NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification,
        ])
        resetOnNotification(DistributedNotificationCenter.default(), [
            NSNotification.Name("com.apple.screenIsLocked"), NSNotification.Name("com.apple.screenIsUnlocked"),
        ])
        let tabSwitcher = context.tabSwitcher
        activationToken = context.appWatcher.observeActivation { app in
            tabSwitcher.invalidateMenuCache(pid: app.processIdentifier)
        }
    }

    func stop(completion: @escaping () -> Void) {
        source?.stop()
        source = nil
        for (center, token) in observers { center.removeObserver(token) }
        observers = []
        if let activationToken { context?.appWatcher.removeObserver(activationToken) }
        activationToken = nil
        stopRecording()
        recognizer = nil
        status = .off
        completion()
    }

    private func recognized(_ direction: TabDirection) {
        guard let context else { return }
        let name = context.appWatcher.frontmostApp?.localizedName ?? "?"
        recent.insert(Recognized(date: Date(), direction: direction, appName: name), at: 0)
        if recent.count > 10 { recent.removeLast(recent.count - 10) }
        context.tabSwitcher.moveTab(direction)
    }

    func applyTuning() {
        guard let context else { return }
        recognizer?.tuning = context.settings.tipTapTuning
        recognizer?.reset()
    }

    var isRecording: Bool { recorder != nil }
    var recordingFileName: String? { recorder?.url.lastPathComponent }

    func resetRecognizer() { recognizer?.reset() }

    func startRecording() {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd-HHmmss"
        do {
            recorder = try TraceRecorder(directory: LogLocation.traces, name: "trace-\(f.string(from: Date())).jsonl")
            log.info("trace recording started: \(self.recorder?.url.path ?? "", privacy: .public)")
        } catch {
            log.error("trace recording failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    func stopRecording() {
        guard let recorder else { return }
        recorder.close()
        log.info("trace recording stopped: \(recorder.url.path, privacy: .public)")
        self.recorder = nil
    }

    func menuItems() -> [NSMenuItem] {
        guard let context else { return [] }
        let settings = context.settings
        let sub = NSMenu()
        sub.autoenablesItems = false

        sub.addItem(.label("감도"))
        for preset in TipTapPreset.allCases {
            sub.addItem(.action(preset.title, checked: settings.tipTapPreset == preset) { [weak self] in
                settings.tipTapPreset = preset
                self?.applyTuning()
            })
        }
        sub.addItem(.action("가장자리 손바닥 거르기", checked: settings.tipTapEdgeFilter) { [weak self] in
            settings.tipTapEdgeFilter.toggle()
            self?.applyTuning()
        })
        sub.addItem(.separator())

        if let recorder {
            sub.addItem(.action("기록 중지 (\(recorder.url.lastPathComponent))") { [weak self] in self?.stopRecording() })
        } else {
            sub.addItem(.action("기록 시작") { [weak self] in self?.startRecording() })
        }
        sub.addItem(.separator())

        sub.addItem(.label("최근 인식"))
        if recent.isEmpty {
            sub.addItem(.label("  없음"))
        }
        let time = DateFormatter()
        time.dateFormat = "HH:mm:ss"
        for r in recent {
            sub.addItem(.label("  \(time.string(from: r.date))  \(r.direction == .left ? "← 왼쪽" : "오른쪽 →")  \(r.appName)"))
        }
        sub.addItem(.separator())

        if let app = context.appWatcher.frontmostApp, let bundleID = app.bundleIdentifier,
           bundleID != Bundle.main.bundleIdentifier {
            let name = app.localizedName ?? bundleID
            let disabled = settings.isTipTapDisabled(for: bundleID)
            sub.addItem(.action("현재 앱(\(name))에서 TipTap \(disabled ? "켜기" : "끄기")") { [weak self] in
                settings.setTipTapDisabled(!disabled, for: bundleID)
                self?.recognizer?.reset()
            })
        }

        let item = NSMenuItem(title: "TipTap 설정", action: nil, keyEquivalent: "")
        item.submenu = sub
        return [item]
    }
}
