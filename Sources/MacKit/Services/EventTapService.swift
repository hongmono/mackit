import AppKit
import ApplicationServices
import MacKitCore

/// 터치 샘플을 내보내는 원천. 나중에 MultitouchSupport 백엔드를 같은 모양으로 붙일 수 있다.
protocol TouchSource: AnyObject {
    var onTouches: (([TouchSample]) -> Void)? { get set }
    /// 탭이 타임아웃 등으로 끊겼다가 다시 켜졌을 때(인식기 리셋용)
    var onInterrupted: (() -> Void)? { get set }
    func start() -> Bool
    func stop()
}

/// gesture CGEventTap(듣기 전용) + NSTouch.
final class EventTapService: TouchSource {
    private static let gestureMask: CGEventMask = 1 << 29
    var onTouches: (([TouchSample]) -> Void)?
    var onInterrupted: (() -> Void)?
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?

    func start() -> Bool {
        guard tap == nil else { return true }
        let ctx = Unmanaged.passUnretained(self).toOpaque()
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .listenOnly,
            eventsOfInterest: Self.gestureMask,
            callback: { _, type, event, info in
                guard let info else { return Unmanaged.passUnretained(event) }
                Unmanaged<EventTapService>.fromOpaque(info).takeUnretainedValue().handle(type: type, event: event)
                return Unmanaged.passUnretained(event)
            },
            userInfo: ctx
        ) else {
            log.notice("gesture tap unavailable (Accessibility not granted?)")
            return false
        }
        let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), src, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        tap = port
        source = src
        log.info("gesture tap installed")
        return true
    }

    func stop() {
        if let tap { CGEvent.tapEnable(tap: tap, enable: false); CFMachPortInvalidate(tap) }
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        tap = nil
        source = nil
    }

    private func handle(type: CGEventType, event: CGEvent) {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            onInterrupted?()
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            log.notice("gesture tap re-enabled")
            return
        }
        guard let ns = NSEvent(cgEvent: event), ns.type == .gesture else { return }
        var samples: [TouchSample] = []
        for touch in ns.allTouches() {
            guard touch.type == .indirect, let device = touch.device else { continue }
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
            samples.append(TouchSample(
                id: hasher.finalize(), device: deviceKey,
                x: Double(touch.normalizedPosition.x), y: Double(touch.normalizedPosition.y),
                phase: phase, timestamp: ns.timestamp))
        }
        onTouches?(samples)
    }
}
