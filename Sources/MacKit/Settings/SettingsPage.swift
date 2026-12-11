import AppKit
import SwiftUI

/// 사이드바 항목 하나가 페이지 하나다.
enum SettingsPage: String, CaseIterable, Identifiable {
    case general, keyRemap, hud, appInput, tipTap, permissions

    var id: Self { self }

    var title: String {
        switch self {
        case .general: "일반"
        case .keyRemap: "키 매핑"
        case .hud: "입력기 HUD"
        case .appInput: "앱별 입력기"
        case .tipTap: "TipTap"
        case .permissions: "권한과 시작"
        }
    }

    var symbol: String {
        switch self {
        case .general: "switch.2"
        case .keyRemap: "arrow.left.arrow.right"
        case .hud: "character.bubble.fill"
        case .appInput: "app.badge.fill"
        case .tipTap: "hand.tap.fill"
        case .permissions: "lock.fill"
        }
    }

    var color: Color {
        switch self {
        case .general: .gray
        case .keyRemap: .purple
        case .hud: .blue
        case .appInput: .teal
        case .tipTap: .orange
        case .permissions: .gray
        }
    }

    static let groups: [(String?, [SettingsPage])] = [
        (nil, [.general]),
        ("기능", [.keyRemap, .hud, .appInput, .tipTap]),
        ("앱", [.permissions]),
    ]
}

/// 설정 창 색. 시스템 설정 모양을 따른 라이트·다크 값.
enum Palette {
    static let sidebar = dynamic(light: 0xF4F4F4, dark: 0x262626)
    static let content = dynamic(light: 0xFCFCFC, dark: 0x1E1E1E)
    static let card = dynamic(light: 0xFFFFFF, dark: 0x2A2A2A)
    static let line = dynamic(light: 0xE9E9E9, dark: 0x3A3A3A)
    static let selected = dynamic(light: 0xE4E4E4, dark: 0x3C3C3C)

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let hex = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        })
    }
}
