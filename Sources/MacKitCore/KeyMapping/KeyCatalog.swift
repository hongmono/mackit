import Foundation

/// HID 키보드 사용값(usage page 7). hidutil 에는 `0x700000000 | usage` 로 넘긴다.
public struct HIDKey: Codable, Hashable, Sendable {
    public var usage: Int

    public init(usage: Int) {
        self.usage = usage
    }

    public init(from decoder: Decoder) throws {
        usage = try decoder.singleValueContainer().decode(Int.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(usage)
    }

    public var hidutilValue: Int64 { 0x7_0000_0000 | Int64(usage) }

    public var name: String { KeyCatalog.info(for: self)?.name ?? String(format: "HID 0x%02X", usage) }

    public static let rightCommand = HIDKey(usage: 0xE7)
    public static let f18 = HIDKey(usage: 0x6D)
}

public enum KeyGroup: String, CaseIterable, Sendable {
    case letters = "문자"
    case digits = "숫자"
    case symbols = "기호"
    case editing = "편집·이동"
    case function = "기능키"
    case modifiers = "수정키"
    case keypad = "키패드"
    case other = "기타"
}

public struct KeyInfo: Hashable, Sendable {
    public var key: HIDKey
    public var name: String
    public var group: KeyGroup
    /// 이 키를 눌렀을 때 macOS 가 주는 가상 키 코드. 눌러서 고를 수 없는 키(F21 같은)는 nil.
    public var keyCode: UInt16?
}

/// HID 사용값, 표시 이름, macOS 가상 키 코드 표. 키 코드와 사용값은 일대일이 아니라서(PrintScreen 과 F13 처럼)
/// 눌러서 고르는 방향은 keyCode 가 있는 행만 쓴다.
public enum KeyCatalog {
    public static let all: [KeyInfo] = rows.map {
        KeyInfo(key: HIDKey(usage: $0.0), name: $0.1, group: $0.2, keyCode: $0.3)
    }

    public static func info(for key: HIDKey) -> KeyInfo? { byUsage[key.usage] }

    public static func key(forKeyCode code: UInt16) -> HIDKey? { byKeyCode[code]?.key }

    /// 수정키가 눌려 있을 때 이벤트 플래그에 켜지는 장치별 비트. 왼쪽·오른쪽이 다르다. 수정키가 아니면 nil.
    public static func deviceMask(forKeyCode code: UInt16) -> UInt64? { deviceMasks[code] }

    public static let capsLockKeyCode: UInt16 = 0x39

    public static func search(_ query: String) -> [KeyInfo] {
        let q = query.trimmingCharacters(in: .whitespaces)
        return q.isEmpty ? all : all.filter { $0.name.localizedCaseInsensitiveContains(q) }
    }

    private static let byUsage: [Int: KeyInfo] = Dictionary(uniqueKeysWithValues: all.map { ($0.key.usage, $0) })
    private static let byKeyCode: [UInt16: KeyInfo] = {
        var map: [UInt16: KeyInfo] = [:]
        for info in all { if let code = info.keyCode { map[code] = info } }
        return map
    }()

    private static let deviceMasks: [UInt16: UInt64] = [
        0x3B: 0x01, 0x38: 0x02, 0x3C: 0x04, 0x37: 0x08, 0x36: 0x10, 0x3A: 0x20, 0x3D: 0x40, 0x3E: 0x2000,
    ]

    private typealias Row = (Int, String, KeyGroup, UInt16?)

    private static let rows: [Row] = letters + digits + symbols + editing + function + modifiers + keypad + other

    private static let letters: [Row] = {
        let codes: [UInt16] = [0x00, 0x0B, 0x08, 0x02, 0x0E, 0x03, 0x05, 0x04, 0x22, 0x26, 0x28, 0x25, 0x2E,
                               0x2D, 0x1F, 0x23, 0x0C, 0x0F, 0x01, 0x11, 0x20, 0x09, 0x0D, 0x07, 0x10, 0x06]
        return codes.enumerated().map { i, code in
            (0x04 + i, String(UnicodeScalar(UInt8(65 + i))), .letters, code)
        }
    }()

    private static let digits: [Row] = {
        let codes: [UInt16] = [0x12, 0x13, 0x14, 0x15, 0x17, 0x16, 0x1A, 0x1C, 0x19, 0x1D]
        return codes.enumerated().map { i, code in (0x1E + i, String((i + 1) % 10), .digits, code) }
    }()

