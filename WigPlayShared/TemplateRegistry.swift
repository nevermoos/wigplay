import Foundation

/// Central registry of every built-in (and third-party) widget template.
///
/// Both the main app and the widget extension populate their own in-process
/// copy via `registerBuiltinTemplates()` at launch, then look templates up by
/// `kind` to render the active board or apply a tap.
public final class TemplateRegistry {

    public static let shared = TemplateRegistry()

    private var templates: [String: AnyWidgetTemplate] = [:]
    private let lock = NSLock()

    private init() {}

    /// Registers a type-erased template.
    public func register(_ template: AnyWidgetTemplate) {
        lock.lock(); defer { lock.unlock() }
        templates[template.kind] = template
    }

    /// Registers any `WidgetGameTemplate` conformer.
    public func register<T: WidgetGameTemplate>(_ template: T) {
        register(AnyWidgetTemplate(template))
    }

    /// Looks up a template by its `kind`.
    public func template(for kind: String) -> AnyWidgetTemplate? {
        lock.lock(); defer { lock.unlock() }
        return templates[kind]
    }

    /// All registered templates, sorted by display name.
    public var allTemplates: [AnyWidgetTemplate] {
        lock.lock(); defer { lock.unlock() }
        return templates.values.sorted { $0.displayName < $1.displayName }
    }

    /// A reasonable default template kind (first registered).
    public var defaultKind: String? {
        lock.lock(); defer { lock.unlock() }
        return templates.first?.key
    }
}
