import Foundation
import MacKitCore

enum KeyMappingOutcome: Equatable {
    case verified(services: Int)
    case failed(String)
}

/// hidutil UserKeyMapping 읽기·쓰기. 전용 직렬 큐에서만 Process 를 돌리고, 결과는 메인 큐로 돌려준다.
final class HidutilService {
    private let queue = DispatchQueue(label: "com.hongmono.mackit.hidutil", qos: .utility)

    /// 내 항목을 현재 매핑에 병합해 쓰고, 다시 읽어 모든 서비스에 반영됐는지 확인한다.
    func add(_ entry: KeyMappingEntry, completion: @escaping (KeyMappingOutcome) -> Void) {
        modify(entry, adding: true, completion: completion)
    }

    /// 내 항목만 뺀다. 다른 항목은 그대로 둔다.
    func remove(_ entry: KeyMappingEntry, completion: @escaping (KeyMappingOutcome) -> Void) {
        modify(entry, adding: false, completion: completion)
    }

    private func modify(_ entry: KeyMappingEntry, adding: Bool, completion: @escaping (KeyMappingOutcome) -> Void) {
        queue.async { [self] in
            let outcome = performModify(entry, adding: adding)
            DispatchQueue.main.async { completion(outcome) }
        }
    }

    private func performModify(_ entry: KeyMappingEntry, adding: Bool) -> KeyMappingOutcome {
        guard let before = readServices() else { return .failed("hidutil 읽기 실패") }
        if isSatisfied(before, entry, adding) { return .verified(services: before.count) }

        let current = UserKeyMapping.union(before)
        let next = adding ? UserKeyMapping.adding(entry, to: current) : UserKeyMapping.removing(entry, from: current)
        guard run(["property", "--set", UserKeyMapping.setArgument(next)]) != nil else {
            return .failed("hidutil 쓰기 실패")
        }
        guard let after = readServices() else { return .failed("반영 확인 읽기 실패") }
        return isSatisfied(after, entry, adding) ? .verified(services: after.count) : .failed("읽어 보니 반영되지 않음")
    }

    private func isSatisfied(_ services: [[KeyMappingEntry]], _ entry: KeyMappingEntry, _ adding: Bool) -> Bool {
        guard !services.isEmpty else { return !adding }
        return adding ? services.allSatisfy { $0.contains(entry) } : !services.contains { $0.contains(entry) }
    }

    private func readServices() -> [[KeyMappingEntry]]? {
        guard let out = run(["property", "--get", "UserKeyMapping"]) else { return nil }
        return UserKeyMapping.parseServiceDump(out)
    }

    private func run(_ arguments: [String]) -> String? {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/hidutil")
        p.arguments = arguments
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = FileHandle.nullDevice
        do {
            try p.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            p.waitUntilExit()
            guard p.terminationStatus == 0 else { return nil }
            return String(decoding: data, as: UTF8.self)
        } catch {
            log.error("hidutil launch failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }
}
