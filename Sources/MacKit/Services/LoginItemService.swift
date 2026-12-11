import Foundation
import ServiceManagement

enum LoginItemService {
    static var isInApplications: Bool { Bundle.main.bundlePath.hasPrefix("/Applications/") }
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    static func toggle() {
        guard isInApplications else { return }
        do {
            if isEnabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            log.error("login item toggle failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
