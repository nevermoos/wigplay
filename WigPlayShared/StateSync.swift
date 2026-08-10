import Foundation

/// Cross-process signalling between the main app and the widget extension.
///
/// Both processes share the same App Group, but `UserDefaults` writes are not
/// observed automatically across processes. We post a lightweight Darwin
/// notification whenever state changes so the other process can refresh.
public enum StateSync {

    /// Posts a `stateChanged` Darwin notification (safe to call from any thread).
    public static func postStateChanged() {
        let name = CFNotificationName(WidgetConstants.stateChangedNotification as CFString)
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            name,
            nil,
            nil,
            true
        )
    }

    /// Registers `block` to run whenever any process posts `stateChanged`.
    /// The returned token must be retained for the observer to stay alive.
    public static func observe(_ block: @escaping () -> Void) -> StateSyncToken {
        let box = ObserverBox(block)
        let observer = Unmanaged.passRetained(box).toOpaque()
        let name = CFNotificationName(WidgetConstants.stateChangedNotification as CFString)

        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            observer,
            { _, observerRef, _, _, _ in
                guard let observerRef else { return }
                let box = Unmanaged<ObserverBox>.fromOpaque(observerRef).takeUnretainedValue()
                DispatchQueue.main.async { box.run() }
            },
            name.rawValue,
            nil,
            .deliverImmediately
        )

        let token = StateSyncToken.make()
        token.observer = observer
        return token
    }
}

private final class ObserverBox {
    let run: () -> Void
    init(_ run: @escaping () -> Void) { self.run = run }
}

/// Retains a Darwin-notification observer for its lifetime.
public final class StateSyncToken {
    fileprivate var observer: UnsafeMutableRawPointer?
    fileprivate init() {}

    fileprivate static func make() -> StateSyncToken { StateSyncToken() }

    deinit {
        if let observer {
            CFNotificationCenterRemoveObserver(
                CFNotificationCenterGetDarwinNotifyCenter(),
                observer,
                nil,
                nil
            )
            Unmanaged<ObserverBox>.fromOpaque(observer).release()
        }
    }
}
