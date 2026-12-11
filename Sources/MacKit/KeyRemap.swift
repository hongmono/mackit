import AppKit
import IOKit.hid

/// Right Command(0xE7) -> F18(0x6D) 를 hidutil UserKeyMapping 으로 적용한다.
final class KeyRemap {
    private static let mapping = #"{"UserKeyMapping":[{"HIDKeyboardModifierMappingSrc":30064771303,"HIDKeyboardModifierMappingDst":30064771181}]}"#
    private static let empty = #"{"UserKeyMapping":[]}"#

    private(set) var lastApplyOK: Bool?
    private var manager: IOHIDManager?
    private var pending: DispatchWorkItem?

    func start() {
        apply()
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.apply() }
        watchKeyboards()
    }

    func stop() {
        run(Self.empty)
    }

    func apply() {
        lastApplyOK = run(Self.mapping)
        log.info("hidutil remap rcmd->f18 \(self.lastApplyOK == true ? "ok" : "failed", privacy: .public)")
    }

    @discardableResult
    private func run(_ json: String) -> Bool {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/hidutil")
        p.arguments = ["property", "--set", json]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do {
            try p.run()
            p.waitUntilExit()
            return p.terminationStatus == 0
        } catch {
            log.error("hidutil launch failed: \(error.localizedDescription)")
            return false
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
            Unmanaged<KeyRemap>.fromOpaque(context).takeUnretainedValue().scheduleApply()
        }, ctx)
        IOHIDManagerScheduleWithRunLoop(m, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        IOHIDManagerOpen(m, IOOptionBits(kIOHIDOptionsTypeNone))
        manager = m
    }
}
