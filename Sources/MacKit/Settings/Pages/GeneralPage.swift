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
