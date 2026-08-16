import SwiftUI

/// Main app entry point.
///
/// On launch we register the built-in templates into this process' registry
/// so the gallery can list them and the host board can resolve the active one.
@main
struct WigPlayApp: App {
    init() {
        registerBuiltinTemplates()
        // Seed example JSX scripts into the shared App Group on first launch so
        // the script widget picker and library are never empty.
        ScriptWidgetStore.ensureDefaultScripts()
    }

    var body: some Scene {
        WindowGroup {
            ComponentLibraryView()
        }
    }
}
