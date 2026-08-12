import Foundation

/// Registers all built-in templates into the process-local `TemplateRegistry`.
///
/// Call this from both the main app (`WigPlayApp.init`) and the widget
/// extension (`WigPlayWidgetBundle.init`) so each process can resolve
/// templates by kind. New games are added here as they are implemented.
public func registerBuiltinTemplates() {
    TemplateRegistry.shared.register(GomokuTemplate())
    TemplateRegistry.shared.register(PokerTemplate())
    TemplateRegistry.shared.register(CalculatorTemplate())
}
