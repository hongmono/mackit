import Foundation

public enum TabDirection: Equatable {
    case left, right
}

public enum TouchPhase: Equatable {
    case touching, ended, cancelled
}

public struct TouchSample {
    public var id: Int
    public var device: Int
    public var x: Double
    public var y: Double
    public var phase: TouchPhase
    public var timestamp: Double

    public init(id: Int, device: Int, x: Double, y: Double, phase: TouchPhase, timestamp: Double) {
        self.id = id
        self.device = device
        self.x = x
        self.y = y
        self.phase = phase
        self.timestamp = timestamp
    }
}

public enum TipTapTuning {
    public static let maxTapDuration = 0.30
    public static let maxTapMovement = 0.045
    public static let maxAnchorMovement = 0.060
    public static let minHorizontalGap = 0.055
    public static let maxVerticalGap = 0.35
    public static let maxFingerDistance = 0.25
    public static let minAnchorLead = 0.035
    public static let triggerCooldown = 0.12
}

/// 한 손가락을 누른 채 다른 손가락으로 가볍게 탭하는 TipTap 제스처 인식기.
public final class TipTapRecognizer {
    private struct Record {
        var device: Int
        var beganAt: Double
        var x: Double
        var y: Double
    }

    private struct Candidate {
        var id: Int
        var anchorId: Int
        var direction: TabDirection
        var beganAt: Double
        var startX: Double
        var startY: Double
        var anchorStartX: Double
        var anchorStartY: Double
        var movedTooFar = false
        var anchorMovedTooFar = false
    }

    private var active: [Int: Record] = [:]
    private var anchorId: Int?
    private var candidate: Candidate?
    private var blocked = false
    private var lastTriggerAt = -Double.infinity

    public init() {}

    public func reset() {
        active = [:]
        anchorId = nil
        candidate = nil
        blocked = false
    }

    /// 한 gesture 이벤트에 담긴 모든 터치를 처리하고, 탭이 확정되면 방향을 돌려준다.
    public func process(_ touches: [TouchSample]) -> TabDirection? {
        var ending: [TouchSample] = []
        var endingIds = Set<Int>()
        var touchingIds = Set<Int>()
        var newTouches: [TouchSample] = []
        var rearmTimestamp = -Double.infinity
        var result: TabDirection?

        for touch in touches {
            if touch.phase == .touching { touchingIds.insert(touch.id) } else { endingIds.insert(touch.id) }
        }

        for touch in touches {
            if touch.phase == .touching {
                if active[touch.id] != nil {
                    update(touch.id, touch.x, touch.y)
                } else {
                    newTouches.append(touch)
                }
            } else if active[touch.id] != nil {
                update(touch.id, touch.x, touch.y)
                rearmTimestamp = max(rearmTimestamp, touch.timestamp)
                ending.append(touch)
            }
        }

        // 한 번이라도 너무 멀어진 쌍은 다시 가까워져도 취소한다.
        if let c = candidate, let tap = active[c.id], let anchor = active[c.anchorId],
           Self.distance(tap.x, tap.y, anchor.x, anchor.y) > TipTapTuning.maxFingerDistance {
            blocked = true
        }

        for touch in ending {
            if let direction = end(touch, endingIds: endingIds, touchingIds: touchingIds), result == nil {
                result = direction
            }
        }

        if !ending.isEmpty { rearm(from: rearmTimestamp) }

        discardStaleState(touchingIds: touchingIds, hasNew: !newTouches.isEmpty)
        for touch in newTouches {
            begin(touch, touchingIds: touchingIds)
        }
        return result
    }

    private static func distance(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double) -> Double {
        let dx = x1 - x2
        let dy = y1 - y2
        return (dx * dx + dy * dy).squareRoot()
    }

    private func rearm(from timestamp: Double) {
        if active.isEmpty {
            reset()
            return
        }
        guard active.count == 1, let (remainingId, _) = active.first else { return }
        if anchorId != remainingId {
            anchorId = remainingId
            active[remainingId]?.beganAt = timestamp
        }
        candidate = nil
        blocked = false
    }

    private func discardStaleState(touchingIds: Set<Int>, hasNew: Bool) {
        guard hasNew, !active.isEmpty else { return }
        for id in active.keys where touchingIds.contains(id) { return }
        reset()
    }

    private func update(_ id: Int, _ x: Double, _ y: Double) {
        guard active[id] != nil else { return }
        active[id]?.x = x
        active[id]?.y = y
        guard var c = candidate else { return }
        if id == c.id, Self.distance(x, y, c.startX, c.startY) > TipTapTuning.maxTapMovement {
            c.movedTooFar = true
        } else if id == c.anchorId,
                  Self.distance(x, y, c.anchorStartX, c.anchorStartY) > TipTapTuning.maxAnchorMovement {
            c.anchorMovedTooFar = true
        }
        candidate = c
    }

    private func begin(_ touch: TouchSample, touchingIds: Set<Int>) {
        let id = touch.id
        let countBefore = active.count
        let timestamp = touch.timestamp
        active[id] = Record(device: touch.device, beganAt: timestamp, x: touch.x, y: touch.y)

        if countBefore == 0 && !blocked {
            anchorId = id
            return
        }

        guard countBefore == 1,
              let anchorKey = anchorId,
              let anchor = active[anchorKey],
              touchingIds.contains(anchorKey),
              candidate == nil,
              !blocked else {
            blocked = true
            candidate = nil
            return
        }

        let dx = touch.x - anchor.x
        let dy = touch.y - anchor.y
        let anchorLead = timestamp - anchor.beganAt

        if touch.device != anchor.device
            || anchorLead < TipTapTuning.minAnchorLead
            || abs(dx) < TipTapTuning.minHorizontalGap
            || abs(dy) > TipTapTuning.maxVerticalGap
            || Self.distance(touch.x, touch.y, anchor.x, anchor.y) > TipTapTuning.maxFingerDistance {
            blocked = true
            return
        }

        candidate = Candidate(
            id: id, anchorId: anchorKey, direction: dx < 0 ? .left : .right, beganAt: timestamp,
            startX: touch.x, startY: touch.y, anchorStartX: anchor.x, anchorStartY: anchor.y
        )
    }

    private func end(_ touch: TouchSample, endingIds: Set<Int>, touchingIds: Set<Int>) -> TabDirection? {
        let id = touch.id
        let isAnchor = id == anchorId
        var fired: TabDirection?

        if let c = candidate, id == c.id {
            let duration = touch.timestamp - c.beganAt
            let anchorStillDown = active[c.anchorId] != nil
                && touchingIds.contains(c.anchorId)
                && !endingIds.contains(c.anchorId)
            let shouldTrigger = touch.phase == .ended
                && !blocked
                && anchorStillDown
                && duration <= TipTapTuning.maxTapDuration
                && !c.movedTooFar
                && !c.anchorMovedTooFar
            candidate = nil
            active[id] = nil
            if shouldTrigger, touch.timestamp - lastTriggerAt >= TipTapTuning.triggerCooldown {
                lastTriggerAt = touch.timestamp
                fired = c.direction
            }
        } else {
            active[id] = nil
        }

        if isAnchor {
            anchorId = nil
            candidate = nil
            blocked = true
        }
        return fired
    }
}
