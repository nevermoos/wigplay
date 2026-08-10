import WidgetKit
import SwiftUI

/// Timeline provider driven entirely by the shared store.
///
/// We render a single entry and use `.never` as the reload policy, because
/// state changes are event-driven: every `WidgetTapIntent` mutates the shared
/// state and then calls `WidgetCenter.reloadTimelines`. The provider simply
/// reads the active template + its current state and hands it to the view.
struct Provider: TimelineProvider {
    private let store = AppGroupStore.shared
    private let registry = TemplateRegistry.shared

    func placeholder(in context: Context) -> Entry {
        Entry(date: Date(), kind: registry.defaultKind ?? "", stateData: Data())
    }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(date: Date(), kind: currentKind, stateData: currentData))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let entry = Entry(date: Date(), kind: currentKind, stateData: currentData)
        completion(Timeline(entries: [entry], policy: .never))
    }

    private var currentKind: String {
        store.activeTemplateKind ?? registry.defaultKind ?? ""
    }

    private var currentData: Data {
        guard let kind = store.activeTemplateKind ?? registry.defaultKind,
              let template = registry.template(for: kind) else { return Data() }
        return template.loadState(store)
    }
}

/// A point-in-time snapshot of which template is active and its encoded state.
struct Entry: TimelineEntry {
    let date: Date
    let kind: String
    let stateData: Data
}

/// The single exported widget. Large size (`.systemLarge`) so a full board
/// (e.g. 15×15 Gomoku) is comfortably tappable.
struct WigPlayWidget: Widget {
    let kind = WidgetConstants.widgetKind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            WidgetBoardView(entry: entry)
        }
        .configurationDisplayName("WigPlay 互动棋盘")
        .description("在桌面运行小游戏：五子棋等")
        .supportedFamilies([.systemLarge])
    }
}

/// Resolves the active template and renders its board; falls back to a hint
/// when no template has been selected in the app yet.
struct WidgetBoardView: View {
    let entry: Entry

    var body: some View {
        if let template = TemplateRegistry.shared.template(for: entry.kind),
           !entry.kind.isEmpty {
            template.boardView(stateData: entry.stateData)
        } else {
            VStack(spacing: 8) {
                Image(systemName: "square.grid.3x3.fill")
                    .font(.largeTitle)
                Text("打开 WigPlay App\n选择一个模板")
                    .multilineTextAlignment(.center)
                    .font(.callout)
            }
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
        }
    }
}
