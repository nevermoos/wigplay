import SwiftUI

/// Main app entry point.
///
/// On launch we register the built-in templates into this process' registry
/// so the gallery can list them and the host board can resolve the active one.
@main
struct WigPlayApp: App {
    init() {
        registerBuiltinTemplates()
    }

    var body: some Scene {
        WindowGroup {
            ComponentLibraryView()
        }
    }
}
