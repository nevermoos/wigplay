import SwiftUI
import WidgetKit
import ActivityKit

// MARK: - 组件分类
enum WidgetCategory: String, CaseIterable, Identifiable, Hashable {
    case poker = "poker"
    case interactive = "interactive"
    case template = "template"
    case chart = "chart"
    case lockscreen = "lockscreen"
    case standby = "standby"
    case gallery = "gallery"
    case liveActivity = "liveActivity"
    case game = "game"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .poker: return "扑克"
        case .interactive: return "交互"
        case .template: return "模板"
        case .chart: return "图表"
        case .lockscreen: return "锁屏"
        case .standby: return "待机"
        case .gallery: return "示例"
        case .liveActivity: return "实时活动"
        case .game: return "游戏"
        }
    }

    var systemImage: String {
        switch self {
        case .poker: return "suit.spade.fill"
        case .interactive: return "hand.tap.fill"
        case .template: return "square.grid.2x2.fill"
        case .chart: return "chart.bar.fill"
        case .lockscreen: return "lock.fill"
        case .standby: return "clock.fill"
        case .gallery: return "photo.stack.fill"
        case .liveActivity: return "bolt.fill"
        case .game: return "gamecontroller.fill"
        }
    }

    var accent: Color {
        switch self {
        case .poker: return .purple
        case .interactive: return .blue
        case .template: return .teal
        case .chart: return .orange
        case .lockscreen: return .indigo
        case .standby: return .pink
        case .gallery: return .green
        case .liveActivity: return .red
        case .game: return .mint
        }
    }
}

// MARK: - 目录项
struct CatalogWidget: Identifiable, Hashable {
    let id: String
    let name: String
    let description: String
    let category: WidgetCategory
    let accent: Color
    let supportedFamilies: [WidgetFamily]
    /// 在 App 内渲染的预览（使用真实内容视图 + 示例数据）。
    let preview: () -> AnyView
    /// 仅实时活动使用：在系统中启动该实时活动，便于在灵动岛/锁屏体验。
    var startActivity: (() -> Void)?
    /// 仅小游戏使用：点击后进入 App 内对弈页（GameHostView），而非桌面组件详情页。
    var playKind: String? = nil

    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    static func == (lhs: CatalogWidget, rhs: CatalogWidget) -> Bool { lhs.id == rhs.id }
}

// MARK: - 组件库
/// 汇总已迁移的全部 62 个小组件，供首页组件库浏览与预览。
struct WidgetCatalog {
    static let all: [CatalogWidget] = build()

    private static func build() -> [CatalogWidget] {
        var items: [CatalogWidget] = []

        // MARK: 扑克（1）
        items.append(CatalogWidget(
            id: "poker",
            name: "扑克",
            description: "经典扑克对局组件，支持在桌面与对弈页中直接进行扑克游戏。",
            category: .poker,
            accent: .purple,
            supportedFamilies: [.systemSmall, .systemMedium, .systemLarge],
            preview: {
                AnyView(PokerPreviewCard())
            }
        ))

        // MARK: 小游戏（合并自对弈页，可在 App 内直接对弈）
        let gameFamilies: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge]
        for template in TemplateRegistry.shared.allTemplates {
            items.append(CatalogWidget(
                id: "game_\(template.kind)",
                name: template.displayName,
                description: template.description,
                category: .game,
                accent: .mint,
                supportedFamilies: gameFamilies,
                preview: { AnyView(template.boardView(stateData: Data())) },
                playKind: template.kind
            ))
        }

