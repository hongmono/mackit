import AppKit
import SwiftUI

struct GeneralPage: View {
    let model: SettingsModel

    private static let icons = [
        "keyRemap": "arrow.left.arrow.right", "inputSourceHUD": "character.bubble",
        "appInputRule": "app.badge", "tipTap": "hand.tap",
    ]

    var body: some View {
        Live {
            VStack(alignment: .leading, spacing: 22) {
                if !NSRunningApplication.runningApplications(withBundleIdentifier: "org.hammerspoon.Hammerspoon").isEmpty {
                    Card(footer: "같은 hidutil 매핑과 TipTap 이 겹치면 탭이 두 번 넘어가고, Hammerspoon 이 종료되면서 MacKit 매핑을 지울 수도 있습니다. Hammerspoon 을 종료하세요.",
                         footerColor: .orange) {
                        Row("Hammerspoon 실행 중", hint: "경고", icon: "exclamationmark.triangle.fill") {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                        }
                    }
                }
                Card("기능", footer: "메뉴바 메뉴와 같은 상태입니다. 끄면 그 기능이 바로 멈추고 정리합니다.") {
                    ForEach(Array(model.registry.features.enumerated()), id: \.element.id) { index, feature in
                        if index > 0 { Line() }
                        Row(feature.title, hint: model.statusText(feature), icon: Self.icons[feature.id]) {
                            Switch(isOn: Binding(get: { model.registry.isEnabled(feature) },
                                                 set: { model.setEnabled(feature, $0) }))
                        }
                    }
                }
            }
        }
    }
}
