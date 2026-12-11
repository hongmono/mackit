import Foundation
import MacKitCore

private let hammerspoonEntry = KeyMappingEntry.rightCommandToF18
private let capsToCtrl = KeyMappingEntry(src: 0x7_0000_0039, dst: 0x7_0000_00E0)

func runKeyMappingChecks() {
    expect("rightCommandToF18 values", hammerspoonEntry.src == 30064771303 && hammerspoonEntry.dst == 30064771181)

    let merged = UserKeyMapping.adding([hammerspoonEntry], to: [capsToCtrl])
    expect("add keeps other entries", merged == [capsToCtrl, hammerspoonEntry], "\(merged)")
    expect("add is idempotent", UserKeyMapping.adding([hammerspoonEntry], to: merged) == merged)
    expect("add into empty", UserKeyMapping.adding([hammerspoonEntry], to: []) == [hammerspoonEntry])
    let replaced = UserKeyMapping.adding([hammerspoonEntry], to: [KeyMappingEntry(src: hammerspoonEntry.src, dst: 1)])
    expect("add replaces same-src entry", replaced == [hammerspoonEntry], "\(replaced)")

    let removed = UserKeyMapping.removing([hammerspoonEntry], from: merged)
    expect("remove only ours", removed == [capsToCtrl], "\(removed)")
    expect("remove from only-ours gives empty", UserKeyMapping.removing([hammerspoonEntry], from: [hammerspoonEntry]).isEmpty)
    expect("remove keeps same-src other-dst", UserKeyMapping.removing(
        [hammerspoonEntry], from: [KeyMappingEntry(src: hammerspoonEntry.src, dst: 1)]).count == 1)

    expect("set argument json", UserKeyMapping.setArgument([capsToCtrl, hammerspoonEntry])
        == #"{"UserKeyMapping":[{"HIDKeyboardModifierMappingSrc":30064771129,"HIDKeyboardModifierMappingDst":30064771296},{"HIDKeyboardModifierMappingSrc":30064771303,"HIDKeyboardModifierMappingDst":30064771181}]}"#,
        UserKeyMapping.setArgument([capsToCtrl, hammerspoonEntry]))
    expect("set argument empty", UserKeyMapping.setArgument([]) == #"{"UserKeyMapping":[]}"#)

    let dump = """
    RegistryID  Key                   Value
    1000008e0   UserKeyMapping   (
            {
            HIDKeyboardModifierMappingDst = 30064771181;
            HIDKeyboardModifierMappingSrc = 30064771303;
        },
            {
            HIDKeyboardModifierMappingDst = 30064771296;
            HIDKeyboardModifierMappingSrc = 30064771129;
        }
    )
    1000008b8   UserKeyMapping   (null)
    100000818   UserKeyMapping   (
            {
            HIDKeyboardModifierMappingDst = 30064771181;
            HIDKeyboardModifierMappingSrc = 30064771303;
        }
    )
    """
    let blocks = UserKeyMapping.parseServiceDump(dump)
    expect("parse dump blocks", blocks.count == 3 && blocks[0].count == 2 && blocks[1].isEmpty && blocks[2] == [hammerspoonEntry],
           "\(blocks)")
    expect("parse dump union", UserKeyMapping.union(blocks) == [hammerspoonEntry, capsToCtrl], "\(UserKeyMapping.union(blocks))")
    expect("parse empty output", UserKeyMapping.parseServiceDump("").isEmpty)
}

func runTuningChecks() {
    let t = TipTapPreset.original.tuning
    expect("Original preset equals the 9 original values",
           t.maxTapDuration == 0.30 && t.maxTapMovement == 0.045 && t.maxAnchorMovement == 0.060
            && t.minHorizontalGap == 0.055 && t.maxVerticalGap == 0.35 && t.maxFingerDistance == 0.25
            && t.minAnchorLead == 0.035 && t.triggerCooldown == 0.12 && t.keyEventDelay == 0.010
            && t.edgeBand == 0)
    expect("sensitive allows more than dull",
           TipTapTuning.sensitive.maxTapDuration > TipTapTuning.dull.maxTapDuration
            && TipTapTuning.sensitive.minHorizontalGap < TipTapTuning.dull.minHorizontalGap)

    // 0.40 초 탭은 원본이 거르고 민감 프리셋은 받는다.
    expect("tuning injection changes outcome",
           run(TipTapRecognizer(tuning: .original), tapX: 0.3, up: 0.45) == nil
            && run(TipTapRecognizer(tuning: .sensitive), tapX: 0.3, up: 0.45) == .left)

    var edge = TipTapTuning.original
    edge.edgeBand = 0.05
    func edgeTap(_ tuning: TipTapTuning) -> TabDirection? {
        let r = TipTapRecognizer(tuning: tuning)
        var out: TabDirection?
        for f in [
            [s(1, 0.80, 0.5, .touching, 0)],
            [s(1, 0.80, 0.5, .touching, 0.1), s(2, 0.97, 0.5, .touching, 0.1)],
            [s(1, 0.80, 0.5, .touching, 0.2), s(2, 0.97, 0.5, .ended, 0.2)],
        ] { if let d = r.process(f) { out = d } }
        return out
    }
    expect("edge band blocks tap that starts at the edge", edgeTap(edge) == nil)
    expect("edge band off by default accepts same tap", edgeTap(.original) == .right)
}

final class FakeAppWatcher: AppWatching {
    var frontmostBundleID: String?
}

func runPipelineChecks() {
    let watcher = FakeAppWatcher()
    var disabled: Set<String> = ["com.example.disabled"]
    var fired: [TabDirection] = []
    let pipeline = TipTapPipeline(recognizer: TipTapRecognizer(), appWatcher: watcher,
                                  disabledBundleIDs: { disabled }, onRecognized: { fired.append($0) })

    func tap(base: Double, x: Double = 0.3) {
        pipeline.handle([s(1, 0.5, 0.5, .touching, base)])
        pipeline.handle([s(1, 0.5, 0.5, .touching, base + 0.1), s(2, x, 0.5, .touching, base + 0.1)])
        pipeline.handle([s(1, 0.5, 0.5, .touching, base + 0.2), s(2, x, 0.5, .ended, base + 0.2)])
        pipeline.handle([s(1, 0.5, 0.5, .ended, base + 0.3)])
    }

    watcher.frontmostBundleID = "com.apple.Safari"
    tap(base: 0)
    expect("enabled app switches tab", fired == [.left], "\(fired)")

    watcher.frontmostBundleID = "com.example.disabled"
    tap(base: 10)
    tap(base: 20, x: 0.7)
    expect("disabled app suppresses switching", fired == [.left], "\(fired)")

    watcher.frontmostBundleID = "com.apple.Safari"
    tap(base: 30, x: 0.7)
    expect("leaving disabled app resumes switching", fired == [.left, .right], "\(fired)")

    pipeline.handle([s(1, 0.5, 0.5, .touching, 40)])
    pipeline.handle([s(1, 0.5, 0.5, .touching, 40.1), s(2, 0.3, 0.5, .touching, 40.1)])
    watcher.frontmostBundleID = "com.example.disabled"
    pipeline.handle([s(1, 0.5, 0.5, .touching, 40.15), s(2, 0.3, 0.5, .touching, 40.15)])
    watcher.frontmostBundleID = "com.apple.Safari"
    pipeline.handle([s(1, 0.5, 0.5, .touching, 40.2), s(2, 0.3, 0.5, .ended, 40.2)])
    expect("gesture split by a disabled app does not fire half a gesture", fired == [.left, .right], "\(fired)")

    disabled = []
    watcher.frontmostBundleID = "com.example.disabled"
    tap(base: 50)
    expect("removing app from list re-enables it", fired.count == 3, "\(fired)")
}

func runRulesAndSettingsChecks() {
    expect("Ghostty rule by bundle id",
           AppInputRule.inputSource(for: "com.mitchellh.ghostty") == InputSourceID.english)
    expect("no rule for other apps", AppInputRule.inputSource(for: "com.apple.Safari") == nil
            && AppInputRule.inputSource(for: nil) == nil)
    expect("tab strategy table", TabStrategyTable.strategy(for: "com.openai.codex") == .commandShiftBrackets
            && TabStrategyTable.strategy(for: "com.apple.Safari") == .menuThenControlTab
            && TabStrategyTable.strategy(for: nil) == .menuThenControlTab)
    expect("menu titles are the original four",
           TabMenuTitles.titles(for: .left) == ["이전 탭 선택", "이전 탭 보기", "Select Previous Tab", "Show Previous Tab"]
            && TabMenuTitles.titles(for: .right, extra: ["X"]).contains("X"))
    let hud = HUDStyle()
    expect("HUD default labels", hud.label(for: InputSourceID.korean) == " 🇰🇷 가나다 "
            && hud.label(for: InputSourceID.english) == " 🇺🇸 ABC "
            && hud.label(for: "com.example.other") == "com.example.other")

    let suite = "com.hongmono.mackit.selftest.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }
    let store = SettingsStore(defaults: defaults)
    expect("features default to enabled", store.isFeatureEnabled("tipTap"))
    store.setFeature("tipTap", enabled: false)
    expect("feature toggle persists", !SettingsStore(defaults: defaults).isFeatureEnabled("tipTap")
            && defaults.object(forKey: "feature.tipTap.enabled") as? Bool == false)
    expect("preset defaults to original", store.tipTapTuning == .original)
    store.tipTapPreset = .dull
    store.tipTapEdgeFilter = true
    expect("preset and edge filter feed tuning", store.tipTapTuning.maxTapDuration == TipTapTuning.dull.maxTapDuration
            && store.tipTapTuning.edgeBand == SettingsStore.edgeBandWidth)
    store.setTipTapDisabled(true, for: "com.example.a")
    store.setTipTapDisabled(true, for: "com.example.a")
    store.setTipTapDisabled(true, for: "com.example.b")
    expect("disabled list stores each id once", store.tipTapDisabledBundleIDs == ["com.example.a", "com.example.b"])
    store.setTipTapDisabled(false, for: "com.example.a")
    expect("disabled list removal", store.tipTapDisabledBundleIDs == ["com.example.b"]
            && !store.isTipTapDisabled(for: "com.example.a"))

    expect("unsaved rules fall back to defaults without writing",
           store.keyRemapRules == KeyRemapRule.defaults && store.appInputRules == AppInputRule.defaults
            && store.hudStyle == HUDStyle() && defaults.data(forKey: "keyRemap.rules") == nil)
    let saved = [KeyRemapRule(from: HIDKey(usage: 0x39), to: HIDKey(usage: 0xE0)), KeyRemapRule(from: .rightCommand, to: .f18)]
    store.keyRemapRules = saved
    store.keyRemapRules = Array(saved.dropLast())
    expect("saved rules persist, including an empty list",
           SettingsStore(defaults: defaults).keyRemapRules == Array(saved.dropLast())
            && { store.keyRemapRules = []; return SettingsStore(defaults: defaults).keyRemapRules.isEmpty }())
    var style = HUDStyle()
    style.fontSize = 22
    style.position = .bottom
    style.setLabel("한", for: InputSourceID.korean)
    store.hudStyle = style
    expect("HUD style persists", SettingsStore(defaults: defaults).hudStyle == style)
    store.appInputRules = []
    expect("app input rules persist empty", SettingsStore(defaults: defaults).appInputRules.isEmpty)
}

func runTraceChecks() {
    func tapEvents(base: Double, x: Double, startSeq: Int) -> [TraceRecord] {
        [
            TraceRecord(seq: startSeq, t: base, id: 1, dev: 9, x: 0.5, y: 0.5, phase: .touching),
            TraceRecord(seq: startSeq + 1, t: base + 0.1, id: 1, dev: 9, x: 0.5, y: 0.5, phase: .touching),
            TraceRecord(seq: startSeq + 1, t: base + 0.1, id: 2, dev: 9, x: x, y: 0.5, phase: .touching),
            TraceRecord(seq: startSeq + 2, t: base + 0.2, id: 1, dev: 9, x: 0.5, y: 0.5, phase: .touching),
            TraceRecord(seq: startSeq + 2, t: base + 0.2, id: 2, dev: 9, x: x, y: 0.5, phase: .ended),
            TraceRecord(seq: startSeq + 3, t: base + 0.25, id: 1, dev: 9, x: 0.5, y: 0.5, phase: .ended),
        ]
    }
    let records = tapEvents(base: 0, x: 0.3, startSeq: 0) + tapEvents(base: 2, x: 0.7, startSeq: 4)

    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("mackit-selftest-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: dir) }
    do {
        let recorder = try TraceRecorder(directory: dir, name: "t.jsonl")
        var bySeq: [Int: [TouchSample]] = [:]
        for r in records {
            bySeq[r.seq, default: []].append(TouchSample(id: r.id, device: r.dev, x: r.x, y: r.y, phase: r.phase, timestamp: r.t))
        }
        for seq in bySeq.keys.sorted() { recorder.append(bySeq[seq] ?? []) }
        recorder.close()
        let loaded = try TraceFormat.read(recorder.url)
        expect("trace file round trip", loaded == records, "\(loaded.count) vs \(records.count)")
        let result = TraceReplay.replay(loaded)
        expect("synthetic trace replays to left then right",
               result.recognitions.map(\.direction) == [.left, .right], "\(result.recognitions)")
        expect("synthetic trace is stable", result.stability.isStable && result.stability.deviceKeys == [9],
               "\(result.stability)")
    } catch {
        expect("trace file round trip", false, "\(error)")
    }

    var unstable = records
    unstable.append(TraceRecord(seq: 100, t: 9, id: 1, dev: 10, x: 0.5, y: 0.5, phase: .touching))
    let bad = TraceReplay.replay(unstable)
    expect("replay flags a touch id that changes device key", bad.stability.idDeviceMismatches == 1 && !bad.stability.isStable)

    let vanishing = [
        TraceRecord(seq: 0, t: 0, id: 1, dev: 9, x: 0.5, y: 0.5, phase: .touching),
        TraceRecord(seq: 0, t: 0, id: 2, dev: 9, x: 0.3, y: 0.5, phase: .touching),
        TraceRecord(seq: 1, t: 0.1, id: 1, dev: 9, x: 0.5, y: 0.5, phase: .touching),
    ]
    expect("replay flags a touch that vanishes without ending", TraceReplay.replay(vanishing).stability.vanishedWithoutEnd == 1)
}
