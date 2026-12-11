import Foundation

public enum InputSourceID {
    public static let english = "com.apple.keylayout.ABC"
    public static let korean = "com.apple.inputmethod.Korean.2SetKorean"
}

/// 앱이 앞으로 올 때 고정할 입력기. 번들 id -> 입력기 id.
public struct AppInputRule: Equatable {
    public var bundleID: String
    public var inputSourceID: String

    public init(bundleID: String, inputSourceID: String) {
        self.bundleID = bundleID
        self.inputSourceID = inputSourceID
    }

    public static let defaults = [AppInputRule(bundleID: "com.mitchellh.ghostty", inputSourceID: InputSourceID.english)]

    public static func inputSource(for bundleID: String?, in rules: [AppInputRule] = defaults) -> String? {
        guard let bundleID else { return nil }
        return rules.first { $0.bundleID == bundleID }?.inputSourceID
    }
}

/// 입력기 변경 HUD 문구. 한국어·ABC 외에는 id 를 그대로 보여 준다.
public enum InputSourceLabel {
    public static let table: [String: String] = [
        InputSourceID.korean: " 🇰🇷 가나다 ",
        InputSourceID.english: " 🇺🇸 ABC ",
    ]

    public static func text(for id: String) -> String {
        table[id] ?? id
    }
}

public enum TabStrategy: Equatable {
    /// Codex 같은 앱: ⌘⇧[ / ⌘⇧]
    case commandShiftBrackets
    /// 메뉴 항목 -> ⌃Tab / ⌃⇧Tab
    case menuThenControlTab
}

public enum TabStrategyTable {
    public static let overrides: [String: TabStrategy] = [
        "com.openai.codex": .commandShiftBrackets,
    ]

    public static func strategy(for bundleID: String?) -> TabStrategy {
        bundleID.flatMap { overrides[$0] } ?? .menuThenControlTab
    }
}

public enum TabMenuTitles {
    public static let defaults: [TabDirection: [String]] = [
        .left: ["이전 탭 선택", "이전 탭 보기", "Select Previous Tab", "Show Previous Tab"],
        .right: ["다음 탭 선택", "다음 탭 보기", "Select Next Tab", "Show Next Tab"],
    ]

    public static func titles(for direction: TabDirection, extra: [String] = []) -> Set<String> {
        Set((defaults[direction] ?? []) + extra)
    }
}
