import SwiftUI
import WidgetKit

/// 单个组件在 App「组件库」中的展示模型。
struct CatalogWidget: Identifiable, Hashable {
    let id: String
    let name: String
    let description: String
    let category: WidgetCategory
    let accent: Color
    let supportedFamilies: [WidgetFamily]
    let preview: () -> AnyView
    var playKind: String? = nil

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: CatalogWidget, rhs: CatalogWidget) -> Bool {
        lhs.id == rhs.id
    }
}

/// 组件目录：由 WidgetFunction 统一驱动。
/// 桌面只存在一种小组件（大 / 中 / 小），这里展示该组件可切换的所有功能，
/// 并按「游戏 / 工具 / 信息 / 图表」分类。
struct WidgetCatalog {
    static var all: [CatalogWidget] {
        WidgetFunction.allCases.map { function in
            CatalogWidget(
                id: function.rawValue,
                name: function.displayName,
                description: function.description,
                category: function.category,
                accent: function.category.accent,
                supportedFamilies: [.systemSmall, .systemMedium, .systemLarge],
                preview: { AnyView(function.previewContent) },
                playKind: function.kind.isEmpty ? nil : function.kind
            )
        }
    }
}

// MARK: - 组件预览
extension WidgetFunction {
    @ViewBuilder
    var previewContent: some View {
        switch self {
        // 游戏
        case .gomoku, .poker, .calculator:
            if let template = TemplateRegistry.shared.template(for: kind) {
                template.boardView(stateData: Data())
            } else {
                Color.clear
            }
        // 信息
        case .weather: WeatherContentView(weatherData: WeatherData.sample, customization: .weather)
        case .calendar: CalendarContentView(events: CalendarEvent.sample, customization: .calendar)
        case .fitness: FitnessContentView(fitnessData: FitnessData.sample, customization: .fitness)
        case .news: NewsContentView(newsItems: NewsItem.sample, customization: .news)
        case .social: SocialContentView(socialUpdates: SocialUpdate.sample, customization: .social)
        case .productivity: ProductivityContentView(productivityData: ProductivityData.sample, customization: .productivity)
        case .entertainment: EntertainmentContentView(entertainmentItems: EntertainmentItem.sample, customization: .entertainment)
        case .finance: FinanceContentView(financeData: FinanceData.sample, customization: .finance)
        case .health: HealthContentView(healthData: HealthData.sample, customization: .health)
        case .travel: TravelContentView(travelData: TravelData.sample, customization: .travel)
        case .galleryPoster: CryptoWidgetView()
        case .galleryCollage: FitnessWidgetView()
        // 工具（可交互，预览使用样例状态）
        case .toggle:
            InteractiveToggleWidget(title: "飞行模式", itemId: "preview_toggle", isOn: false)
        case .counter:
            InteractiveCounterWidget(title: "步数", counterId: "preview_counter", currentValue: 128)
        case .rating:
            InteractiveRatingWidget(ratingId: "preview_rating", currentRating: 4, maxRating: 5, title: "本次体验")
        case .timer:
            InteractiveTimerWidget(timerId: "preview_timer", timeRemaining: 300, isRunning: false, title: "计时器")
        case .task:
            InteractiveTaskListWidget(tasks: Self.sampleTasks, listTitle: "今日任务")
        case .habit:
            InteractiveHabitWidget(habits: Self.sampleHabits, todayIndex: 6)
        case .water:
            InteractiveWaterWidget(trackerId: "preview_water", currentIntake: 750, dailyGoal: 2000, glassSize: 250)
        case .quick:
            InteractiveQuickActionsWidget(actions: Self.quickActions, columns: 2)
        // 图表
        case .chartBar:
            WidgetBarChart(data: [ChartDataPoint(label: "一", value: 4), ChartDataPoint(label: "二", value: 7), ChartDataPoint(label: "三", value: 5), ChartDataPoint(label: "四", value: 9), ChartDataPoint(label: "五", value: 6)], title: "周访问量", color: .blue)
        case .chartLine:
            WidgetLineChart(data: [TimeSeriesDataPoint(timestamp: Date(), value: 0.2), TimeSeriesDataPoint(timestamp: Date().addingTimeInterval(3600), value: 0.4), TimeSeriesDataPoint(timestamp: Date().addingTimeInterval(7200), value: 0.35), TimeSeriesDataPoint(timestamp: Date().addingTimeInterval(10800), value: 0.6)], title: "趋势", color: .green)
        case .chartSparkline:
            WidgetSparkline(data: [0.3, 0.5, 0.4, 0.7, 0.6, 0.8, 0.7], color: .red)
        case .chartPie:
            WidgetPieChart(data: [ChartDataPoint(label: "iOS", value: 0.6), ChartDataPoint(label: "安卓", value: 0.3), ChartDataPoint(label: "其他", value: 0.1)], title: "占比")
        case .chartProgress:
            WidgetProgressRing(progress: 0.7, title: "任务进度", color: .blue)
        case .chartMultiLine:
            WidgetMultiLineChart(series: [("A", [TimeSeriesDataPoint(timestamp: Date(), value: 0.2), TimeSeriesDataPoint(timestamp: Date().addingTimeInterval(3600), value: 0.5), TimeSeriesDataPoint(timestamp: Date().addingTimeInterval(7200), value: 0.4)], .blue), ("B", [TimeSeriesDataPoint(timestamp: Date(), value: 0.4), TimeSeriesDataPoint(timestamp: Date().addingTimeInterval(3600), value: 0.3), TimeSeriesDataPoint(timestamp: Date().addingTimeInterval(7200), value: 0.6)], .orange)], title: "对比")
        case .chartStats:
            WidgetStatsChart(stats: [("UV", "1200", 0.2), ("PV", "3400", 0.5), ("转化", "8.2%", 0.8)], title: "指标")
        case .chartHBar:
            WidgetHorizontalBarChart(data: [ChartDataPoint(label: "产品", value: 0.8), ChartDataPoint(label: "运营", value: 0.6), ChartDataPoint(label: "研发", value: 0.9)], title: "评分")
        case .chartActivity:
            WidgetActivityChart(weeklyData: [0.3, 0.6, 0.4, 0.9, 0.7, 0.8, 0.5], title: "活跃")
        }
    }

