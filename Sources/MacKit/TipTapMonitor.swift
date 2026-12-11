import AppKit
import ApplicationServices
import MacKitCore

/// gesture CGEventTap 으로 터치를 받아 TipTapRecognizer 에 넣고, 결과를 탭 전환으로 실행한다.
final class TipTapMonitor {
    private static let gestureMask: CGEventMask = 1 << 29
    private var tap: CFMachPort?
    private var retryTimer: Timer?
    private let recognizer = TipTapRecognizer()
    private let actions = TabActions()

    var isRunning: Bool { tap != nil }

    func start() {
        installTap()
        if tap == nil {
            retryTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] t in
                guard let self else { return }
                self.installTap()
                if self.tap != nil { t.invalidate() }
            }
        }
        let nc = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification,
                     NSWorkspace.sessionDidResignActiveNotification, NSWorkspace.sessionDidBecomeActiveNotification,
                     NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification] {
            nc.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.recognizer.reset() }
        }
        let dc = DistributedNotificationCenter.default()
        for name in ["com.apple.screenIsLocked", "com.apple.screenIsUnlocked"] {
            dc.addObserver(forName: NSNotification.Name(name), object: nil, queue: .main) { [weak self] _ in
                self?.recognizer.reset()
            }
        }
    }

    private func installTap() {
        guard tap == nil else { return }
        let ctx = Unmanaged.passUnretained(self).toOpaque()
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .listenOnly,
            eventsOfInterest: Self.gestureMask,
            callback: { _, type, event, info in
                guard let info else { return Unmanaged.passUnretained(event) }
                Unmanaged<TipTapMonitor>.fromOpaque(info).takeUnretainedValue().handle(type: type, event: event)
                return Unmanaged.passUnretained(event)
            },
            userInfo: ctx
        ) else {
            log.notice("gesture tap unavailable (Accessibility not granted?)")
            return
        }
        tap = port
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0), .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        log.info("gesture tap installed")
    }

    private func handle(type: CGEventType, event: CGEvent) {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            recognizer.reset()
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            log.notice("gesture tap re-enabled")
            return
        }
        guard let ns = NSEvent(cgEvent: event), ns.type == .gesture else { return }
        let samples: [TouchSample] = ns.allTouches().compactMap { touch in
            guard touch.type == .indirect, let device = touch.device else { return nil }
            let deviceKey = ObjectIdentifier(device as AnyObject).hashValue
            var hasher = Hasher()
            hasher.combine(deviceKey)
            hasher.combine(touch.identity.hash)
            let phase: TouchPhase
            switch touch.phase {
            case .began, .moved, .stationary: phase = .touching
            case .ended: phase = .ended
            default: phase = .cancelled
            }
            return TouchSample(id: hasher.finalize(), device: deviceKey,
                               x: Double(touch.normalizedPosition.x), y: Double(touch.normalizedPosition.y),
                               phase: phase, timestamp: touch.timestamp)
        }
        if let direction = recognizer.process(samples) {
            actions.moveTab(direction)
        }
    }
}
