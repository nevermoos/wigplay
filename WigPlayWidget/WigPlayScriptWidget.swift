//
//  WigPlayScriptWidget.swift
//  WigPlayWidget
//
//  The home-screen widget that renders a user-authored JSX script. Mirrors
//  ScriptWidget's widget extension: an AppIntentConfiguration lets the user
//  pick one of their saved scripts (dynamic options come from the shared App
//  Group), and the entry view runs the script through the migrated runtime and
//  renders the resulting element tree.
//

import SwiftUI
import WidgetKit
import AppIntents

// MARK: - Configuration intent

struct WigPlayScriptWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "脚本组件"
    static var description = IntentDescription("选择一段 JavaScript 脚本来渲染自定义小组件界面。在 WigPlay App 中编辑脚本。")

    @Parameter(title: "脚本", optionsProvider: ScriptOptionsProvider())
    var scriptName: String?

    @Parameter(title: "参数", default: "")
    var parameter: String

    static var parameterSummary: some ParameterSummary {
        Summary()
    }

    /// Dynamically lists saved scripts from the shared App Group so the picker
    /// is always up to date with what the user created in the app.
    struct ScriptOptionsProvider: DynamicOptionsProvider {
        func results() async throws -> [String] {
            let names = ScriptWidgetStore.listScriptNames()
            if names.isEmpty {
                return ["（请先在 App 中创建脚本）"]
            }
            return names
        }
    }
}

// MARK: - Timeline

struct WigPlayScriptTimelineEntry: TimelineEntry {
    let isPreview: Bool
    let date: Date
    let scriptName: String
    let parameter: String
}

struct WigPlayScriptTimelineProvider: AppIntentTimelineProvider {

    func placeholder(in context: Context) -> WigPlayScriptTimelineEntry {
        return WigPlayScriptTimelineEntry(isPreview: true, date: Date(), scriptName: "", parameter: "")
    }

    func snapshot(for configuration: WigPlayScriptWidgetIntent, in context: Context) async -> WigPlayScriptTimelineEntry {
        return WigPlayScriptTimelineEntry(isPreview: context.isPreview,
                                           date: Date(),
                                           scriptName: configuration.scriptName ?? "",
                                           parameter: configuration.parameter ?? "")
    }

    func timeline(for configuration: WigPlayScriptWidgetIntent, in context: Context) async -> Timeline<WigPlayScriptTimelineEntry> {
        let entry = WigPlayScriptTimelineEntry(isPreview: false,
                                                date: Date(),
                                                scriptName: configuration.scriptName ?? "",
                                                parameter: configuration.parameter ?? "")
        return Timeline(entries: [entry], policy: .atEnd)
    }
}

// MARK: - Entry view

struct WigPlayScriptWidgetEntryView: View {
    @Environment(\.widgetFamily) private var widgetFamily
    let entry: WigPlayScriptTimelineEntry

    var body: some View {
        if entry.isPreview {
            WigPlayScriptPlaceholderView()
        } else if entry.scriptName.isEmpty {
            WigPlayScriptPlaceholderView(hint: "长按编辑此组件，选择一个脚本")
        } else {
            WigPlayScriptWidgetRootView(
                data: {
                    let object = WigPlayScriptDataObject(scriptName: entry.scriptName,
                                                          scriptParameter: entry.parameter,
                                                          widgetFamily: widgetFamily)
                    object.runScriptSync()
                    return object
                }()
            )
        }
    }
}

/// Lightweight placeholder shown in the widget gallery and before a script is
/// picked. Keeps a recognizable identity instead of a blank box.
struct WigPlayScriptPlaceholderView: View {
    var hint: String = "WigPlay 脚本组件"

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "curlybraces")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(.tint)
            Text(hint)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Widget

@available(iOS 17.0, *)
struct WigPlayScriptWidget: Widget {
    let kind = WigPlayScriptWidgetKind

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind,
                               intent: WigPlayScriptWidgetIntent.self,
                               provider: WigPlayScriptTimelineProvider()) { entry in
            WigPlayScriptWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("脚本组件")
        .description("用 JavaScript 自定义你的小组件界面。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
