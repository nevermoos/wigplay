import WidgetKit
import SwiftUI

/// Timeline provider driven by the widget's configuration intent.
///
/// We render a single entry and use `.never` as the reload policy, because
/// state changes are event-driven: every `WidgetTapIntent` mutates the shared
/// state and then calls `WidgetCenter.reloadTimelines`. The provider simply
/// reads the *configured* game + its current state and hands it to the view.
struct Provider: AppIntentTimelineProvider {
    private let store = AppGroupStore.shared
    private let registry = TemplateRegistry.shared

    func placeholder(in context: Context) -> Entry {
        Entry(date: Date(), kind: registry.defaultKind ?? "", stateData: Data())
    }

    func snapshot(for configuration: ConfigureWidgetIntent, in context: Context) async -> Entry {
        let k = configuration.game.rawValue
        return Entry(date: Date(), kind: k, stateData: data(for: k))
    }

    func timeline(for configuration: ConfigureWidgetIntent, in context: Context) async -> Timeline<Entry> {
        let k = configuration.game.rawValue
        let entry = Entry(date: Date(), kind: k, stateData: data(for: k))
        return Timeline(entries: [entry], policy: .never)
    }

    private func data(for k: String) -> Data {
        guard let template = registry.template(for: k) else { return Data() }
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
///
/// Configurable via `ConfigureWidgetIntent`: in edit mode, tapping the widget
/// opens the system sheet to pick a game. The content is wrapped in
/// `containerBackground(for: .widget)` — required by WidgetKit for SwiftUI
/// widget content (otherwise the "widget background view is missing" error).
struct WigPlayWidget: Widget {
    let kind = WidgetConstants.widgetKind

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: ConfigureWidgetIntent.self,
            provider: Provider()
        ) { entry in
            WidgetBoardView(entry: entry)
                .containerBackground(for: .widget) {
                    // 显式 Rectangle + ignoresSafeArea：
                    // 1. Color 在 containerBackground 中会被 WidgetKit 当作独立层
                    //    渲染并自动套上 iOS 17+ 的「深度暗角」，widget 边缘出现渐变圈。
                    // 2. 用 Rectangle 显式铺满整个 widget 容器（包括圆角外），让 widget
                    //    内容自身负责完整覆盖；WidgetKit 圆角遮罩会自动裁剪，
                    //    抗锯齿像素全部落在同一种纯色上，从源头消除边缘渐变。
                    Rectangle()
                        .fill(PokerTemplate.widgetBackground)
                        .ignoresSafeArea(.all)
                }
        }
        .configurationDisplayName("WigPlay 互动棋盘")
        .description("在桌面运行小游戏：五子棋等")
        .supportedFamilies([.systemLarge, .systemMedium])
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
