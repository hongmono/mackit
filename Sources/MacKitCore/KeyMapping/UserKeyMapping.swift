import Foundation

/// hidutil UserKeyMapping 의 항목 하나. 병합·제거·읽기는 모두 순수 함수다.
public struct KeyMappingEntry: Equatable, Hashable {
    public var src: Int64
    public var dst: Int64

    public init(src: Int64, dst: Int64) {
        self.src = src
        self.dst = dst
    }

    /// 오른쪽 Command(0xE7) -> F18(0x6D)
    public static let rightCommandToF18 = KeyMappingEntry(src: 0x7_0000_00E7, dst: 0x7_0000_006D)
}

public enum UserKeyMapping {
    /// 항목마다: 이미 있으면 그대로 두고, 없으면 끝에 붙인다. 같은 src 의 다른 dst 항목은 이 항목으로 바꾼다.
    public static func adding(_ new: [KeyMappingEntry], to entries: [KeyMappingEntry]) -> [KeyMappingEntry] {
        var result = entries
        for entry in new {
            if result.contains(entry) { continue }
            if let i = result.firstIndex(where: { $0.src == entry.src }) {
                result[i] = entry
            } else {
                result.append(entry)
            }
        }
        return result
    }

    /// 내 항목(src 와 dst 가 모두 같은 것)만 뺀다. 다른 항목은 순서까지 유지한다.
    public static func removing(_ mine: [KeyMappingEntry], from entries: [KeyMappingEntry]) -> [KeyMappingEntry] {
        let set = Set(mine)
        return entries.filter { !set.contains($0) }
    }

    /// 규칙을 고칠 때: 내가 넣었던 항목을 빼고 새 항목을 넣는다. 남의 항목은 그대로 둔다.
    public static func replacing(_ old: [KeyMappingEntry], with new: [KeyMappingEntry],
                                 in entries: [KeyMappingEntry]) -> [KeyMappingEntry] {
        adding(new, to: removing(old, from: entries))
    }

    public static func setArgument(_ entries: [KeyMappingEntry]) -> String {
        let items = entries.map {
            "{\"HIDKeyboardModifierMappingSrc\":\($0.src),\"HIDKeyboardModifierMappingDst\":\($0.dst)}"
        }
        return "{\"UserKeyMapping\":[\(items.joined(separator: ","))]}"
    }

    /// `hidutil property --get UserKeyMapping` 출력은 서비스(기기)마다 한 덩어리다.
    /// 덩어리마다 항목 목록을 돌려준다. `(null)` 이나 빈 값은 빈 목록이다.
    public static func parseServiceDump(_ text: String) -> [[KeyMappingEntry]] {
        var blocks: [String] = []
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            if let range = line.range(of: #"^[0-9a-fA-F]+\s+UserKeyMapping\s+"#, options: .regularExpression) {
                blocks.append(String(line[range.upperBound...]))
            } else if !blocks.isEmpty {
                blocks[blocks.count - 1] += "\n" + line
            }
        }
        return blocks.map(parseBlock)
    }

    /// 서비스마다 다를 수 있는 항목을 순서를 유지한 합집합으로 모은다.
    public static func union(_ blocks: [[KeyMappingEntry]]) -> [KeyMappingEntry] {
        var seen = Set<KeyMappingEntry>()
        var result: [KeyMappingEntry] = []
        for entry in blocks.flatMap({ $0 }) where seen.insert(entry).inserted { result.append(entry) }
        return result
    }

    private static func parseBlock(_ text: String) -> [KeyMappingEntry] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("("), trimmed != "(null)",
              let plist = try? PropertyListSerialization.propertyList(from: Data(trimmed.utf8), format: nil),
              let array = plist as? [[String: Any]] else { return [] }
        return array.compactMap { dict in
            guard let src = int64(dict["HIDKeyboardModifierMappingSrc"]),
                  let dst = int64(dict["HIDKeyboardModifierMappingDst"]) else { return nil }
            return KeyMappingEntry(src: src, dst: dst)
        }
    }

    private static func int64(_ value: Any?) -> Int64? {
        if let s = value as? String { return Int64(s) }
        if let n = value as? NSNumber { return n.int64Value }
        return nil
    }
}
