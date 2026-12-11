import AppKit
import MacKitCore
import SwiftUI

struct AppInputPage: View {
    let model: SettingsModel

    var body: some View {
        Card("앱별 입력기", footer: "앱이 앞으로 올 때마다 고른 입력기로 바꿉니다. 앱마다 규칙은 하나입니다.") {
            if model.appRules.isEmpty {
                Text("규칙이 없습니다.").foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(16)
                Line()
            }
            ForEach(model.appRules, id: \.bundleID) { rule in
                HStack(spacing: 12) {
                    AppIconBox(bundleID: rule.bundleID)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(AppInfo.name(rule.bundleID)).font(.system(size: 14))
                        Text(rule.bundleID).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 12)
                    Picker("", selection: Binding(get: { rule.inputSourceID },
                                                  set: { model.setInputSource($0, forApp: rule.bundleID) })) {
                        ForEach(options(including: rule.inputSourceID)) { Text($0.name).tag($0.id) }
                    }
                    .labelsHidden().fixedSize()
                    DeleteButton(help: "규칙 지우기") { model.removeAppRule(rule.bundleID) }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(minHeight: 48)
                Line()
            }
            AppAddMenu(model: model, title: "추가", excluding: model.appRules.map(\.bundleID)) { model.addAppRule($0) }
        }
    }

    private func options(including id: String) -> [InputSourceInfo] {
        model.sources.contains { $0.id == id } ? model.sources : model.sources + [InputSourceInfo(id: id, name: id)]
    }
}

extension InputSourceInfo: Identifiable {}

/// "현재 앱 추가"와 실행 중인 앱 목록을 담은 "+ 추가" 줄.
struct AppAddMenu: View {
    let model: SettingsModel
    let title: String
    let excluding: [String]
    let add: (String) -> Void

    var body: some View {
        Menu {
            if let app = model.lastExternalApp, let id = app.bundleIdentifier, !excluding.contains(id) {
                Button("현재 앱 추가 (\(app.localizedName ?? id))") { add(id) }
                Divider()
            }
            ForEach(model.runningApps(excluding: excluding), id: \.bundleIdentifier) { app in
                if let id = app.bundleIdentifier {
                    Button(app.localizedName ?? id) { add(id) }
                }
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus.circle.fill").foregroundStyle(Color.accentColor)
                Text(title).font(.system(size: 14))
                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .padding(.horizontal, 16)
        .frame(minHeight: 44)
    }
}
