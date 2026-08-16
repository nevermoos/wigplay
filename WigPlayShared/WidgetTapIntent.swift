import AppIntents
import WidgetKit

/// 棋盘 / 面板点击意图：把用户对组件的点击映射到具体模板的执行逻辑。
public struct WidgetTapIntent: AppIntent {
    public static var title: LocalizedStringResource = "组件点击"
    public static var description = IntentDescription("处理 WigPlay 组件内的点击。")

    @Parameter(title: "模板类型") public var kind: String
    @Parameter(title: "行") public var row: Int
    @Parameter(title: "列") public var col: Int
    @Parameter(title: "动作") public var action: WidgetAction
    @Parameter(title: "键") public var key: String
    @Parameter(title: "提升值") public var raiseValue: Double

    public init() {}

    public init(kind: String, row: Int = -1, col: Int = -1, action: WidgetAction = .tap, key: String = "", raiseValue: Double = 0) {
        self.kind = kind
        self.row = row
        self.col = col
        self.action = action
        self.key = key
        self.raiseValue = raiseValue
    }

    public func perform() async throws -> some IntentResult {
        guard let template = TemplateRegistry.shared.template(for: kind) else {
            return .result()
        }
        var state = template.loadState(AppGroupStore.shared)
        _ = template.applyIntentAction(&state, action: action, value: Int(raiseValue))
        template.saveState(state, AppGroupStore.shared)
        AppGroupStore.shared.activeTemplateKind = kind
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetConstants.widgetKind)
        return .result()
    }
}

/// 桌面只提供一种小组件（大 / 中 / 小）。用户长按组件进入编辑，
/// 在「选择组件功能」中挑选具体要呈现的功能。
@available(iOS 17.0, *)
public struct ConfigureWidgetIntent: WidgetConfigurationIntent {
    @Parameter(title: "选择组件功能")
    public var function: WidgetFunction

    public static var title: LocalizedStringResource = "组件设置"

    public init() {}

    public init(function: WidgetFunction) {
        self.function = function
    }

    public func perform() async throws -> some IntentResult {
        AppGroupStore.shared.activeTemplateKind = function.kind
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetConstants.widgetKind)
        return .result()
    }
}

/// 点击动作类型。
public enum WidgetAction: String, AppEnum {
    case tap
    case raise
    case activate
    case none
    // 德州扑克动作
    case fold
    case check
    case call
    case allIn
    case raiseTo
    case deal
    case reset

    public static var typeDisplayRepresentation: TypeDisplayRepresentation = "点击动作"

    public static var caseDisplayRepresentations: [WidgetAction: DisplayRepresentation] {
        [
            .tap: DisplayRepresentation(title: "点击"),
            .raise: DisplayRepresentation(title: "提升"),
            .activate: DisplayRepresentation(title: "激活"),
            .none: DisplayRepresentation(title: "无"),
            .fold: DisplayRepresentation(title: "弃牌"),
            .check: DisplayRepresentation(title: "过牌"),
            .call: DisplayRepresentation(title: "跟注"),
            .allIn: DisplayRepresentation(title: "全下"),
            .raiseTo: DisplayRepresentation(title: "加注到"),
            .deal: DisplayRepresentation(title: "发牌"),
            .reset: DisplayRepresentation(title: "重置")
        ]
    }
}