        // MARK: 交互（8）
        let interactiveFamilies: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge]
        items.append(contentsOf: [
            CatalogWidget(id: "interactive_toggle", name: "智能开关", description: "可点击切换开关状态的智能设备控制组件。",
                           category: .interactive, accent: .blue, supportedFamilies: interactiveFamilies,
                           preview: { AnyView(InteractiveToggleWidget(title: "智能家居", itemId: "light", isOn: true, onIcon: "lightbulb", onColor: .blue)) }),
            CatalogWidget(id: "interactive_counter", name: "计数器", description: "点击增减计数的交互组件。",
                           category: .interactive, accent: .blue, supportedFamilies: interactiveFamilies,
                           preview: { AnyView(InteractiveCounterWidget(title: "计数器", counterId: "counter", currentValue: 7, accentColor: .blue)) }),
            CatalogWidget(id: "interactive_task", name: "任务清单", description: "可在组件内勾选完成任务的清单。",
                           category: .interactive, accent: .blue, supportedFamilies: interactiveFamilies,
                           preview: { AnyView(InteractiveTaskListWidget(tasks: [
                               InteractiveTaskListWidget.Task(id: "1", title: "写周报", isCompleted: true, priority: .medium),
                               InteractiveTaskListWidget.Task(id: "2", title: "健身", isCompleted: false, priority: .low),
                               InteractiveTaskListWidget.Task(id: "3", title: "读书", isCompleted: false, priority: .high),
                           ], listTitle: "今日任务")) }),
            CatalogWidget(id: "interactive_quick", name: "快捷操作", description: "一排常用快捷操作按钮。",
                           category: .interactive, accent: .blue, supportedFamilies: interactiveFamilies,
                           preview: { AnyView(InteractiveQuickActionsWidget(actions: [
                               InteractiveQuickActionsWidget.QuickAction(id: "1", title: "扫一扫", icon: "qrcode", color: .blue),
                               InteractiveQuickActionsWidget.QuickAction(id: "2", title: "付款", icon: "creditcard", color: .blue),
                               InteractiveQuickActionsWidget.QuickAction(id: "3", title: "乘车", icon: "bus", color: .blue),
                           ])) }),
            CatalogWidget(id: "interactive_timer", name: "计时器", description: "可启动/暂停/重置的计时器组件。",
                           category: .interactive, accent: .blue, supportedFamilies: interactiveFamilies,
                           preview: { AnyView(InteractiveTimerWidget(timerId: "timer", timeRemaining: 180, isRunning: true, title: "计时器")) }),
            CatalogWidget(id: "interactive_habit", name: "习惯打卡", description: "每日习惯打卡与连续天数统计。",
                           category: .interactive, accent: .blue, supportedFamilies: interactiveFamilies,
                           preview: { AnyView(InteractiveHabitWidget(habits: [
                               InteractiveHabitWidget.Habit(id: "1", name: "喝水", icon: "drop.fill", color: .blue, weekProgress: [true, true, false, true, false, true, false]),
                           ], todayIndex: 0)) }),
            CatalogWidget(id: "interactive_rating", name: "评分", description: "星级评分交互组件。",
                           category: .interactive, accent: .blue, supportedFamilies: interactiveFamilies,
                           preview: { AnyView(InteractiveRatingWidget(ratingId: "rating", currentRating: 4, maxRating: 5, title: "本次体验")) }),
            CatalogWidget(id: "interactive_water", name: "饮水记录", description: "点击记录每次饮水量。",
                           category: .interactive, accent: .blue, supportedFamilies: interactiveFamilies,
                           preview: { AnyView(InteractiveWaterWidget(trackerId: "water", currentIntake: 1200, dailyGoal: 2000)) }),
        ])

        // MARK: 模板（10）
        let templateFamilies: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge]
        items.append(contentsOf: [
            CatalogWidget(id: "template_weather", name: "天气", description: "展示当前天气、温度与未来趋势。",
                           category: .template, accent: .teal, supportedFamilies: templateFamilies,
                           preview: { AnyView(WeatherContentView(weatherData: WeatherData.sample, customization: .weather)) }),
            CatalogWidget(id: "template_calendar", name: "日历", description: "展示当日与接下来的日程安排。",
                           category: .template, accent: .teal, supportedFamilies: templateFamilies,
                           preview: { AnyView(CalendarContentView(events: CalendarEvent.sample, customization: .calendar)) }),
            CatalogWidget(id: "template_fitness", name: "健身", description: "展示步数、卡路里与运动目标进度。",
                           category: .template, accent: .teal, supportedFamilies: templateFamilies,
                           preview: { AnyView(FitnessContentView(fitnessData: FitnessData.sample, customization: .fitness)) }),
            CatalogWidget(id: "template_news", name: "新闻", description: "聚合展示最新头条资讯。",
                           category: .template, accent: .teal, supportedFamilies: templateFamilies,
                           preview: { AnyView(NewsContentView(newsItems: NewsItem.sample, customization: .news)) }),
            CatalogWidget(id: "template_social", name: "社交", description: "展示社交动态与互动消息。",
                           category: .template, accent: .teal, supportedFamilies: templateFamilies,
                           preview: { AnyView(SocialContentView(socialUpdates: SocialUpdate.sample, customization: .social)) }),
            CatalogWidget(id: "template_productivity", name: "效率", description: "展示待办与专注计时。",
                           category: .template, accent: .teal, supportedFamilies: templateFamilies,
                           preview: { AnyView(ProductivityContentView(productivityData: ProductivityData.sample, customization: .productivity)) }),
            CatalogWidget(id: "template_entertainment", name: "娱乐", description: "展示影视与音乐推荐。",
                           category: .template, accent: .teal, supportedFamilies: templateFamilies,
                           preview: { AnyView(EntertainmentContentView(entertainmentItems: EntertainmentItem.sample, customization: .entertainment)) }),
            CatalogWidget(id: "template_finance", name: "财务", description: "展示收支与资产概览。",
                           category: .template, accent: .teal, supportedFamilies: templateFamilies,
                           preview: { AnyView(FinanceContentView(financeData: FinanceData.sample, customization: .finance)) }),
            CatalogWidget(id: "template_health", name: "健康", description: "展示心率、睡眠与健康数据。",
                           category: .template, accent: .teal, supportedFamilies: templateFamilies,
                           preview: { AnyView(HealthContentView(healthData: HealthData.sample, customization: .health)) }),
            CatalogWidget(id: "template_travel", name: "旅行", description: "展示行程、航班与目的地信息。",
                           category: .template, accent: .teal, supportedFamilies: templateFamilies,
                           preview: { AnyView(TravelContentView(travelData: TravelData.sample, customization: .travel)) }),
        ])

        // MARK: 图表（9）
        let chartFamilies: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge]
        let bars: [ChartDataPoint] = (1...6).map { ChartDataPoint(label: "\($0)月", value: Double.random(in: 20...90)) }
        let line: [TimeSeriesDataPoint] = (0...7).map { TimeSeriesDataPoint(timestamp: Date().addingTimeInterval(-Double($0) * 3600), value: Double.random(in: 20...90)) }
        let multiSeries: [(name: String, data: [TimeSeriesDataPoint], color: Color)] = [
            (name: "营收", data: line, color: .blue),
            (name: "成本", data: (0...7).map { TimeSeriesDataPoint(timestamp: Date().addingTimeInterval(-Double($0) * 3600), value: Double.random(in: 10...60)) }, color: .red),
        ]
        let stats: [(label: String, value: String, trend: Double)] = [
            ("步数", "8,200", 0.2), ("睡眠", "7.5h", 0.05), ("心率", "72", -0.1),
        ]
        items.append(contentsOf: [
            CatalogWidget(id: "chart_bar", name: "柱状图", description: "分类数据的柱状对比。",
                           category: .chart, accent: .orange, supportedFamilies: chartFamilies,
                           preview: { AnyView(WidgetBarChart(data: bars, title: "月度营收", color: .orange)) }),
            CatalogWidget(id: "chart_line", name: "折线图", description: "随时间变化的趋势折线。",
                           category: .chart, accent: .orange, supportedFamilies: chartFamilies,
                           preview: { AnyView(WidgetLineChart(data: line, title: "温度变化", color: .green)) }),
            CatalogWidget(id: "chart_sparkline", name: "迷你走势", description: "紧凑的迷你走势线。",
                           category: .chart, accent: .orange, supportedFamilies: chartFamilies,
                           preview: { AnyView(WidgetSparkline(data: [5, 8, 6, 9, 7, 10, 8, 12], color: .orange)) }),
            CatalogWidget(id: "chart_pie", name: "饼图", description: "占比分布的饼图。",
                           category: .chart, accent: .orange, supportedFamilies: chartFamilies,
                           preview: { AnyView(WidgetPieChart(data: bars, title: "支出占比")) }),
            CatalogWidget(id: "chart_progress", name: "进度环", description: "单指标环形进度。",
                           category: .chart, accent: .orange, supportedFamilies: chartFamilies,
                           preview: { AnyView(WidgetProgressRing(progress: 0.68, title: "目标完成", color: .orange)) }),
            CatalogWidget(id: "chart_multiline", name: "多线对比", description: "多序列趋势对比。",
                           category: .chart, accent: .orange, supportedFamilies: chartFamilies,
                           preview: { AnyView(WidgetMultiLineChart(series: multiSeries, title: "营收 vs 成本")) }),
            CatalogWidget(id: "chart_stats", name: "指标卡", description: "关键指标与涨跌趋势。",
                           category: .chart, accent: .orange, supportedFamilies: chartFamilies,
                           preview: { AnyView(WidgetStatsChart(stats: stats, title: "今日概览")) }),
            CatalogWidget(id: "chart_hbar", name: "水平柱状", description: "水平方向的柱状对比。",
                           category: .chart, accent: .orange, supportedFamilies: chartFamilies,
                           preview: { AnyView(WidgetHorizontalBarChart(data: bars, title: "渠道分布")) }),
            CatalogWidget(id: "chart_activity", name: "活动图", description: "一周活跃度分布。",
                           category: .chart, accent: .orange, supportedFamilies: chartFamilies,
                           preview: { AnyView(WidgetActivityChart(weeklyData: [3, 5, 2, 6, 4, 7, 5], title: "本周活跃")) }),
        ])

        // MARK: 锁屏（15）
        let lockFamilies: [WidgetFamily] = [.accessoryCircular, .accessoryRectangular, .accessoryInline]
        let calEvents: [(title: String, time: String)] = [("团队会议", "14:00"), ("健身", "18:30"), ("读书", "21:00")]
        items.append(contentsOf: [
            CatalogWidget(id: "lock_circular_progress", name: "环形进度", description: "锁屏环形进度（圆形）。",
                           category: .lockscreen, accent: .indigo, supportedFamilies: lockFamilies,
                           preview: { AnyView(CircularProgressWidget(progress: 0.7, icon: "figure.walk", color: .indigo)) }),
            CatalogWidget(id: "lock_circular_icon", name: "环形图标", description: "锁屏图标（圆形）。",
                           category: .lockscreen, accent: .indigo, supportedFamilies: lockFamilies,
                           preview: { AnyView(CircularIconWidget(icon: "heart.fill", color: .indigo)) }),
            CatalogWidget(id: "lock_circular_ring", name: "环形环", description: "锁屏进度环（圆形）。",
                           category: .lockscreen, accent: .indigo, supportedFamilies: lockFamilies,
                           preview: { AnyView(CircularRingWidget(progress: 0.55, color: .green)) }),
            CatalogWidget(id: "lock_rect_text", name: "矩形文本", description: "锁屏文本信息（矩形）。",
                           category: .lockscreen, accent: .indigo, supportedFamilies: lockFamilies,
                           preview: { AnyView(RectangularTextWidget(title: "提醒", subtitle: "15 分钟后开会")) }),
            CatalogWidget(id: "lock_rect_stats", name: "矩形统计", description: "锁屏关键指标（矩形）。",
                           category: .lockscreen, accent: .indigo, supportedFamilies: lockFamilies,
                           preview: { AnyView(RectangularStatsWidget(stats: [(label: "步数", value: "8200"), (label: "卡路里", value: "320")])) }),
            CatalogWidget(id: "lock_rect_progress", name: "矩形进度", description: "锁屏进度条（矩形）。",
                           category: .lockscreen, accent: .indigo, supportedFamilies: lockFamilies,
                           preview: { AnyView(RectangularProgressWidget(progress: 0.6, label: "下载")) }),
            CatalogWidget(id: "lock_rect_calendar", name: "矩形日历", description: "锁屏日程（矩形）。",
                           category: .lockscreen, accent: .indigo, supportedFamilies: lockFamilies,
                           preview: { AnyView(RectangularCalendarWidget(events: calEvents)) }),
            CatalogWidget(id: "lock_rect_weather", name: "矩形天气", description: "锁屏天气（矩形）。",
                           category: .lockscreen, accent: .indigo, supportedFamilies: lockFamilies,
                           preview: { AnyView(RectangularWeatherWidget(temperature: 23, condition: "晴")) }),
            CatalogWidget(id: "lock_inline_text", name: "线性文本", description: "锁屏单行文本。",
                           category: .lockscreen, accent: .indigo, supportedFamilies: lockFamilies,
                           preview: { AnyView(InlineTextWidget(text: "航班已登机")) }),
            CatalogWidget(id: "lock_inline_stats", name: "线性统计", description: "锁屏单行指标。",
                           category: .lockscreen, accent: .indigo, supportedFamilies: lockFamilies,
                           preview: { AnyView(InlineStatsWidget(primary: "步数 8200", secondary: "目标 10000")) }),
            CatalogWidget(id: "lock_battery", name: "电量", description: "锁屏电量组件。",
                           category: .lockscreen, accent: .indigo, supportedFamilies: lockFamilies,
                           preview: { AnyView(LockScreenBatteryWidget(level: 0.78)) }),
            CatalogWidget(id: "lock_timer", name: "计时", description: "锁屏倒计时组件。",
                           category: .lockscreen, accent: .indigo, supportedFamilies: lockFamilies,
                           preview: { AnyView(LockScreenTimerWidget(remaining: 540)) }),
            CatalogWidget(id: "lock_fitness", name: "健身", description: "锁屏健身数据组件。",
                           category: .lockscreen, accent: .indigo, supportedFamilies: lockFamilies,
                           preview: { AnyView(LockScreenFitnessWidget(steps: 8200, heartRate: 72)) }),
            CatalogWidget(id: "lock_countdown", name: "倒计时", description: "锁屏事件倒计时。",
                           category: .lockscreen, accent: .indigo, supportedFamilies: lockFamilies,
                           preview: { AnyView(LockScreenCountdownWidget(eventName: "发布会", targetDate: Date().addingTimeInterval(3600))) }),
            CatalogWidget(id: "lock_quick", name: "快捷操作", description: "锁屏快捷操作组件。",
                           category: .lockscreen, accent: .indigo, supportedFamilies: lockFamilies,
                           preview: { AnyView(LockScreenQuickActionWidget(actions: [("qrcode", .blue), ("creditcard", .blue)])) }),
        ])

        // MARK: 待机（7）
        let standbyFamilies: [WidgetFamily] = [.systemSmall, .systemMedium]
        let standbyEvents: [(title: String, time: Date)] = [
            ("团队会议", Date().addingTimeInterval(1800)),
            ("健身", Date().addingTimeInterval(7200)),
        ]
        items.append(contentsOf: [
            CatalogWidget(id: "standby_clock", name: "时钟", description: "待机模式时钟显示。",
                           category: .standby, accent: .pink, supportedFamilies: standbyFamilies,
                           preview: { AnyView(StandByClockWidget(date: Date())) }),
            CatalogWidget(id: "standby_photo", name: "照片", description: "待机模式照片展示。",
                           category: .standby, accent: .pink, supportedFamilies: standbyFamilies,
                           preview: { AnyView(StandByPhotoWidget(imageName: "photo")) }),
            CatalogWidget(id: "standby_weather", name: "天气", description: "待机模式天气展示。",
                           category: .standby, accent: .pink, supportedFamilies: standbyFamilies,
                           preview: { AnyView(StandByWeatherWidget(temperature: 23, condition: "晴", location: "上海")) }),
            CatalogWidget(id: "standby_calendar", name: "日历", description: "待机模式日程展示。",
                           category: .standby, accent: .pink, supportedFamilies: standbyFamilies,
                           preview: { AnyView(StandByCalendarWidget(events: standbyEvents)) }),
            CatalogWidget(id: "standby_fitness", name: "健身", description: "待机模式健身数据。",
                           category: .standby, accent: .pink, supportedFamilies: standbyFamilies,
                           preview: { AnyView(StandByFitnessWidget(steps: 8200, goal: 10000, calories: 320)) }),
            CatalogWidget(id: "standby_music", name: "音乐", description: "待机模式音乐控制。",
                           category: .standby, accent: .pink, supportedFamilies: standbyFamilies,
                           preview: { AnyView(StandByMusicWidget(trackName: "夜空中最亮的星", artist: "逃跑计划")) }),
            CatalogWidget(id: "standby_countdown", name: "倒计时", description: "待机模式事件倒计时。",
                           category: .standby, accent: .pink, supportedFamilies: standbyFamilies,
                           preview: { AnyView(StandByCountdownWidget(title: "假期", targetDate: Date().addingTimeInterval(86400 * 7))) }),
        ])

        // MARK: 示例（2）
        items.append(contentsOf: [
            CatalogWidget(id: "gallery_crypto", name: "加密货币", description: "示例：实时加密货币行情卡片。",
                           category: .gallery, accent: .green, supportedFamilies: [.systemSmall, .systemMedium, .systemLarge],
                           preview: { AnyView(CryptoWidgetView()) }),
            CatalogWidget(id: "gallery_fitness", name: "健身示例", description: "示例：健身数据展示卡片。",
                           category: .gallery, accent: .green, supportedFamilies: [.systemSmall, .systemMedium, .systemLarge],
                           preview: { AnyView(FitnessWidgetView()) }),
        ])

        // MARK: 实时活动（10）
        let liveFamilies: [WidgetFamily] = [.systemMedium, .systemLarge]
        items.append(contentsOf: [
            CatalogWidget(id: "live_delivery", name: "外卖配送", description: "实时追踪外卖配送进度与位置。",
                           category: .liveActivity, accent: .red, supportedFamilies: liveFamilies,
                           preview: { liveCard(icon: "bicycle", color: .red, title: "外卖配送", lines: ["骑手：WigPlay 速递", "预计 18:30 送达", "进度 60%"]) },
                           startActivity: { Task { let a = DeliveryActivityAttributes(orderId: "WIG-2026", courierName: "WigPlay 速递"); let s = DeliveryActivityAttributes.ContentState(estimatedDelivery: Date().addingTimeInterval(1800), currentLocation: "分拣中心", progress: 0.6); _ = await LiveActivityManager.shared.startActivity(a, contentState: s) } }),
            CatalogWidget(id: "live_ride", name: "叫车", description: "实时追踪网约车司机与行程。",
                           category: .liveActivity, accent: .red, supportedFamilies: liveFamilies,
                           preview: { liveCard(icon: "car.fill", color: .red, title: "网约车", lines: ["司机：王师傅", "沪A·8888", "预计 12 分钟到达"]) },
                           startActivity: { Task { let a = RideActivityAttributes(rideId: "RIDE-1"); let s = RideActivityAttributes.ContentState(driverName: "王师傅", vehicleInfo: "沪A·8888", eta: Date().addingTimeInterval(720), distance: 3.2); _ = await LiveActivityManager.shared.startActivity(a, contentState: s) } }),
            CatalogWidget(id: "live_sports", name: "赛事", description: "实时比分与赛况更新。",
                           category: .liveActivity, accent: .red, supportedFamilies: liveFamilies,
                           preview: { liveCard(icon: "sportscourt.fill", color: .red, title: "篮球直播", lines: ["湖人 98 : 95 凯尔特人", "第 4 节", "剩余 3:24"]) },
                           startActivity: { Task { let a = SportsActivityAttributes(homeTeam: "湖人", awayTeam: "凯尔特人"); let s = SportsActivityAttributes.ContentState(homeScore: 98, awayScore: 95, currentQuarter: "4", timeRemaining: 204); _ = await LiveActivityManager.shared.startActivity(a, contentState: s) } }),
            CatalogWidget(id: "live_timer", name: "计时器", description: "实时活动计时器。",
                           category: .liveActivity, accent: .red, supportedFamilies: liveFamilies,
                           preview: { liveCard(icon: "timer", color: .red, title: "番茄钟", lines: ["专注中", "剩余 12:30"]) },
                           startActivity: { Task { let a = TimerActivityAttributes(timerName: "番茄钟"); let s = TimerActivityAttributes.ContentState(remainingTime: 750, isPaused: false); _ = await LiveActivityManager.shared.startActivity(a, contentState: s) } }),
            CatalogWidget(id: "live_workout", name: "健身活动", description: "实时健身数据追踪。",
                           category: .liveActivity, accent: .red, supportedFamilies: liveFamilies,
                           preview: { liveCard(icon: "figure.run", color: .red, title: "户外跑步", lines: ["5.2 km", "配速 5'40\"", "心率 148"]) },
                           startActivity: { Task { let a = WorkoutActivityAttributes(workoutType: "户外跑步"); let s = WorkoutActivityAttributes.ContentState(heartRate: 148, caloriesBurned: 420, elapsedTime: 1860, distance: 5.2); _ = await LiveActivityManager.shared.startActivity(a, contentState: s) } }),
            CatalogWidget(id: "live_nowplaying", name: "正在播放", description: "实时播放控制与信息。",
                           category: .liveActivity, accent: .red, supportedFamilies: liveFamilies,
                           preview: { liveCard(icon: "music.note", color: .red, title: "正在播放", lines: ["夜空中最亮的星", "逃跑计划"]) },
                           startActivity: { Task { let a = NowPlayingActivityAttributes(appName: "WigPlay"); let s = NowPlayingActivityAttributes.ContentState(title: "夜空中最亮的星", artist: "逃跑计划", isPlaying: true, progress: 75.0); _ = await LiveActivityManager.shared.startActivity(a, contentState: s) } }),
            CatalogWidget(id: "live_flight", name: "航班", description: "实时航班状态与登机口。",
                           category: .liveActivity, accent: .red, supportedFamilies: liveFamilies,
                           preview: { liveCard(icon: "airplane", color: .red, title: "CA1832", lines: ["上海 → 北京", "登机口 A12", " boarding"]) },
                           startActivity: { Task { let a = FlightActivityAttributes(flightNumber: "CA1832", destination: "北京"); let s = FlightActivityAttributes.ContentState(gate: "A12", status: "Boarding", departureTime: Date().addingTimeInterval(3600), delay: 0); _ = await LiveActivityManager.shared.startActivity(a, contentState: s) } }),
            CatalogWidget(id: "live_parking", name: "停车", description: "实时停车余时提醒。",
                           category: .liveActivity, accent: .red, supportedFamilies: liveFamilies,
                           preview: { liveCard(icon: "p.square.fill", color: .red, title: "停车场 B1", lines: ["车位 A-123", "剩余 45:00"]) },
                           startActivity: { Task { let a = ParkingActivityAttributes(lotName: "停车场 B1"); let s = ParkingActivityAttributes.ContentState(spotId: "A-123", remainingTime: 2700, level: "B1"); _ = await LiveActivityManager.shared.startActivity(a, contentState: s) } }),
            CatalogWidget(id: "live_order", name: "订单", description: "实时订单状态更新。",
                           category: .liveActivity, accent: .red, supportedFamilies: liveFamilies,
                           preview: { liveCard(icon: "bag.fill", color: .red, title: "订单 #2026", lines: ["3 件商品", "商家已接单", "预计 30 分钟"]) },
                           startActivity: { Task { let a = OrderActivityAttributes(orderId: "ORD-2026", restaurantName: "WigPlay 餐厅"); let s = OrderActivityAttributes.ContentState(status: "制作中", estimatedTime: Date().addingTimeInterval(1800), itemCount: 3); _ = await LiveActivityManager.shared.startActivity(a, contentState: s) } }),
            CatalogWidget(id: "live_meeting", name: "会议", description: "实时会议信息展示。",
                           category: .liveActivity, accent: .red, supportedFamilies: liveFamilies,
                           preview: { liveCard(icon: "person.2.fill", color: .red, title: "产品周会", lines: ["组织者：张三", "3 人参与", "剩余 25:00"]) },
                           startActivity: { Task { let a = MeetingActivityAttributes(meetingTitle: "产品周会", organizerName: "张三"); let s = MeetingActivityAttributes.ContentState(participantCount: 3, isMuted: false, duration: 1500); _ = await LiveActivityManager.shared.startActivity(a, contentState: s) } }),
        ])

        return items
    }

    /// 实时活动在 App 内无法构造 ActivityViewContext，使用代表性卡片作为预览。
    private static func liveCard(icon: String, color: Color, title: String, lines: [String]) -> AnyView {
        AnyView(
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundColor(color)
                    .font(.title2)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        Text(line).font(.caption).foregroundColor(.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
        )
    }
}

/// 扑克主题预览卡（用于组件库中扑克组件的缩略图展示）。
private struct PokerPreviewCard: View {
    private let suits = ["♠", "♥", "♦", "♣"]
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(.darkGray), Color(.black)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 12) {
                HStack {
                    ForEach(0..<4) { i in
                        Text(suits[i])
                            .font(.title)
                            .foregroundColor(i % 2 == 0 ? .white : .red)
                    }
                }
                Text("扑克对局")
                    .font(.headline)
                    .foregroundColor(.white)
                Text("点击进入对弈")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding()
        }
    }
}