    private static let symbols: [Row] = [
        (0x2D, "- _", .symbols, 0x1B), (0x2E, "= +", .symbols, 0x18), (0x2F, "[ {", .symbols, 0x21),
        (0x30, "] }", .symbols, 0x1E), (0x31, "\\ |", .symbols, 0x2A), (0x33, "; :", .symbols, 0x29),
        (0x34, "' \"", .symbols, 0x27), (0x35, "` ~", .symbols, 0x32), (0x36, ", <", .symbols, 0x2B),
        (0x37, ". >", .symbols, 0x2F), (0x38, "/ ?", .symbols, 0x2C), (0x64, "ISO 추가 키", .symbols, 0x0A),
    ]

    private static let editing: [Row] = [
        (0x28, "Return", .editing, 0x24), (0x29, "Esc", .editing, 0x35), (0x2A, "Delete (⌫)", .editing, 0x33),
        (0x2B, "Tab", .editing, 0x30), (0x2C, "Space", .editing, 0x31), (0x39, "Caps Lock", .editing, 0x39),
        (0x49, "Help / Insert", .editing, 0x72), (0x4A, "Home", .editing, 0x73), (0x4B, "Page Up", .editing, 0x74),
        (0x4C, "Forward Delete (⌦)", .editing, 0x75), (0x4D, "End", .editing, 0x77), (0x4E, "Page Down", .editing, 0x79),
        (0x4F, "→ 오른쪽 화살표", .editing, 0x7C), (0x50, "← 왼쪽 화살표", .editing, 0x7B),
        (0x51, "↓ 아래쪽 화살표", .editing, 0x7D), (0x52, "↑ 위쪽 화살표", .editing, 0x7E),
    ]

    private static let function: [Row] = {
        let f1to12: [UInt16] = [0x7A, 0x78, 0x63, 0x76, 0x60, 0x61, 0x62, 0x64, 0x65, 0x6D, 0x67, 0x6F]
        let f13to20: [UInt16] = [0x69, 0x6B, 0x71, 0x6A, 0x40, 0x4F, 0x50, 0x5A]
        var rows: [Row] = f1to12.enumerated().map { i, code in (0x3A + i, "F\(i + 1)", .function, code) }
        rows += f13to20.enumerated().map { i, code in (0x68 + i, "F\(13 + i)", .function, code) }
        rows += (0..<4).map { i in (0x70 + i, "F\(21 + i)", .function, nil) }
        return rows
    }()

    private static let modifiers: [Row] = [
        (0xE0, "왼쪽 Control", .modifiers, 0x3B), (0xE1, "왼쪽 Shift", .modifiers, 0x38),
        (0xE2, "왼쪽 Option", .modifiers, 0x3A), (0xE3, "왼쪽 Command", .modifiers, 0x37),
        (0xE4, "오른쪽 Control", .modifiers, 0x3E), (0xE5, "오른쪽 Shift", .modifiers, 0x3C),
        (0xE6, "오른쪽 Option", .modifiers, 0x3D), (0xE7, "오른쪽 Command", .modifiers, 0x36),
    ]

    private static let keypad: [Row] = [
        (0x53, "키패드 Clear", .keypad, 0x47), (0x54, "키패드 /", .keypad, 0x4B), (0x55, "키패드 *", .keypad, 0x43),
        (0x56, "키패드 -", .keypad, 0x4E), (0x57, "키패드 +", .keypad, 0x45), (0x58, "키패드 Enter", .keypad, 0x4C),
        (0x59, "키패드 1", .keypad, 0x53), (0x5A, "키패드 2", .keypad, 0x54), (0x5B, "키패드 3", .keypad, 0x55),
        (0x5C, "키패드 4", .keypad, 0x56), (0x5D, "키패드 5", .keypad, 0x57), (0x5E, "키패드 6", .keypad, 0x58),
        (0x5F, "키패드 7", .keypad, 0x59), (0x60, "키패드 8", .keypad, 0x5B), (0x61, "키패드 9", .keypad, 0x5C),
        (0x62, "키패드 0", .keypad, 0x52), (0x63, "키패드 .", .keypad, 0x41), (0x67, "키패드 =", .keypad, 0x51),
        (0x85, "키패드 , (JIS)", .keypad, 0x5F),
    ]

    private static let other: [Row] = [
        (0x46, "Print Screen", .other, nil), (0x47, "Scroll Lock", .other, nil), (0x48, "Pause", .other, nil),
        (0x65, "Application (메뉴)", .other, 0x6E), (0x66, "Power", .other, 0x7F),
        (0x7F, "음소거", .other, 0x4A), (0x80, "볼륨 올리기", .other, 0x48), (0x81, "볼륨 내리기", .other, 0x49),
        (0x87, "JIS _ (Ro)", .other, 0x5E), (0x89, "JIS ¥", .other, 0x5D),
        (0x90, "한/영 (Lang1)", .other, 0x68), (0x91, "영문 (Lang2)", .other, 0x66),
    ]
}
