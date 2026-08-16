import Foundation
import SwiftUI
import AppIntents

// MARK: - 组件分类
/// 用于 App 内浏览与桌面组件功能归类。
public enum WidgetCategory: String, CaseIterable, Identifiable, Hashable {
    case game = "game"      // 游戏
    case tool = "tool"      // 工具（可交互）
    case info = "info"      // 信息
    case chart = "chart"    // 图表

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .game: return "游戏"
        case .tool: return "工具"
        case .info: return "信息"
        case .chart: return "图表"
        }
    }

    public var systemImage: String {
        switch self {
        case .game: return "gamecontroller.fill"
        case .tool: return "hand.tap.fill"
        case .info: return "newspaper.fill"
        case .chart: return "chart.bar.fill"
        }
    }

    public var accent: Color {
        switch self {
        case .game: return .mint
        case .tool: return .blue
        case .info: return .orange
        case .chart: return .purple
        }
    }
}

// MARK: - 组件功能
/// 桌面只提供一种小组件（大 / 中 / 小三种尺寸）。用户长按组件进入编辑，
/// 在「选择组件功能」中挑选具体呈现哪种功能（五子棋、德州扑克、计算器、评分……）。
@available(iOS 17.0, *)
public enum WidgetFunction: String, CaseIterable, AppEnum, Identifiable {
    // 游戏
    case gomoku, poker, calculator
    // 信息
    case weather, calendar, fitness, news, social, productivity, entertainment, finance, health, travel
    case galleryPoster, galleryCollage
    // 工具（可交互）
    case toggle, counter, rating, timer, task, habit, water, quick
    // 图表
    case chartBar, chartLine, chartSparkline, chartPie, chartProgress, chartMultiLine, chartStats, chartHBar, chartActivity

    public var id: String { rawValue }

    public static var typeDisplayRepresentation: TypeDisplayRepresentation {
        "组件功能"
    }

    public static var caseDisplayRepresentations: [WidgetFunction: DisplayRepresentation] {
        [
            .gomoku: DisplayRepresentation(title: "五子棋"),
            .poker: DisplayRepresentation(title: "德州扑克"),
            .calculator: DisplayRepresentation(title: "计算器"),
            .weather: DisplayRepresentation(title: "天气"),
            .calendar: DisplayRepresentation(title: "日历"),
            .fitness: DisplayRepresentation(title: "健身"),
            .news: DisplayRepresentation(title: "新闻"),
            .social: DisplayRepresentation(title: "社交"),
            .productivity: DisplayRepresentation(title: "效率"),
            .entertainment: DisplayRepresentation(title: "娱乐"),
            .finance: DisplayRepresentation(title: "财经"),
            .health: DisplayRepresentation(title: "健康"),
            .travel: DisplayRepresentation(title: "旅行"),
            .galleryPoster: DisplayRepresentation(title: "海报"),
            .galleryCollage: DisplayRepresentation(title: "拼图"),
            .toggle: DisplayRepresentation(title: "开关"),
            .counter: DisplayRepresentation(title: "计数器"),
            .rating: DisplayRepresentation(title: "评分"),
            .timer: DisplayRepresentation(title: "计时器"),
            .task: DisplayRepresentation(title: "任务清单"),
            .habit: DisplayRepresentation(title: "习惯打卡"),
            .water: DisplayRepresentation(title: "喝水提醒"),
            .quick: DisplayRepresentation(title: "快捷操作"),
            .chartBar: DisplayRepresentation(title: "柱状图"),
            .chartLine: DisplayRepresentation(title: "折线图"),
            .chartSparkline: DisplayRepresentation(title: "迷你走势"),
            .chartPie: DisplayRepresentation(title: "占比饼图"),
            .chartProgress: DisplayRepresentation(title: "进度条"),
            .chartMultiLine: DisplayRepresentation(title: "多线对比"),
            .chartStats: DisplayRepresentation(title: "指标卡"),
            .chartHBar: DisplayRepresentation(title: "横向条形"),
            .chartActivity: DisplayRepresentation(title: "活跃日历")
        ]
    }

    public var displayName: String {
        switch self {
        case .gomoku: return "五子棋"
        case .poker: return "德州扑克"
        case .calculator: return "计算器"
        case .weather: return "天气"
        case .calendar: return "日历"
        case .fitness: return "健身"
        case .news: return "新闻"
        case .social: return "社交"
        case .productivity: return "效率"
        case .entertainment: return "娱乐"
        case .finance: return "财经"
        case .health: return "健康"
        case .travel: return "旅行"
        case .galleryPoster: return "海报"
        case .galleryCollage: return "拼图"
        case .toggle: return "开关"
        case .counter: return "计数器"
        case .rating: return "评分"
        case .timer: return "计时器"
        case .task: return "任务清单"
        case .habit: return "习惯打卡"
        case .water: return "喝水提醒"
        case .quick: return "快捷操作"
        case .chartBar: return "柱状图"
        case .chartLine: return "折线图"
        case .chartSparkline: return "迷你走势"
        case .chartPie: return "占比饼图"
        case .chartProgress: return "进度条"
        case .chartMultiLine: return "多线对比"
        case .chartStats: return "指标卡"
        case .chartHBar: return "横向条形"
        case .chartActivity: return "活跃日历"
        }
    }

