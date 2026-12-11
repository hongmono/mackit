import Foundation

/// 키 하나를 다른 키로 바꾸는 규칙.
public struct KeyRemapRule: Codable, Hashable, Sendable {
    public var from: HIDKey
    public var to: HIDKey

    public init(from: HIDKey, to: HIDKey) {
        self.from = from
        self.to = to
    }

    public var entry: KeyMappingEntry { KeyMappingEntry(src: from.hidutilValue, dst: to.hidutilValue) }

    /// 원래 하던 오른쪽 Command -> F18.
    public static let defaults = [KeyRemapRule(from: .rightCommand, to: .f18)]
}

public enum RuleIssue: Hashable, Sendable {
    /// 같은 원본 키가 두 규칙에 있다. 저장할 수 없다.
    case duplicateFrom(HIDKey)
    /// 원본과 대상이 같아 아무 일도 하지 않는다. 경고만 한다.
    case sameKey(HIDKey)

    public var isError: Bool {
        if case .duplicateFrom = self { return true }
        return false
    }

    public var message: String {
        switch self {
        case .duplicateFrom(let key): return "\(key.name) 은(는) 이미 다른 규칙의 원본 키입니다"
        case .sameKey(let key): return "\(key.name) → \(key.name) 은 아무 일도 하지 않습니다"
        }
    }
}

public enum KeyRemapRules {
    public static func issues(in rules: [KeyRemapRule]) -> [RuleIssue] {
        var seen = Set<HIDKey>()
        var result: [RuleIssue] = []
        for rule in rules {
            if !seen.insert(rule.from).inserted { result.append(.duplicateFrom(rule.from)) }
            if rule.from == rule.to { result.append(.sameKey(rule.from)) }
        }
        return result
    }

    public static func entries(_ rules: [KeyRemapRule]) -> [KeyMappingEntry] { rules.map(\.entry) }

    /// 저장해도 되는 목록인가. 경고는 허용하고 오류(원본 키 중복)만 막는다.
    public static func isValid(_ rules: [KeyRemapRule]) -> Bool { !issues(in: rules).contains { $0.isError } }
}
