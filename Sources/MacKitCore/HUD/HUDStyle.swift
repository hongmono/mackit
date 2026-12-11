import Foundation

public struct HUDColor: Codable, Hashable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    public init(white: Double) { self.init(red: white, green: white, blue: white) }
}

public enum HUDFontWeight: String, Codable, CaseIterable, Sendable {
    case regular, medium, semibold, bold

    public var title: String {
        switch self {
        case .regular: return "보통"
        case .medium: return "중간"
        case .semibold: return "약간 굵게"
        case .bold: return "굵게"
        }
    }
}

public enum HUDPosition: String, Codable, CaseIterable, Sendable {
    case center, top, bottom

    public var title: String {
        switch self {
        case .center: return "화면 가운데"
        case .top: return "화면 위"
        case .bottom: return "화면 아래"
        }
    }
}

/// 입력 소스 HUD 모양. 기본값은 원본 hs.alert 모양이다. 저장된 값에 없는 필드는 기본값으로 채운다.
public struct HUDStyle: Codable, Equatable, Sendable {
    public var backgroundColor = HUDColor(white: 0)
    public var backgroundOpacity = 0.75
    public var textColor = HUDColor(white: 0.75)
    public var textOpacity = 0.75
    public var fontSize = 40.0
    public var fontWeight = HUDFontWeight.regular
    public var cornerRadius = 27.0
    public var padding = 20.0
    public var displaySeconds = 0.5
    public var fadeSeconds = 1.0
    public var position = HUDPosition.center
    /// 입력 소스 id -> 문구. 없는 소스는 id 를 그대로 보여 준다.
    public var labels: [String: String] = HUDStyle.defaultLabels

    public static let defaultLabels = [
        InputSourceID.korean: " 🇰🇷 가나다 ",
        InputSourceID.english: " 🇺🇸 ABC ",
    ]

    public static let sizeRange = 12.0...120.0
    public static let radiusRange = 0.0...80.0
    public static let paddingRange = 0.0...60.0
    public static let displayRange = 0.1...5.0
    public static let fadeRange = 0.0...5.0

    public init() {}

    public func label(for id: String) -> String { labels[id] ?? id }

    public mutating func setLabel(_ text: String, for id: String) {
        if text.isEmpty { labels[id] = nil } else { labels[id] = text }
    }

    private enum CodingKeys: String, CodingKey {
        case backgroundColor, backgroundOpacity, textColor, textOpacity, fontSize, fontWeight
        case cornerRadius, padding, displaySeconds, fadeSeconds, position, labels
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = HUDStyle()
        backgroundColor = try c.decodeIfPresent(HUDColor.self, forKey: .backgroundColor) ?? d.backgroundColor
        backgroundOpacity = try c.decodeIfPresent(Double.self, forKey: .backgroundOpacity) ?? d.backgroundOpacity
        textColor = try c.decodeIfPresent(HUDColor.self, forKey: .textColor) ?? d.textColor
        textOpacity = try c.decodeIfPresent(Double.self, forKey: .textOpacity) ?? d.textOpacity
        fontSize = try c.decodeIfPresent(Double.self, forKey: .fontSize) ?? d.fontSize
        fontWeight = try c.decodeIfPresent(HUDFontWeight.self, forKey: .fontWeight) ?? d.fontWeight
        cornerRadius = try c.decodeIfPresent(Double.self, forKey: .cornerRadius) ?? d.cornerRadius
        padding = try c.decodeIfPresent(Double.self, forKey: .padding) ?? d.padding
        displaySeconds = try c.decodeIfPresent(Double.self, forKey: .displaySeconds) ?? d.displaySeconds
        fadeSeconds = try c.decodeIfPresent(Double.self, forKey: .fadeSeconds) ?? d.fadeSeconds
        position = try c.decodeIfPresent(HUDPosition.self, forKey: .position) ?? d.position
        labels = try c.decodeIfPresent([String: String].self, forKey: .labels) ?? d.labels
    }
}
