import AppIntents
import WidgetKit
import os

/// Module-level logger proving (via the device console) that a widget tap
/// actually reached the intent pipeline.
let tapLogger = Logger(subsystem: "com.wigplay.widget", category: "tap")

/// The single, reusable intent backing every tappable cell.
///
/// Because it carries the target `kind` plus the tapped `row`/`col`, one intent
/// type drives *all* templates. On invocation it resolves the active template
/// from the registry, mutates the shared game state, persists it, notifies the
/// other process, and asks WidgetKit to reload — closing the interaction loop.
/// What a `WidgetTapIntent` should do. `none` means "place a stone at row/col".
public enum WidgetAction: String, AppEnum {
    case none = "none"
    case undo = "undo"
    case reset = "reset"
    case fold = "fold"
    case check = "check"
    case call = "call"
    case raise = "raise"
    case allIn = "allIn"
    case raiseTo = "raiseTo"
    case deal = "deal"

    public static var typeDisplayRepresentation: TypeDisplayRepresentation { "动作" }

    public static var caseDisplayRepresentations: [WidgetAction: DisplayRepresentation] {
        [
            .none: DisplayRepresentation(title: "落子"),
            .undo: DisplayRepresentation(title: "悔棋", subtitle: "撤销上一步"),
            .reset: DisplayRepresentation(title: "重来", subtitle: "清空棋盘"),
            .fold: DisplayRepresentation(title: "弃牌", subtitle: "放弃本手"),
            .check: DisplayRepresentation(title: "过牌", subtitle: "不下注"),
            .call: DisplayRepresentation(title: "跟注", subtitle: "跟平当前注"),
            .raise: DisplayRepresentation(title: "加注", subtitle: "提高下注"),
            .allIn: DisplayRepresentation(title: "全押", subtitle: "押上全部筹码"),
            .raiseTo: DisplayRepresentation(title: "设定加注额", subtitle: "滑杆选额"),
            .deal: DisplayRepresentation(title: "发牌", subtitle: "开始下一手"),
        ]
    }
}

public struct WidgetTapIntent: AppIntent {

    public static var title: LocalizedStringResource = "在棋盘点按"
    public static var description = IntentDescription("对当前桌面小组件模板的指定格子落子/触发。")

    @Parameter(title: "模板 kind")
    public var kind: String?

    @Parameter(title: "行")
    public var row: Int?

    @Parameter(title: "列")
    public var col: Int?

    @Parameter(title: "动作", default: WidgetAction.none)
    public var action: WidgetAction

    /// 加注滑杆选中的数额（配合 `.raiseTo` 动作使用）。
    @Parameter(title: "加注数额")
    public var raiseValue: Int?

    /// Optional raw key for calculator-style templates (e.g. "7", "+", "=").
    /// When present, `perform()` routes to `applyCalculatorKey` instead of the
    /// grid/action switch — so a calculator needs no extra `WidgetAction` cases.
    @Parameter(title: "按键")
    public var key: String?

    public init() {}

    public init(kind: String, row: Int, col: Int, action: WidgetAction = WidgetAction.none) {
        self.kind = kind
        self.row = row
        self.col = col
        self.action = action
        self.raiseValue = nil
    }

    public init(kind: String, action: WidgetAction) {
        self.kind = kind
        self.action = action
        self.raiseValue = nil
    }

    public init(kind: String, key: String) {
        self.kind = kind
        self.key = key
        self.raiseValue = nil
    }

    public init(kind: String, action: WidgetAction, raiseValue: Int) {
        self.kind = kind
        self.action = action
        self.raiseValue = raiseValue
    }

    public func perform() async throws -> some IntentResult {
        guard let kind,
              let template = TemplateRegistry.shared.template(for: kind) else {
            return .result()
        }

        tapLogger.info("WidgetTapIntent fire kind=\(kind ?? "?") key=\(key ?? "-") row=\(row?.description ?? "-") col=\(col?.description ?? "-") action=\(action.rawValue)")

        let store = AppGroupStore.shared
        var data = template.loadState(store)

        if let key {
            _ = template.applyCalculatorKey(&data, key: key)
            if let st = try? JSONDecoder().decode(CalcState.self, from: data) {
                tapLogger.info("calc-applied key=\(key) top='\(st.displayTop)' bottom='\(st.displayBottom)'")
            }
            template.saveState(data, store)
            StateSync.postStateChanged()
            WidgetCenter.shared.reloadTimelines(ofKind: WidgetConstants.widgetKind)
            return .result()
        }

        // Calculator taps are routed through the reliable `row`/`col` intent
        // parameters (the same mechanism Gomoku uses). This avoids relying on a
        // `String?` `key` parameter, which WidgetKit's `Button(intent:)` does
        // not reliably round-trip — causing every calculator key to appear
        // unresponsive.
        if kind == "calculator", let row, let col {
            _ = template.applyCalculatorCell(&data, row: row, col: col)
            if let st = try? JSONDecoder().decode(CalcState.self, from: data) {
                tapLogger.info("calc-cell row=\(row) col=\(col) top='\(st.displayTop)' bottom='\(st.displayBottom)'")
            }
            template.saveState(data, store)
            StateSync.postStateChanged()
            WidgetCenter.shared.reloadTimelines(ofKind: WidgetConstants.widgetKind)
            return .result()
        }

        switch action {
        case .undo:
            _ = template.undo(&data)
        case .reset:
            data = template.initialStateData()
        case .none:
            guard let row, let col else { return .result() }
            let result = template.applyTap(&data, at: GridPosition(row, col))
            // Human moved first; if the game continues, let the phone reply.
            if template.supportsAI, result == .accepted {
                _ = template.aiRespond(&data)
            }
        default:
            // fold/check/call/raise/deal/raiseTo — template-specific intent actions
            // (e.g. a poker table). Board games like Gomoku never hit this.
            _ = template.applyIntentAction(&data, action: action, value: raiseValue)
        }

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
    case poker = "poker"
    case calculator = "calculator"

    public static var typeDisplayRepresentation: TypeDisplayRepresentation {
        "小游戏"
    }

    public static var caseDisplayRepresentations: [WidgetGameOption: DisplayRepresentation] {
        [
            .gomoku: DisplayRepresentation(title: "五子棋", subtitle: "15×15 落子对弈"),
            .poker: DisplayRepresentation(title: "德州扑克", subtitle: "1 人 vs 5 AI 人机对战"),
            .calculator: DisplayRepresentation(title: "计算器", subtitle: "完整记录加减乘除输入"),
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
