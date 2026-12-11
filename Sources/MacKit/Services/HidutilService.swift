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
        guard let all = readServices(), let keyboards = readServices(keyboardsOnly: true) else {
            return .failed("hidutil 읽기 실패")
        }
        if isSatisfied(keyboards: keyboards, all: all, entry, adding) { return .verified(services: keyboards.count) }

        let current = UserKeyMapping.union(all)
        let next = adding ? UserKeyMapping.adding(entry, to: current) : UserKeyMapping.removing(entry, from: current)
        guard run(["property", "--set", UserKeyMapping.setArgument(next)]) != nil else {
            return .failed("hidutil 쓰기 실패")
        }
        guard let allAfter = readServices(), let keyboardsAfter = readServices(keyboardsOnly: true) else {
            return .failed("반영 확인 읽기 실패")
        }
        return isSatisfied(keyboards: keyboardsAfter, all: allAfter, entry, adding)
            ? .verified(services: keyboardsAfter.count) : .failed("읽어 보니 반영되지 않음")
    }

    /// 센서 같은 일부 서비스는 매핑을 받지 않고 항상 (null)이다. 추가는 키보드 서비스 전부에 들어갔는지,
    /// 제거는 어느 서비스에도 안 남았는지로 본다. 키보드가 없으면 매핑을 가진 서비스 전부를 본다.
    private func isSatisfied(keyboards: [[KeyMappingEntry]], all: [[KeyMappingEntry]],
                             _ entry: KeyMappingEntry, _ adding: Bool) -> Bool {
        guard adding else { return !all.contains { $0.contains(entry) } }
        let relevant = keyboards.isEmpty ? all.filter { !$0.isEmpty } : keyboards
        return !relevant.isEmpty && relevant.allSatisfy { $0.contains(entry) }
    }

    private func readServices(keyboardsOnly: Bool = false) -> [[KeyMappingEntry]]? {
        var arguments = ["property"]
        if keyboardsOnly { arguments += ["--matching", #"{"PrimaryUsagePage":1,"PrimaryUsage":6}"#] }
        arguments += ["--get", "UserKeyMapping"]
        guard let out = run(arguments) else { return nil }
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
