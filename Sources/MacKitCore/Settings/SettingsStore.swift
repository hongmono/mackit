import Foundation

/// UserDefaults 위의 얇은 설정 저장소. 기능 켜기·끄기, 프리셋, TipTap 끄기 목록을 담는다.
public final class SettingsStore {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func isFeatureEnabled(_ id: String) -> Bool {
        defaults.object(forKey: "feature.\(id).enabled") as? Bool ?? true
    }

    public func setFeature(_ id: String, enabled: Bool) {
        defaults.set(enabled, forKey: "feature.\(id).enabled")
    }

    public var tipTapPreset: TipTapPreset {
        get { defaults.string(forKey: "tipTap.preset").flatMap(TipTapPreset.init(rawValue:)) ?? .original }
        set { defaults.set(newValue.rawValue, forKey: "tipTap.preset") }
    }

    public var tipTapEdgeFilter: Bool {
        get { defaults.bool(forKey: "tipTap.edgeFilter") }
        set { defaults.set(newValue, forKey: "tipTap.edgeFilter") }
    }

    public static let edgeBandWidth = 0.05

    public var tipTapTuning: TipTapTuning {
        var tuning = tipTapPreset.tuning
        tuning.edgeBand = tipTapEdgeFilter ? Self.edgeBandWidth : 0
        return tuning
    }

    public var tipTapDisabledBundleIDs: [String] {
        get { defaults.stringArray(forKey: "tipTap.disabledBundleIDs") ?? [] }
        set { defaults.set(newValue, forKey: "tipTap.disabledBundleIDs") }
    }

    public func isTipTapDisabled(for bundleID: String) -> Bool {
        tipTapDisabledBundleIDs.contains(bundleID)
    }

    public func setTipTapDisabled(_ disabled: Bool, for bundleID: String) {
        var list = tipTapDisabledBundleIDs.filter { $0 != bundleID }
        if disabled { list.append(bundleID) }
        tipTapDisabledBundleIDs = list
    }

    public func extraTabMenuTitles(for direction: TabDirection) -> [String] {
        defaults.stringArray(forKey: "tipTap.extraMenuTitles.\(direction.rawValue)") ?? []
    }

    /// 저장된 값이 없을 때만 기본값을 돌려준다. 기본값을 저장하지는 않는다.
    public var keyRemapRules: [KeyRemapRule] {
        get { decode("keyRemap.rules") ?? KeyRemapRule.defaults }
        set { encode(newValue, "keyRemap.rules") }
    }

    public var hudStyle: HUDStyle {
        get { decode("hud.style") ?? HUDStyle() }
        set { encode(newValue, "hud.style") }
    }

    public var appInputRules: [AppInputRule] {
        get { decode("appInput.rules") ?? AppInputRule.defaults }
        set { encode(newValue, "appInput.rules") }
    }

    private func decode<T: Decodable>(_ key: String) -> T? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }

    private func encode<T: Encodable>(_ value: T, _ key: String) {
        if let data = try? JSONEncoder().encode(value) { defaults.set(data, forKey: key) }
    }
}
