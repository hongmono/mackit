import Foundation
import MacKitCore

var failures = 0
func check(_ name: String, _ actual: TabDirection?, _ expected: TabDirection?) {
    let ok = actual == expected
    if !ok { failures += 1 }
    print("\(ok ? "PASS" : "FAIL") \(name): got \(String(describing: actual)), want \(String(describing: expected))")
}

func s(_ id: Int, _ x: Double, _ y: Double, _ phase: TouchPhase, _ t: Double, device: Int = 1) -> TouchSample {
    TouchSample(id: id, device: device, x: x, y: y, phase: phase, timestamp: t)
}

/// 앵커(id 1)를 먼저 누른 뒤 두 번째 손가락(id 2)을 탭하는 시퀀스를 돌려 마지막 결과를 모은다.
func run(_ r: TipTapRecognizer, tapX: Double, tapY: Double = 0.5, down: Double = 0.1, up: Double,
         tapMoveTo: (Double, Double)? = nil, base: Double = 0) -> TabDirection? {
    var out: TabDirection?
    func feed(_ f: [TouchSample]) { if let d = r.process(f) { out = d } }
    feed([s(1, 0.5, 0.5, .touching, base)])
    feed([s(1, 0.5, 0.5, .touching, base + down), s(2, tapX, tapY, .touching, base + down)])
    if let m = tapMoveTo {
        feed([s(1, 0.5, 0.5, .touching, base + down + 0.01), s(2, m.0, m.1, .touching, base + down + 0.01)])
    }
    let end = tapMoveTo ?? (tapX, tapY)
    feed([s(1, 0.5, 0.5, .touching, base + up), s(2, end.0, end.1, .ended, base + up)])
    return out
}

check("left tap", run(TipTapRecognizer(), tapX: 0.3, up: 0.2), .left)
check("right tap", run(TipTapRecognizer(), tapX: 0.7, up: 0.2), .right)
check("too slow", run(TipTapRecognizer(), tapX: 0.3, up: 0.5), nil)
check("moved tap", run(TipTapRecognizer(), tapX: 0.3, up: 0.2, tapMoveTo: (0.3, 0.4)), nil)
check("palm far apart", run(TipTapRecognizer(), tapX: 0.95, up: 0.2), nil)
check("anchor lead too short", run(TipTapRecognizer(), tapX: 0.3, down: 0.01, up: 0.1), nil)

let three = TipTapRecognizer()
var out: TabDirection?
for f in [
    [s(1, 0.5, 0.5, .touching, 0)],
    [s(1, 0.5, 0.5, .touching, 0.1), s(2, 0.3, 0.5, .touching, 0.1)],
    [s(1, 0.5, 0.5, .touching, 0.12), s(2, 0.3, 0.5, .touching, 0.12), s(3, 0.7, 0.5, .touching, 0.12)],
    [s(1, 0.5, 0.5, .touching, 0.2), s(2, 0.3, 0.5, .ended, 0.2), s(3, 0.7, 0.5, .touching, 0.2)],
] { if let d = three.process(f) { out = d } }
check("three fingers", out, nil)

let cd = TipTapRecognizer()
check("first tap", run(cd, tapX: 0.3, up: 0.2, base: 0), .left)
check("duplicate within cooldown", run(cd, tapX: 0.3, up: 0.2, base: 0.2 - 0.1 + 0.0), nil)
check("tap after cooldown", run(cd, tapX: 0.3, up: 0.2, base: 5), .left)

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
