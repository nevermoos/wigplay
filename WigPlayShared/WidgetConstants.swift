import Foundation

/// Shared constants used by both the main app and the widget extension.
public enum WidgetConstants {

    /// App Group suite name. Both targets must enable this App Group in their
    /// entitlements so they can read/write the same `UserDefaults` container.
    public static let appGroupID = "group.com.wigplay"

    /// The single WidgetKit kind exposed by the framework. Which *template*
    /// is currently shown is selected at runtime via the shared store, so the
    /// framework can host many templates behind one widget kind.
    public static let widgetKind = "com.wigplay.widget.board"

    /// Darwin notification name posted whenever shared game state changes,
    /// allowing the main app to refresh its mirrored board live.
    public static let stateChangedNotification = "com.wigplay.stateChanged"

    /// Key under which the active template kind is persisted.
    public static let activeTemplateKey = "wigplay.activeTemplateKind"

    /// Builds the per-template state storage key.
    public static func stateKey(for kind: String) -> String {
        "wigplay.state.\(kind)"
    }
}
