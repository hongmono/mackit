import Foundation

/// 터치 기록 한 줄(JSONL). seq 는 gesture 이벤트 번호이고, 같은 seq 의 줄이 한 이벤트다.
public struct TraceRecord: Codable, Equatable {
    public var seq: Int
    public var t: Double
    public var id: Int
    public var dev: Int
    public var x: Double
    public var y: Double
    public var phase: TouchPhase

    public init(seq: Int, t: Double, id: Int, dev: Int, x: Double, y: Double, phase: TouchPhase) {
        self.seq = seq
        self.t = t
        self.id = id
        self.dev = dev
        self.x = x
        self.y = y
        self.phase = phase
    }
}

public enum TraceFormat {
    public static func encode(_ record: TraceRecord) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return String(decoding: (try? encoder.encode(record)) ?? Data(), as: UTF8.self)
    }

    public static func decode(_ text: String) throws -> [TraceRecord] {
        let decoder = JSONDecoder()
        return try text.split(whereSeparator: \.isNewline)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .map { try decoder.decode(TraceRecord.self, from: Data($0.utf8)) }
    }

    public static func read(_ url: URL) throws -> [TraceRecord] {
        try decode(String(contentsOf: url, encoding: .utf8))
    }
}

/// 터치 이벤트를 JSONL 파일로 쌓는다. 메인 스레드에서만 부른다.
public final class TraceRecorder {
    public let url: URL
    private let handle: FileHandle
    private var seq = 0

    public init(directory: URL, name: String) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appendingPathComponent(name)
        FileManager.default.createFile(atPath: url.path, contents: nil)
        handle = try FileHandle(forWritingTo: url)
    }

    public func append(_ samples: [TouchSample]) {
        guard !samples.isEmpty else { return }
        var out = ""
        for s in samples {
            out += TraceFormat.encode(TraceRecord(seq: seq, t: s.timestamp, id: s.id, dev: s.device,
                                                  x: s.x, y: s.y, phase: s.phase)) + "\n"
        }
        seq += 1
        handle.write(Data(out.utf8))
    }

    public func close() {
        try? handle.close()
    }
}

public struct Recognition: Equatable {
    public var seq: Int
    public var t: Double
    public var direction: TabDirection
}

public struct TraceStability: Equatable {
    public var deviceKeys: Set<Int>
    /// 같은 터치 id 가 서로 다른 기기 키로 나타난 횟수
    public var idDeviceMismatches: Int
    /// 끝(ended/cancelled) 없이 이벤트 흐름에서 사라진 터치 id 수
    public var vanishedWithoutEnd: Int

    public var isStable: Bool { idDeviceMismatches == 0 && vanishedWithoutEnd == 0 }
}

public struct ReplayResult: Equatable {
    public var events: Int
    public var recognitions: [Recognition]
    public var stability: TraceStability
}

public enum TraceReplay {
    public static func replay(_ records: [TraceRecord], tuning: TipTapTuning = .original) -> ReplayResult {
        let recognizer = TipTapRecognizer(tuning: tuning)
        var recognitions: [Recognition] = []
        var deviceOfID: [Int: Int] = [:]
        var live = Set<Int>()
        var mismatches = 0
        var vanished = 0
        var events = 0

        let bySeq = Dictionary(grouping: records, by: \.seq)
        for seq in bySeq.keys.sorted() {
            let group = bySeq[seq] ?? []
            events += 1
            var present = Set<Int>()
            var samples: [TouchSample] = []
            for r in group {
                if let known = deviceOfID[r.id], known != r.dev { mismatches += 1 }
                deviceOfID[r.id] = r.dev
                present.insert(r.id)
                if r.phase == .touching { live.insert(r.id) } else { live.remove(r.id) }
                samples.append(TouchSample(id: r.id, device: r.dev, x: r.x, y: r.y, phase: r.phase, timestamp: r.t))
            }
            // gesture 이벤트는 눌린 모든 손가락을 담으므로, live 였던 id 가 빠졌는데 끝 기록도 없으면 사라진 것이다.
            for id in live where !present.contains(id) {
                vanished += 1
                live.remove(id)
            }
            if let direction = recognizer.process(samples) {
                recognitions.append(Recognition(seq: seq, t: group.map(\.t).max() ?? 0, direction: direction))
            }
        }
        let stability = TraceStability(deviceKeys: Set(deviceOfID.values),
                                       idDeviceMismatches: mismatches, vanishedWithoutEnd: vanished)
        return ReplayResult(events: events, recognitions: recognitions, stability: stability)
    }
}
