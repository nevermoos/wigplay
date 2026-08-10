import AppIntents
import WidgetKit

/// The single, reusable intent backing every tappable cell.
///
/// Because it carries the target `kind` plus the tapped `row`/`col`, one intent
/// type drives *all* templates. On invocation it resolves the active template
/// from the registry, mutates the shared game state, persists it, notifies the
/// other process, and asks WidgetKit to reload — closing the interaction loop.
public struct WidgetTapIntent: AppIntent {

    public static var title: LocalizedStringResource = "在棋盘点按"
    public static var description = IntentDescription("对当前桌面小组件模板的指定格子落子/触发。")

    @Parameter(title: "模板 kind")
    public var kind: String?

    @Parameter(title: "行")
    public var row: Int?

    @Parameter(title: "列")
    public var col: Int?

    public init() {}

    public init(kind: String, row: Int, col: Int) {
        self.kind = kind
        self.row = row
        self.col = col
    }

    public func perform() async throws -> some IntentResult {
        guard let kind, let row, let col,
              let template = TemplateRegistry.shared.template(for: kind) else {
            return .result()
        }

        let store = AppGroupStore.shared
        var data = template.loadState(store)
        _ = template.applyTap(&data, at: GridPosition(row, col))
        template.saveState(data, store)

        StateSync.postStateChanged()
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetConstants.widgetKind)
        return .result()
    }
}
