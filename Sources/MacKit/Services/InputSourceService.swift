import AppKit
import Carbon

struct InputSourceInfo: Hashable {
    let id: String
    let name: String
}

final class InputSourceService {
    /// 켜 둔(선택 가능한) 키보드 입력 소스.
    func enabledSources() -> [InputSourceInfo] {
        let filter = [kTISPropertyInputSourceCategory as String: kTISCategoryKeyboardInputSource as String,
                      kTISPropertyInputSourceIsSelectCapable as String: true] as CFDictionary
        guard let list = TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource] else { return [] }
        return list.compactMap { src in
            guard let id = string(src, kTISPropertyInputSourceID) else { return nil }
            return InputSourceInfo(id: id, name: string(src, kTISPropertyLocalizedName) ?? id)
        }
    }

    private func string(_ src: TISInputSource, _ key: CFString) -> String? {
        guard let raw = TISGetInputSourceProperty(src, key) else { return nil }
        return Unmanaged<CFString>.fromOpaque(raw).takeUnretainedValue() as String
    }

    func currentID() -> String? {
        let src = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        guard let raw = TISGetInputSourceProperty(src, kTISPropertyInputSourceID) else { return nil }
        return Unmanaged<CFString>.fromOpaque(raw).takeUnretainedValue() as String
    }

    func select(_ id: String) {
        let filter = [kTISPropertyInputSourceID as String: id] as CFDictionary
        guard let list = TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource],
              let src = list.first else {
            log.error("input source not found: \(id, privacy: .public)")
            return
        }
        let status = TISSelectInputSource(src)
        log.info("select \(id, privacy: .public) status=\(status)")
    }

    func observeChanges(_ handler: @escaping () -> Void) -> NSObjectProtocol {
        DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
            object: nil, queue: .main
        ) { _ in handler() }
    }

    func removeObserver(_ token: NSObjectProtocol) {
        DistributedNotificationCenter.default().removeObserver(token)
    }
}
