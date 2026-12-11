import Foundation
import MacKitCore

private let capsToCtrl = KeyMappingEntry(src: 0x7_0000_0039, dst: 0x7_0000_00E0)
private let foreign = KeyMappingEntry(src: 0x7_0000_0035, dst: 0x7_0000_0029)

func runKeyRemapChecks() {
    let rcmdF18 = KeyRemapRule(from: .rightCommand, to: .f18)
    expect("default rule is right Command to F18", KeyRemapRule.defaults == [rcmdF18]
            && rcmdF18.entry == KeyMappingEntry.rightCommandToF18)
    expect("HID value is page 7 or usage", HIDKey(usage: 0x39).hidutilValue == 0x7_0000_0039)
    expect("HIDKey encodes as a bare number",
           (try? JSONEncoder().encode(HIDKey.f18)).flatMap { String(data: $0, encoding: .utf8) } == "109"
            && (try? JSONDecoder().decode(HIDKey.self, from: Data("109".utf8))) == .f18)

    let a = KeyRemapRule(from: HIDKey(usage: 0x39), to: HIDKey(usage: 0xE0))
    let multi = UserKeyMapping.adding(KeyRemapRules.entries([a, rcmdF18]), to: [foreign])
    expect("several rules merge after foreign entries", multi == [foreign, a.entry, rcmdF18.entry], "\(multi)")
    expect("removing the set leaves only foreign entries",
           UserKeyMapping.removing(KeyRemapRules.entries([a, rcmdF18]), from: multi) == [foreign])

    let edited = KeyRemapRule(from: HIDKey(usage: 0x39), to: HIDKey(usage: 0xE3))
    let afterEdit = UserKeyMapping.replacing([a.entry, rcmdF18.entry], with: [edited.entry, rcmdF18.entry], in: multi)
    expect("editing a rule drops the old entry and adds the new one, keeping foreign",
           afterEdit == [foreign, edited.entry, rcmdF18.entry] && !afterEdit.contains(a.entry), "\(afterEdit)")
    let dropped = UserKeyMapping.replacing([a.entry, rcmdF18.entry], with: [rcmdF18.entry], in: multi)
    expect("deleting a rule removes only that entry", dropped == [foreign, rcmdF18.entry], "\(dropped)")
    expect("same-src foreign entry with other dst survives removal",
           UserKeyMapping.removing([a.entry], from: [KeyMappingEntry(src: a.entry.src, dst: 1)]).count == 1)

    expect("distinct rules are valid", KeyRemapRules.isValid([a, rcmdF18]) && KeyRemapRules.issues(in: [a, rcmdF18]).isEmpty)
    let dup = [a, KeyRemapRule(from: a.from, to: HIDKey(usage: 0xE3))]
    expect("duplicate from-key is rejected", !KeyRemapRules.isValid(dup)
            && KeyRemapRules.issues(in: dup) == [.duplicateFrom(a.from)])
    let same = [KeyRemapRule(from: .f18, to: .f18)]
    expect("from == to only warns", KeyRemapRules.isValid(same) && KeyRemapRules.issues(in: same) == [.sameKey(.f18)])

    expect("catalog usages are unique", Set(KeyCatalog.all.map(\.key)).count == KeyCatalog.all.count)
    expect("catalog key codes are unique",
           Set(KeyCatalog.all.compactMap(\.keyCode)).count == KeyCatalog.all.compactMap(\.keyCode).count)
    expect("key code to usage for Lua-table keys",
           KeyCatalog.key(forKeyCode: 0x36) == .rightCommand && KeyCatalog.key(forKeyCode: 0x4F) == .f18
            && KeyCatalog.key(forKeyCode: 0x00) == HIDKey(usage: 0x04) && KeyCatalog.key(forKeyCode: 0x2A) == HIDKey(usage: 0x31)
            && KeyCatalog.key(forKeyCode: 0x39) == HIDKey(usage: 0x39) && KeyCatalog.key(forKeyCode: 0x1D) == HIDKey(usage: 0x27))
    expect("fn has no HID mapping", KeyCatalog.key(forKeyCode: 0x3F) == nil)
    expect("names", HIDKey.rightCommand.name == "오른쪽 Command" && HIDKey.f18.name == "F18"
            && HIDKey(usage: 0x70).name == "F21" && HIDKey(usage: 0xFE).name == "HID 0xFE")
    expect("every F1 to F24 exists", (1...24).allSatisfy { n in KeyCatalog.all.contains { $0.name == "F\(n)" } })
    expect("search finds by name", KeyCatalog.search("f18").map(\.name) == ["F18"] && KeyCatalog.search("").count == KeyCatalog.all.count)
    expect("device masks for right Command only on modifiers",
           KeyCatalog.deviceMask(forKeyCode: 0x36) == 0x10 && KeyCatalog.deviceMask(forKeyCode: 0x4F) == nil)

    var rules = HUDStyle()
    expect("HUD default look is the original alert",
           rules.backgroundOpacity == 0.75 && rules.textOpacity == 0.75 && rules.fontSize == 40
            && rules.cornerRadius == 27 && rules.padding == 20 && rules.displaySeconds == 0.5
            && rules.fadeSeconds == 1 && rules.position == .center)
    rules.setLabel("", for: InputSourceID.english)
    expect("empty label falls back to the source id", rules.label(for: InputSourceID.english) == InputSourceID.english)
    let partial = try? JSONDecoder().decode(HUDStyle.self, from: Data(#"{"fontSize":30}"#.utf8))
    expect("missing HUD fields decode to defaults", partial?.fontSize == 30 && partial?.cornerRadius == 27
            && partial?.labels == HUDStyle.defaultLabels)
    expect("app rule upsert replaces by bundle id",
           AppInputRule.upserting(AppInputRule(bundleID: "a", inputSourceID: "y"),
                                  into: [AppInputRule(bundleID: "a", inputSourceID: "x")]) == [AppInputRule(bundleID: "a", inputSourceID: "y")])
}
