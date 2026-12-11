import AppKit

enum Permission: Hashable {
    case accessibility
}

enum FeatureStatus: Equatable {
    case on(String?)
    case off
    case needsPermission
    case failed(String)

    var text: String {
        switch self {
        case .on(let detail): return detail.map { "켜짐 (\($0))" } ?? "켜짐"
        case .off: return "꺼짐"
        case .needsPermission: return "권한 필요"
        case .failed(let reason): return "오류: \(reason)"
        }
    }
}

/// 기능 하나. 파일 하나로 만들고 AppDelegate 의 목록에 한 줄을 더하면 붙는다.
protocol Feature: AnyObject {
    var id: String { get }
    var title: String { get }
    var requiredPermissions: Set<Permission> { get }
    /// start 이후 기능이 스스로 보는 상태. 꺼짐·권한 필요는 레지스트리가 정한다.
    var status: FeatureStatus { get }
    func start(context: FeatureContext)
    /// 정리가 끝나면 completion 을 부른다(hidutil 처럼 백그라운드 큐에서 끝나는 정리가 있어서 비동기다).
    func stop(completion: @escaping () -> Void)
    func menuItems() -> [NSMenuItem]
}

extension Feature {
    func menuItems() -> [NSMenuItem] { [] }
}
