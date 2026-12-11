import Foundation

/// 인식기 감도 값. `original` 은 Hammerspoon tip_tap_tabs.lua 의 값 9개와 같다.
public struct TipTapTuning: Equatable {
    public var maxTapDuration: Double
    public var maxTapMovement: Double
    public var maxAnchorMovement: Double
    public var minHorizontalGap: Double
    public var maxVerticalGap: Double
    public var maxFingerDistance: Double
    public var minAnchorLead: Double
    public var triggerCooldown: Double
    /// 키 이벤트 사이 간격(초). 인식기가 아니라 키 보내기에서 쓴다.
    public var keyEventDelay: Double
    /// 0 이면 꺼짐. 0보다 크면 이 폭 안쪽 가장자리에서 시작한 터치는 손바닥으로 보고 막는다.
    public var edgeBand: Double

    public init(maxTapDuration: Double, maxTapMovement: Double, maxAnchorMovement: Double,
                minHorizontalGap: Double, maxVerticalGap: Double, maxFingerDistance: Double,
                minAnchorLead: Double, triggerCooldown: Double, keyEventDelay: Double,
                edgeBand: Double = 0) {
        self.maxTapDuration = maxTapDuration
        self.maxTapMovement = maxTapMovement
        self.maxAnchorMovement = maxAnchorMovement
        self.minHorizontalGap = minHorizontalGap
        self.maxVerticalGap = maxVerticalGap
        self.maxFingerDistance = maxFingerDistance
        self.minAnchorLead = minAnchorLead
        self.triggerCooldown = triggerCooldown
        self.keyEventDelay = keyEventDelay
        self.edgeBand = edgeBand
    }

    public static let original = TipTapTuning(
        maxTapDuration: 0.30, maxTapMovement: 0.045, maxAnchorMovement: 0.060,
        minHorizontalGap: 0.055, maxVerticalGap: 0.35, maxFingerDistance: 0.25,
        minAnchorLead: 0.035, triggerCooldown: 0.12, keyEventDelay: 0.010)

    /// 허용 범위를 넓힌다(더 잘 인식, 오인식 위험 증가).
    public static let sensitive = TipTapTuning(
        maxTapDuration: 0.36, maxTapMovement: 0.060, maxAnchorMovement: 0.080,
        minHorizontalGap: 0.045, maxVerticalGap: 0.40, maxFingerDistance: 0.28,
        minAnchorLead: 0.025, triggerCooldown: 0.12, keyEventDelay: 0.010)

    /// 허용 범위를 좁힌다(오인식 감소, 더 또렷한 탭 필요).
    public static let dull = TipTapTuning(
        maxTapDuration: 0.24, maxTapMovement: 0.035, maxAnchorMovement: 0.045,
        minHorizontalGap: 0.070, maxVerticalGap: 0.30, maxFingerDistance: 0.22,
        minAnchorLead: 0.050, triggerCooldown: 0.15, keyEventDelay: 0.010)
}

public enum TipTapPreset: String, CaseIterable {
    case original, sensitive, dull

    public var title: String {
        switch self {
        case .original: return "원본"
        case .sensitive: return "민감"
        case .dull: return "둔감"
        }
    }

    public var tuning: TipTapTuning {
        switch self {
        case .original: return .original
        case .sensitive: return .sensitive
        case .dull: return .dull
        }
    }
}
