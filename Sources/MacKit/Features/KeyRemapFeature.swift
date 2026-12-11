import AppKit
import IOKit.hid
import MacKitCore

/// 설정의 키 매핑 규칙 전체를 hidutil 로 적용한다. 내가 넣은 항목만 병합하고, 고치거나 끌 때와 종료할 때 내 항목만 뺀다.
final class KeyRemapFeature: Feature {
    let id = "keyRemap"
    let title = "키 매핑"
    let requiredPermissions: Set<Permission> = []
    private(set) var status: FeatureStatus = .off

    private var context: FeatureContext?
    private var manager: IOHIDManager?
    private var wakeToken: NSObjectProtocol?
    private var pending: DispatchWorkItem?
    private var running = false
    /// 키 녹음 중에는 물리 키가 그대로 들어오도록 내 매핑을 잠시 뺀다.
    private var suspended = false
    /// 내가 hidutil 에 넣었을 수 있는 항목. 반영이 확인돼야 새 목록으로 줄어든다.
    private var owned: [KeyMappingEntry] = []
    private var generation = 0

    func start(context: FeatureContext) {
        self.context = context
        running = true
        status = .on("적용 중")
        sync()
        wakeToken = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.scheduleSync() }
        watchKeyboards()
    }

    func stop(completion: @escaping () -> Void) {
        running = false
        suspended = false
        pending?.cancel()
        pending = nil
        if let wakeToken { NSWorkspace.shared.notificationCenter.removeObserver(wakeToken) }
        wakeToken = nil
        if let manager {
            IOHIDManagerUnscheduleFromRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
            IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        }
        manager = nil
        status = .off
        sync(completion: completion)
    }

    /// 설정에서 규칙이 바뀌었다.
    func rulesDidChange() { sync() }

    /// 녹음을 시작하거나 끝낼 때 부른다. 매핑을 빼거나 다시 넣는 일이 끝나면 completion 을 부른다.
    func setSuspended(_ value: Bool, completion: @escaping () -> Void = {}) {
        suspended = value
        sync(completion: completion)
    }

    /// 지금 있어야 할 항목(켜져 있고 녹음 중이 아닐 때만 규칙 전체)으로 한 번에 맞춘다.
    private func sync(completion: (() -> Void)? = nil) {
        guard let context else { completion?(); return }
        let wanted = running && !suspended ? KeyRemapRules.entries(context.settings.keyRemapRules) : []
        let old = owned
        if old.isEmpty && wanted.isEmpty { completion?(); return }
        owned = old + wanted.filter { !old.contains($0) }
        generation += 1
        let mine = generation
        context.hidutil.update(removing: old, adding: wanted) { [weak self] outcome in
            log.info("hidutil sync rules=\(wanted.count, privacy: .public): \(String(describing: outcome), privacy: .public)")
            defer { completion?() }
            guard let self else { return }
            if case .verified = outcome, mine == self.generation { self.owned = wanted }
            guard self.running else { return }
            switch outcome {
            case .verified(let services): self.status = .on("적용 확인, 서비스 \(services)개")
            case .failed(let reason): self.status = .failed(reason)
            }
        }
    }

    private func scheduleSync() {
        pending?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.sync() }
        pending = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: item)
    }

    private func watchKeyboards() {
        let m = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let match: [String: Int] = [
            kIOHIDDeviceUsagePageKey: Int(kHIDPage_GenericDesktop),
            kIOHIDDeviceUsageKey: Int(kHIDUsage_GD_Keyboard),
        ]
        IOHIDManagerSetDeviceMatching(m, match as CFDictionary)
        let ctx = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(m, { context, _, _, _ in
            guard let context else { return }
            Unmanaged<KeyRemapFeature>.fromOpaque(context).takeUnretainedValue().scheduleSync()
        }, ctx)
        IOHIDManagerScheduleWithRunLoop(m, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        IOHIDManagerOpen(m, IOOptionBits(kIOHIDOptionsTypeNone))
        manager = m
    }
}
