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
}