    public var description: String {
        switch self {
        case .gomoku: return "经典双人对弈，桌面即可落子。"
        case .poker: return "与电脑对战，体验德州扑克。"
        case .calculator: return "简易计算器，支持基本运算。"
        case .weather: return "查看当前天气与温度。"
        case .calendar: return "当日日程与日期概览。"
        case .fitness: return "运动圆环与今日活动量。"
        case .news: return "聚合头条新闻摘要。"
        case .social: return "社交动态与消息提醒。"
        case .productivity: return "待办与效率工具概览。"
        case .entertainment: return "影视与娱乐内容推荐。"
        case .finance: return "行情与财经数据速览。"
        case .health: return "健康指标与建议。"
        case .travel: return "出行与行程信息。"
        case .galleryPoster: return "展示一张精美海报。"
        case .galleryCollage: return "多张图片拼接展示。"
        case .toggle: return "轻点即可切换开关状态。"
        case .counter: return "点击加 / 减进行计数。"
        case .rating: return "点击星星完成评价。"
        case .timer: return "开始 / 暂停 / 重置计时。"
        case .task: return "勾选完成任务，状态自动保存。"
        case .habit: return "点亮每日习惯，养成打卡。"
        case .water: return "记录每日饮水量。"
        case .quick: return "一键触发常用操作。"
        case .chartBar: return "展示分类数据的柱状对比。"
        case .chartLine: return "展示数据随时间变化趋势。"
        case .chartSparkline: return "紧凑的迷你走势曲线。"
        case .chartPie: return "直观展示各部分占比。"
        case .chartProgress: return "多任务进度一目了然。"
        case .chartMultiLine: return "多组数据对比曲线。"
        case .chartStats: return "关键指标汇总卡片。"
        case .chartHBar: return "横向条形评分对比。"
        case .chartActivity: return "一周活跃度热力图。"
        }
    }

    public var category: WidgetCategory {
        switch self {
        case .gomoku, .poker, .calculator:
            return .game
        case .weather, .calendar, .fitness, .news, .social, .productivity, .entertainment, .finance, .health, .travel, .galleryPoster, .galleryCollage:
            return .info
        case .toggle, .counter, .rating, .timer, .task, .habit, .water, .quick:
            return .tool
        case .chartBar, .chartLine, .chartSparkline, .chartPie, .chartProgress, .chartMultiLine, .chartStats, .chartHBar, .chartActivity:
            return .chart
        }
    }

    /// 仅游戏类组件对应 TemplateRegistry 模板 kind；其余功能为空。
    public var kind: String {
        switch self {
        case .gomoku: return "gomoku"
        case .poker: return "poker"
        case .calculator: return "calculator"
        default: return ""
        }
    }
}

/// 逐帧动画的时间线帧：某个中间状态快照 + 它应当被渲染的日期。
/// 由 intent 在处理人类操作时生成并持久化，供 timeline provider
/// 按日期逐个返回 entry，从而让电脑玩家的行动「一步步」呈现。
public struct WidgetFrameEntry: Codable, Equatable {
    public let date: Date
    public let stateData: Data

    public init(date: Date, stateData: Data) {
        self.date = date
        self.stateData = stateData
    }
}

/// Shared constants used by both the main app and the widget extension.
public enum WidgetConstants {

    /// App Group suite name. Both targets must enable this App Group in their
    /// entitlements so they can read/write the same `UserDefaults` container.
    public static let appGroupID = "group.com.lulujiang"

    /// The single WidgetKit kind exposed by the framework. Which *template*
    /// is currently shown is selected at runtime via the shared store, so the
    /// framework can host many templates behind one widget kind.
    public static let widgetKind = "com.wigplay.widget.board"

    /// Darwin notification name posted whenever shared game state changes,
    /// allowing the main app to refresh its mirrored board live.
    public static let stateChangedNotification = "com.wigplay.stateChanged"

    /// Key under which the active template kind is persisted.
    public static let activeTemplateKey = "wigplay.activeTemplateKind"

    /// 相邻两帧之间的间隔（秒）：每个电脑玩家的「思考 → 行动」节奏。
    public static let frameStepDelay: TimeInterval = 1.2

    /// Builds the per-template state storage key.
    public static func stateKey(for kind: String) -> String {
        "wigplay.state.\(kind)"
    }

    /// Builds the per-template pending animation frames storage key.
    public static func framesKey(for kind: String) -> String {
        "wigplay.frames.\(kind)"
    }
}
