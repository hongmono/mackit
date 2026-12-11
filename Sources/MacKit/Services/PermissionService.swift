import AppKit
import ApplicationServices

/// 손쉬운 사용 권한 상태. 신뢰 안 됨일 때만 2초 간격으로 확인하고, 시스템 알림이 오면 바로 다시 본다.
final class PermissionService {
    private(set) var isTrusted = AXIsProcessTrusted()
    var onChange: ((Bool) -> Void)?
    private var timer: Timer?

    func start() {
        DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("com.apple.accessibility.api"), object: nil, queue: .main
        ) { [weak self] _ in
            // 알림은 TCC 반영보다 약간 먼저 올 수 있다.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self?.evaluate() }
        }
        updatePolling()
    }

    func evaluate() {
        let trusted = AXIsProcessTrusted()
        if trusted != isTrusted {
            isTrusted = trusted
            log.info("accessibility trusted=\(trusted, privacy: .public)")
            onChange?(trusted)
        }
        updatePolling()
    }

    func openSettings() {
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    private func updatePolling() {
        if isTrusted {
            timer?.invalidate()
            timer = nil
        } else if timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.evaluate() }
        }
    }
}
