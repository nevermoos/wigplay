//
//  ReloadWidgetAppIntent.swift
//  ScriptWidget
//
//  Created by ScriptWidget contributors.
//

import Foundation
import AppIntents
import WidgetKit

struct ReloadWidgetAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Refresh Script Widget"
    static var description = IntentDescription("Refreshes the WigPlay script widget timelines.")

    func perform() async throws -> some IntentResult {
        WidgetCenter.shared.reloadTimelines(ofKind: WigPlayScriptWidgetKind)
        return .result()
    }
}
