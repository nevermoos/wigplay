import Foundation

/// Registers all built-in templates into the process-local `TemplateRegistry`.
///
/// Call this from both the main app (`WigPlayApp.init`) and the widget
/// extension (`WigPlayWidgetBundle.init`) so each process can resolve
/// templates by kind. New games are added here as they are implemented.
///
/// NOTE: concrete templates (Gomoku, LightBoard, ...) are registered in a
/// later commit; this placeholder keeps the architecture compilable until then.
public func registerBuiltinTemplates() {
    // Templates are wired up in the dedicated feature commit.
}
