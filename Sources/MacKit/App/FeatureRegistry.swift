import Foundation
import MacKitCore

/// 켜진 기능만 시작하고, 권한이 바뀌면 권한이 필요한 기능을 다시 시작하며, 종료 때 전부 멈춘다.
final class FeatureRegistry {
    let features: [Feature]
    private let context: FeatureContext
    private var running = Set<String>()

    init(features: [Feature], context: FeatureContext) {
        self.features = features
        self.context = context
        context.permissions.onChange = { [weak self] _ in self?.permissionChanged() }
    }

    func feature<T: Feature>(_ type: T.Type) -> T? { features.compactMap { $0 as? T }.first }

    func startAll() {
        for feature in features { startIfPossible(feature) }
    }

    func stopAll(completion: @escaping () -> Void) {
        let group = DispatchGroup()
        for feature in features where running.contains(feature.id) {
            group.enter()
            running.remove(feature.id)
            feature.stop { group.leave() }
        }
        group.notify(queue: .main, execute: completion)
    }

    func isEnabled(_ feature: Feature) -> Bool {
        context.settings.isFeatureEnabled(feature.id)
    }

    func setEnabled(_ feature: Feature, _ enabled: Bool) {
        context.settings.setFeature(feature.id, enabled: enabled)
        if enabled {
            startIfPossible(feature)
        } else if running.remove(feature.id) != nil {
            feature.stop {}
        }
    }

    func isRunning(_ feature: Feature) -> Bool { running.contains(feature.id) }

    func status(of feature: Feature) -> FeatureStatus {
        if !isEnabled(feature) { return .off }
        if lacksPermission(feature) { return .needsPermission }
        return running.contains(feature.id) ? feature.status : .off
    }

    private func lacksPermission(_ feature: Feature) -> Bool {
        feature.requiredPermissions.contains(.accessibility) && !context.permissions.isTrusted
    }

    private func startIfPossible(_ feature: Feature) {
        guard isEnabled(feature), !running.contains(feature.id), !lacksPermission(feature) else { return }
        running.insert(feature.id)
        feature.start(context: context)
        log.info("feature started: \(feature.id, privacy: .public)")
    }

    private func permissionChanged() {
        for feature in features where feature.requiredPermissions.contains(.accessibility) {
            if running.contains(feature.id) {
                running.remove(feature.id)
                feature.stop { [weak self] in
                    DispatchQueue.main.async { self?.startIfPossible(feature) }
                }
            } else {
                startIfPossible(feature)
            }
        }
    }
}
