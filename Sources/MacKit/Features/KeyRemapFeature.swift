import AppKit
import IOKit.hid
import MacKitCore

/// 오른쪽 Command(0xE7) -> F18(0x6D). 내 항목만 병합하고, 종료할 때 내 항목만 뺀다.
final class KeyRemapFeature: Feature {
    let id = "keyRemap"
    let title = "오른쪽 Command → F18"
    let requiredPermissions: Set<Permission> = []
    private(set) var status: FeatureStatus = .off

    private let entry = KeyMappingEntry.rightCommandToF18
    private var hidutil: HidutilService?
    private var manager: IOHIDManager?
    private var wakeToken: NSObjectProtocol?
    private var pending: DispatchWorkItem?
    private var running = false

    func start(context: FeatureContext) {
        hidutil = context.hidutil
        running = true
        status = .on("적용 중")
        apply()
        wakeToken = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.scheduleApply() }
        watchKeyboards()
    }

    func stop(completion: @escaping () -> Void) {
        running = false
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
        guard let hidutil else { completion(); return }
        hidutil.remove(entry) { outcome in
            log.info("hidutil remove rcmd->f18: \(String(describing: outcome), privacy: .public)")
            completion()
        }
    }

    private func apply() {
        hidutil?.add(entry) { [weak self] outcome in
            log.info("hidutil apply rcmd->f18: \(String(describing: outcome), privacy: .public)")
            guard let self, self.running else { return }
            switch outcome {
            case .verified(let services): self.status = .on("적용 확인, 서비스 \(services)개")
            case .failed(let reason): self.status = .failed(reason)
            }
        }
    }

    private func scheduleApply() {
        pending?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.apply() }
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
            Unmanaged<KeyRemapFeature>.fromOpaque(context).takeUnretainedValue().scheduleApply()
        }, ctx)
        IOHIDManagerScheduleWithRunLoop(m, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        IOHIDManagerOpen(m, IOOptionBits(kIOHIDOptionsTypeNone))
        manager = m
    }
}
