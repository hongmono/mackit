import Foundation

public protocol AppWatching: AnyObject {
    var frontmostBundleID: String? { get }
}

/// 앞 앱이 끄기 목록에 있으면 터치를 버리고 인식기를 리셋한다. 아니면 인식기에 넣는다.
public final class TipTapPipeline {
    public let recognizer: TipTapRecognizer
    private let appWatcher: AppWatching
    private let disabledBundleIDs: () -> Set<String>
    private let onRecognized: (TabDirection) -> Void

    public init(recognizer: TipTapRecognizer, appWatcher: AppWatching,
                disabledBundleIDs: @escaping () -> Set<String>,
                onRecognized: @escaping (TabDirection) -> Void) {
        self.recognizer = recognizer
        self.appWatcher = appWatcher
        self.disabledBundleIDs = disabledBundleIDs
        self.onRecognized = onRecognized
    }

    public func handle(_ samples: [TouchSample]) {
        if let id = appWatcher.frontmostBundleID, disabledBundleIDs().contains(id) {
            recognizer.reset()
            return
        }
        if let direction = recognizer.process(samples) {
            onRecognized(direction)
        }
    }
}
