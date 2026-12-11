import AppKit
import SwiftUI

struct PermissionsPage: View {
    let model: SettingsModel

    var body: some View {
        Live {
            Card(footer: LoginItemService.isInApplications ? nil : "로그인 시 실행은 /Applications 에 설치한 앱에서만 켤 수 있습니다.") {
                Row("손쉬운 사용", hint: "TipTap 과 메뉴 탭 전환에 필요합니다. 허용하면 2초 안에 자동으로 켜집니다.", icon: "accessibility") {
                    if model.context.permissions.isTrusted {
                        Label("허용됨", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                    } else {
                        Button("권한 열기") { model.context.permissions.openSettings() }
                    }
                }
                Line()
                Row("로그인 시 실행", hint: LoginItemService.isInApplications ? nil : "/Applications 에서만", icon: "power") {
                    Switch(isOn: Binding(get: { LoginItemService.isEnabled },
                                         set: { _ in LoginItemService.toggle(); model.revision += 1 }))
                        .disabled(!LoginItemService.isInApplications)
                }
                Line()
                Row("로그 폴더", hint: "~/Library/Logs/MacKit", icon: "folder") {
                    Button("폴더 열기") {
                        try? FileManager.default.createDirectory(at: LogLocation.directory, withIntermediateDirectories: true)
                        NSWorkspace.shared.open(LogLocation.directory)
                    }
                }
            }
        }
    }
}