    private static var sampleTasks: [InteractiveTaskListWidget.Task] {
        [
            .init(id: "task_1", title: "阅读 10 分钟", isCompleted: false, priority: .low),
            .init(id: "task_2", title: "健身打卡", isCompleted: true, priority: .medium),
            .init(id: "task_3", title: "回复邮件", isCompleted: false, priority: .high),
            .init(id: "task_4", title: "喝水 8 杯", isCompleted: true, priority: .low)
        ]
    }

    private static var sampleHabits: [InteractiveHabitWidget.Habit] {
        [
            .init(id: "habit_water", name: "喝水", icon: "drop.fill", color: .cyan, weekProgress: [true, true, false, true, false, true, true]),
            .init(id: "habit_exercise", name: "运动", icon: "figure.walk", color: .green, weekProgress: [true, false, true, true, false, true, false]),
            .init(id: "habit_read", name: "阅读", icon: "book.fill", color: .orange, weekProgress: [true, true, true, false, true, true, true])
        ]
    }

    private static var quickActions: [InteractiveQuickActionsWidget.QuickAction] {
        [
            .init(id: "action_scan", title: "扫码", icon: "qrcode.viewfinder", color: .blue),
            .init(id: "action_pay", title: "付款", icon: "creditcard.fill", color: .green),
            .init(id: "action_call", title: "通话", icon: "phone.fill", color: .orange),
            .init(id: "action_msg", title: "消息", icon: "message.fill", color: .purple)
        ]
    }
}
