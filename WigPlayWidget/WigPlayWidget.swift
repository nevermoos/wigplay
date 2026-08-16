import SwiftUI
import WidgetKit
import AppIntents

// MARK: - 唯一的小组件
/// 桌面只提供「大 / 中 / 小」三种尺寸的小组件。具体呈现哪种功能，
/// 由用户长按组件进入编辑、在「选择组件功能」中决定。
struct WigPlayWidget: Widget {
    let kind = WidgetConstants.widgetKind

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: ConfigureWidgetIntent.self,
            provider: WigPlayWidgetProvider()
        ) { entry in
            WigPlayWidgetEntryView(entry: entry)
                .widgetURL(URL(string: "wigplay://widget/\(entry.function.kind.isEmpty ? entry.function.rawValue : entry.function.kind)"))
        }
        .configurationDisplayName("WigPlay 组件")
        .description("编辑组件以选择想要呈现的功能：游戏、工具、信息、图表。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - Provider
struct WigPlayWidgetProvider: AppIntentTimelineProvider {
    typealias Intent = ConfigureWidgetIntent
    typealias Entry = WigPlayWidgetEntry

    func placeholder(in context: Context) -> WigPlayWidgetEntry {
        WigPlayWidgetEntry(date: Date(), function: .gomoku, family: context.family, stateData: Data())
    }

    func snapshot(for configuration: ConfigureWidgetIntent, in context: Context) async -> WigPlayWidgetEntry {
        makeEntry(configuration: configuration, family: context.family)
    }

    func timeline(for configuration: ConfigureWidgetIntent, in context: Context) async -> Timeline<WigPlayWidgetEntry> {
        let function = configuration.function
        let now = Date()

        // 逐帧动画：如果共享存储里还有未播完的动画帧（如德州扑克电脑玩家
        // 依次「思考 → 下注」的中间局面），按各自的日期逐个返回 entry，
        // WidgetKit 会在到达每个日期时切换渲染，配合 SwiftUI 过渡动画，
        // 让人类玩家看清每个电脑玩家是怎么一步步下注的。
        if !function.kind.isEmpty {
            let framesKey = WidgetConstants.framesKey(for: function.kind)
            if let frames = AppGroupStore.shared.load([WidgetFrameEntry].self, forKey: framesKey),
               let lastDate = frames.last?.date, lastDate > now {
                AppGroupStore.shared.activeTemplateKind = function.kind
                // 丢弃早已过期的帧，只保留尚未播放的（首帧日期钳制到当前时刻立即显示）。
                let pending = frames.filter { $0.date > now.addingTimeInterval(-0.05) }
                if !pending.isEmpty {
                    var entries = pending.map { frame in
                        WigPlayWidgetEntry(date: frame.date,
                                           function: function,
                                           family: context.family,
                                           stateData: frame.stateData)
                    }
                    if let firstDate = entries.first?.date, firstDate > now {
                        entries[0] = WigPlayWidgetEntry(date: now,
                                                        function: function,
                                                        family: context.family,
                                                        stateData: entries[0].stateData)
                    }
                    return Timeline(entries: entries, policy: .never)
                }
            }
        }

        let entry = makeEntry(configuration: configuration, family: context.family)
        return Timeline(entries: [entry], policy: .never)
    }

    private func makeEntry(configuration: ConfigureWidgetIntent, family: WidgetFamily) -> WigPlayWidgetEntry {
        let function = configuration.function
        var stateData = Data()
        if !function.kind.isEmpty, let template = TemplateRegistry.shared.template(for: function.kind) {
            stateData = template.loadState(AppGroupStore.shared)
            AppGroupStore.shared.activeTemplateKind = function.kind
        }
        return WigPlayWidgetEntry(date: Date(), function: function, family: family, stateData: stateData)
    }
}

struct WigPlayWidgetEntry: TimelineEntry {
    let date: Date
    let function: WidgetFunction
    let family: WidgetFamily
    let stateData: Data
}

// MARK: - 入口视图
struct WigPlayWidgetEntryView: View {
    var entry: WigPlayWidgetEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var content: some View {
        switch entry.function {
        // 游戏
        case .gomoku, .poker, .calculator:
            if let template = TemplateRegistry.shared.template(for: entry.function.kind) {
                template.boardView(stateData: entry.stateData)
            } else {
                // 兜底视图也必须采用 containerBackground，否则 iOS 17+ 渲染空白。
                TemplateUnavailableView()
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
        // 工具（可交互）
        case .toggle:
            InteractiveToggleWidget(
                title: "飞行模式",
                itemId: "wigplay_toggle",
                isOn: interactiveDefaults?.bool(forKey: "toggle_wigplay_toggle") ?? false
            )
        case .counter:
            InteractiveCounterWidget(
                title: "步数",
                counterId: "wigplay_counter",
                currentValue: interactiveDefaults?.integer(forKey: "counter_wigplay_counter") ?? 0
            )
        case .rating:
            InteractiveRatingWidget(
                ratingId: "wigplay_rating",
                currentRating: interactiveDefaults?.integer(forKey: "rating_wigplay_rating") ?? 4,
                maxRating: 5,
                title: "本次体验"
            )
        case .timer:
            InteractiveTimerWidget(
                timerId: "wigplay_timer",
                timeRemaining: interactiveDefaults?.double(forKey: "timer_wigplay_timer_remaining") ?? 300,
                isRunning: interactiveDefaults?.bool(forKey: "timer_wigplay_timer_running") ?? false,
                title: "计时器"
            )
        case .task:
            InteractiveTaskListWidget(tasks: Self.demoTasks, listTitle: "今日任务")
        case .habit:
            InteractiveHabitWidget(habits: Self.demoHabits, todayIndex: 6)
        case .water:
            InteractiveWaterWidget(
                trackerId: "wigplay_water",
                currentIntake: interactiveDefaults?.double(forKey: "water_wigplay_water") ?? 750,
                dailyGoal: 2000,
                glassSize: 250
            )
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

    // MARK: 交互组件状态
    private var interactiveDefaults: UserDefaults? {
        UserDefaults(suiteName: "group.com.lulujiang")
    }

    private static var demoTasks: [InteractiveTaskListWidget.Task] {
        let defaults = UserDefaults(suiteName: "group.com.lulujiang")
        let demos: [(id: String, title: String, priority: InteractiveTaskListWidget.Task.Priority)] = [
            ("task_1", "阅读 10 分钟", .low),
            ("task_2", "健身打卡", .medium),
            ("task_3", "回复邮件", .high),
            ("task_4", "喝水 8 杯", .low)
        ]
        return demos.map { item in
            InteractiveTaskListWidget.Task(
                id: item.id,
                title: item.title,
                isCompleted: defaults?.bool(forKey: "toggle_\(item.id)") ?? false,
                priority: item.priority
            )
        }
    }

    private static var demoHabits: [InteractiveHabitWidget.Habit] {
        let defaults = UserDefaults(suiteName: "group.com.lulujiang")
        let today = 6
        let demos: [(id: String, name: String, icon: String, color: Color)] = [
            ("habit_water", "喝水", "drop.fill", .cyan),
            ("habit_exercise", "运动", "figure.walk", .green),
            ("habit_read", "阅读", "book.fill", .orange)
        ]
        return demos.map { item in
            let done = defaults?.bool(forKey: "toggle_\(item.id)_\(today)") ?? false
            let week: [Bool] = [true, true, false, true, false, true, done]
            return InteractiveHabitWidget.Habit(id: item.id, name: item.name, icon: item.icon, color: item.color, weekProgress: week)
        }
    }

    private static var quickActions: [InteractiveQuickActionsWidget.QuickAction] {
        [
            .init(id: "action_scan", title: "扫码", icon: "qrcode.viewfinder", color: .blue, url: URL(string: "wigplay://quick/scan")),
            .init(id: "action_pay", title: "付款", icon: "creditcard.fill", color: .green, url: URL(string: "wigplay://quick/pay")),
            .init(id: "action_call", title: "通话", icon: "phone.fill", color: .orange, url: URL(string: "wigplay://quick/call")),
            .init(id: "action_msg", title: "消息", icon: "message.fill", color: .purple, url: URL(string: "wigplay://quick/msg"))
        ]
    }
}

// MARK: - 模板缺失时的兜底视图
/// 模板注册表查不到对应 kind 时显示，已采用 containerBackground，
/// 保证任何路径都不会再触发 "Please adopt containerBackground API"。
private struct TemplateUnavailableView: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "puzzlepiece.extension")
                .font(.title2)
                .foregroundColor(.secondary)
            Text("组件功能暂不可用")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(.fill.tertiary, for: .widget)
    }
}
