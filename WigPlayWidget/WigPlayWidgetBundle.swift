import WidgetKit
import SwiftUI

/// Widget extension entry point.
///
/// Like the main app, it registers the built-in templates on launch so the
/// provider can resolve the active template by kind and render its board.
@main
struct WigPlayWidgetBundle: WidgetBundle {
    init() {
        registerBuiltinTemplates()
    }

    var body: some Widget {
        WigPlayWidget()
    }
}
