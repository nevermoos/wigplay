import Foundation

/// Thin wrapper around an App Group `UserDefaults` suite. This is the single
/// source of truth shared between the main app and the widget extension.
///
/// Game state lives under a per-template key (see `WidgetConstants.stateKey`),
/// while `activeTemplateKind` records which template the widget should render.
public final class AppGroupStore {

    /// Shared instance backed by the framework's App Group.
    public static let shared = AppGroupStore(suiteName: WidgetConstants.appGroupID)!

    private let defaults: UserDefaults

    /// Creates a store for the given App Group suite. Returns `nil` if the
    /// suite is unavailable (e.g. the App Group entitlement is missing).
    public init?(suiteName: String) {
        guard let defaults = UserDefaults(suiteName: suiteName) else { return nil }
        self.defaults = defaults
    }

    /// Decodes a `Codable` value previously saved under `key`.
    public func load<T: Codable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    /// Encodes and persists a `Codable` value under `key`.
    public func save<T: Codable>(_ value: T, forKey key: String) {
        defaults.set(try? JSONEncoder().encode(value), forKey: key)
        defaults.synchronize()
    }

    /// Removes the value stored under `key`.
    public func remove(forKey key: String) {
        defaults.removeObject(forKey: key)
        defaults.synchronize()
    }

    /// The kind of the template the widget should currently display.
    public var activeTemplateKind: String? {
        get { defaults.string(forKey: WidgetConstants.activeTemplateKey) }
        set {
            defaults.set(newValue, forKey: WidgetConstants.activeTemplateKey)
            defaults.synchronize()
        }
    }
}
