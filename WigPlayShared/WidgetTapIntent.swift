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

// MARK: - Widget configuration (edit-mode game picker)

/// Games selectable in the widget's edit-mode configuration sheet.
///
/// Mirrors `TemplateRegistry`'s built-in kinds. Add a case here whenever a new
/// template is registered so it appears in the picker.
public enum WidgetGameOption: String, AppEnum {
    case gomoku = "gomoku"
    case lightboard = "lightboard"

    public static var typeDisplayRepresentation: TypeDisplayRepresentation {
        "小游戏"
    }

    public static var caseDisplayRepresentations: [WidgetGameOption: DisplayRepresentation] {
        [
            .gomoku: DisplayRepresentation(title: "五子棋", subtitle: "15×15 落子对弈"),
            .lightboard: DisplayRepresentation(title: "灯光板", subtitle: "点亮格子的小玩具"),
        ]
    }
}

/// Configuration intent backing the editable widget.
///
/// When the home screen is in edit mode and the user taps the widget, iOS
/// presents a system sheet (the "floating window") listing the `game` options.
/// Confirming a choice writes the selection to the shared store — so the main
/// app stays in sync — and reloads the widget.
public struct ConfigureWidgetIntent: AppIntent, WidgetConfigurationIntent {
    public static var title: LocalizedStringResource = "选择小游戏"
    public static var description = IntentDescription("为桌面小组件选择要运行的小游戏。")

    @Parameter(title: "小游戏", default: .gomoku)
    public var game: WidgetGameOption

    public init() {}

    public init(game: WidgetGameOption) {
        self.game = game
    }

    public func perform() async throws -> some IntentResult {
        AppGroupStore.shared.activeTemplateKind = game.rawValue
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetConstants.widgetKind)
        return .result()
    }
}
