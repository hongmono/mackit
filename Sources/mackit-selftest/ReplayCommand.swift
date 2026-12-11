import Foundation
import MacKitCore

func runReplayCommand(_ args: [String]) -> Int32 {
    guard let path = args.first else {
        print("usage: mackit-selftest replay <trace.jsonl>")
        return 2
    }
    let records: [TraceRecord]
    do {
        records = try TraceFormat.read(URL(fileURLWithPath: (path as NSString).expandingTildeInPath))
    } catch {
        print("cannot read trace: \(error)")
        return 2
    }
    let result = TraceReplay.replay(records)
    print("events=\(result.events) touches=\(records.count)")
    for (i, r) in result.recognitions.enumerated() {
        print(String(format: "recognition #%d seq=%d t=%.3f %@", i + 1, r.seq, r.t, r.direction.rawValue))
    }
    let left = result.recognitions.filter { $0.direction == .left }.count
    print("recognitions=\(result.recognitions.count) left=\(left) right=\(result.recognitions.count - left)")
    let s = result.stability
    print("stability: deviceKeys=\(s.deviceKeys.count) idDeviceMismatches=\(s.idDeviceMismatches) "
        + "vanishedWithoutEnd=\(s.vanishedWithoutEnd) => \(s.isStable ? "STABLE" : "UNSTABLE")")
    return s.isStable ? 0 : 1
}
