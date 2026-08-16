import WidgetKit
import SwiftUI
import ActivityKit

/// 通用灵动岛构造器：compact / minimal / expanded 三态共用传入的视图。
@available(iOS 16.1, *)
private func wdkIsland<L: View, T: View, M: View, E: View>(
    leading: @escaping () -> L,
    trailing: @escaping () -> T,
    minimal: @escaping () -> M,
    expanded: @escaping () -> E
) -> DynamicIsland {
    DynamicIsland {
        DynamicIslandExpandedRegion(.leading) { leading() }
        DynamicIslandExpandedRegion(.trailing) { trailing() }
        DynamicIslandExpandedRegion(.bottom) { expanded() }
    } compactLeading: { leading() }
      compactTrailing: { trailing() }
      minimal: { minimal() }
}

// MARK: - 各实时活动的灵动岛 UI

@available(iOS 16.1, *)
private func deliveryIsland(_ c: ActivityViewContext<DeliveryActivityAttributes>) -> DynamicIsland {
    return wdkIsland(
        leading: { Image(systemName: "bicycle").foregroundColor(.red) },
        trailing: { Text("\(Int(c.state.progress * 100))%").font(.caption2.bold()) },
        minimal: { Image(systemName: "bicycle").foregroundColor(.red) },
        expanded: {
            VStack(alignment: .leading, spacing: 4) {
                Text("外卖配送 · \(c.attributes.courierName)").font(.headline)
                Text("当前：\(c.state.currentLocation) · 预计 \(c.state.estimatedDelivery, style: .time)")
                    .font(.subheadline).foregroundColor(.secondary)
                ProgressView(value: c.state.progress).tint(.red)
            }
        }
    )
}

@available(iOS 16.1, *)
private func rideIsland(_ c: ActivityViewContext<RideActivityAttributes>) -> DynamicIsland {
    return wdkIsland(
        leading: { Image(systemName: "car.fill").foregroundColor(.blue) },
        trailing: { Text("\(Int(c.state.eta.timeIntervalSinceNow / 60))分").font(.caption2.bold()) },
        minimal: { Image(systemName: "car.fill").foregroundColor(.blue) },
        expanded: {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(c.state.driverName) · \(c.state.vehicleInfo)").font(.headline)
                Text("距离 \(String(format: "%.1f", c.state.distance)) km · 预计 \(c.state.eta, style: .time)")
                    .font(.subheadline).foregroundColor(.secondary)
            }
        }
    )
}

@available(iOS 16.1, *)
private func sportsIsland(_ c: ActivityViewContext<SportsActivityAttributes>) -> DynamicIsland {
    return wdkIsland(
        leading: { Text(c.state.homeScore.description).font(.caption2.bold()) },
        trailing: { Text(c.state.awayScore.description).font(.caption2.bold()) },
        minimal: { Image(systemName: "sportscourt.fill").foregroundColor(.orange) },
        expanded: {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(c.attributes.homeTeam) \(c.state.homeScore) : \(c.state.awayScore) \(c.attributes.awayTeam)")
                    .font(.headline)
                Text("第 \(c.state.currentQuarter) 节 · 剩余 \(c.state.timeRemaining) 秒")
                    .font(.subheadline).foregroundColor(.secondary)
            }
        }
    )
}

@available(iOS 16.1, *)
private func timerIsland(_ c: ActivityViewContext<TimerActivityAttributes>) -> DynamicIsland {
    let remain = Int(c.state.remainingTime)
    let mm = remain / 60, ss = remain % 60
    return wdkIsland(
        leading: { Image(systemName: "timer").foregroundColor(.purple) },
        trailing: { Text(String(format: "%d:%02d", mm, ss)).font(.caption2.bold()) },
        minimal: { Image(systemName: "timer").foregroundColor(.purple) },
        expanded: {
            VStack(alignment: .leading, spacing: 4) {
                Text(c.attributes.timerName).font(.headline)
                Text("剩余 \(String(format: "%d:%02d", mm, ss))\(c.state.isPaused ? " · 已暂停" : "")")
                    .font(.subheadline).foregroundColor(.secondary)
            }
        }
    )
}

@available(iOS 16.1, *)
private func workoutIsland(_ c: ActivityViewContext<WorkoutActivityAttributes>) -> DynamicIsland {
    return wdkIsland(
        leading: { Image(systemName: "heart.fill").foregroundColor(.pink) },
        trailing: { Text("\(c.state.heartRate)").font(.caption2.bold()) },
        minimal: { Image(systemName: "figure.run").foregroundColor(.pink) },
        expanded: {
            VStack(alignment: .leading, spacing: 4) {
                Text(c.attributes.workoutType).font(.headline)
                Text("心率 \(c.state.heartRate) · 消耗 \(c.state.caloriesBurned) kcal · \(Int(c.state.elapsedTime)/60) 分")
                    .font(.subheadline).foregroundColor(.secondary)
            }
        }
    )
}

@available(iOS 16.1, *)
private func nowPlayingIsland(_ c: ActivityViewContext<NowPlayingActivityAttributes>) -> DynamicIsland {
    return wdkIsland(
        leading: { Image(systemName: "music.note").foregroundColor(.indigo) },
        trailing: { Image(systemName: c.state.isPlaying ? "play.fill" : "pause.fill").foregroundColor(.indigo) },
        minimal: { Image(systemName: "music.note").foregroundColor(.indigo) },
        expanded: {
            VStack(alignment: .leading, spacing: 4) {
                Text(c.state.title).font(.headline)
                Text(c.state.artist).font(.subheadline).foregroundColor(.secondary)
                ProgressView(value: c.state.progress / 100.0).tint(.indigo)
            }
        }
    )
}

@available(iOS 16.1, *)
private func flightIsland(_ c: ActivityViewContext<FlightActivityAttributes>) -> DynamicIsland {
    return wdkIsland(
        leading: { Image(systemName: "airplane").foregroundColor(.teal) },
        trailing: { Text(c.state.gate).font(.caption2.bold()) },
        minimal: { Image(systemName: "airplane").foregroundColor(.teal) },
        expanded: {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(c.attributes.flightNumber) → \(c.attributes.destination)").font(.headline)
                Text("登机口 \(c.state.gate) · \(c.state.status) · \(c.state.departureTime, style: .time)")
                    .font(.subheadline).foregroundColor(.secondary)
            }
        }
    )
}

@available(iOS 16.1, *)
private func parkingIsland(_ c: ActivityViewContext<ParkingActivityAttributes>) -> DynamicIsland {
    let remain = Int(c.state.remainingTime)
    let mm = remain / 60, ss = remain % 60
    return wdkIsland(
        leading: { Text("P").font(.caption2.bold()).foregroundColor(.brown) },
        trailing: { Text(String(format: "%d:%02d", mm, ss)).font(.caption2.bold()) },
        minimal: { Text("P").font(.caption2.bold()).foregroundColor(.brown) },
        expanded: {
            VStack(alignment: .leading, spacing: 4) {
                Text(c.attributes.lotName).font(.headline)
                Text("车位 \(c.state.spotId) · 楼层 \(c.state.level) · 剩余 \(String(format: "%d:%02d", mm, ss))")
                    .font(.subheadline).foregroundColor(.secondary)
            }
        }
    )
}

@available(iOS 16.1, *)
private func orderIsland(_ c: ActivityViewContext<OrderActivityAttributes>) -> DynamicIsland {
    return wdkIsland(
        leading: { Image(systemName: "bag.fill").foregroundColor(.green) },
        trailing: { Text(c.state.status).font(.caption2.bold()) },
        minimal: { Image(systemName: "bag.fill").foregroundColor(.green) },
        expanded: {
            VStack(alignment: .leading, spacing: 4) {
                Text(c.attributes.restaurantName).font(.headline)
                Text("\(c.state.itemCount) 件商品 · \(c.state.status)")
                    .font(.subheadline).foregroundColor(.secondary)
            }
        }
    )
}

@available(iOS 16.1, *)
private func meetingIsland(_ c: ActivityViewContext<MeetingActivityAttributes>) -> DynamicIsland {
    return wdkIsland(
        leading: { Image(systemName: "person.2.fill").foregroundColor(.cyan) },
        trailing: { Text("\(c.state.participantCount)").font(.caption2.bold()) },
        minimal: { Image(systemName: "person.2.fill").foregroundColor(.cyan) },
        expanded: {
            VStack(alignment: .leading, spacing: 4) {
                Text(c.attributes.meetingTitle).font(.headline)
                Text("组织者 \(c.attributes.organizerName) · \(c.state.participantCount) 人参与")
                    .font(.subheadline).foregroundColor(.secondary)
            }
        }
    )
}

/// 将 `ActivityConfiguration` 包装为可注册进 `WidgetBundle` 的 `Widget`。
///
/// 原因：此 SDK 的 `WidgetBundleBuilder.buildExpression` 只接受 `Widget`，
/// 而 `ActivityConfiguration` 仅遵循 `WidgetConfiguration`（不遵循 `Widget`），
/// 无法直接作为 `WidgetBundle.body` 的表达式。故用一个泛型 `Widget` 包装，
/// 其 `body` 返回 `ActivityConfiguration`（本身就是 `WidgetConfiguration`）。
/// 通过为所有存储属性提供默认值以生成隐式 `init()`，满足 `Widget` 协议要求。
@available(iOS 16.1, *)
private struct WDKLiveActivityWidget<Attributes: ActivityAttributes>: Widget {
    var attributesType: Attributes.Type = Attributes.self
    var content: (ActivityViewContext<Attributes>) -> AnyView = { _ in AnyView(EmptyView()) }
    var makeIsland: (ActivityViewContext<Attributes>) -> DynamicIsland = { _ in
        DynamicIsland {
            DynamicIslandExpandedRegion(.leading) { EmptyView() }
            DynamicIslandExpandedRegion(.trailing) { EmptyView() }
            DynamicIslandExpandedRegion(.bottom) { EmptyView() }
        } compactLeading: { EmptyView() } compactTrailing: { EmptyView() } minimal: { EmptyView() }
    }

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: attributesType) { content($0) } dynamicIsland: { makeIsland($0) }
    }
}

/// Widget extension entry point。
///
/// 注册 wigplay 自有模板（扑克）以及从 iOS-Widget-Development-Kit 完整迁移过来的
/// 全部小组件。由于单个 `WidgetBundle.body` 最多只能包含 10 个组件
/// （`@WidgetBundleBuilder` 的固有限制，超过会触发 “Extra argument in call” 编译错误，
/// 进而导致整个 Widget 扩展无法编译、桌面上选不到新组件），这里改用**嵌套子 Bundle**
/// 的方案：把全部组件按类别拆分成多个 `WidgetBundle`，每个子 Bundle 内不超过 10 个，
/// 再在主 Bundle 的 `body` 中通过 `子Bundle().body` 拼接起来。
///
/// 这样既能让全部组件都正确注册到系统中（桌面上全部可选），也避免触发编译上限。
@main
struct WigPlayWidgetBundle: WidgetBundle {
    init() {
        registerBuiltinTemplates()
    }

    @WidgetBundleBuilder
    var body: some Widget {
        // 本工程使用 Xcode 26 的 WidgetBundleBuilder，其 buildBlock 为可变参数
        // （repeat each C），可直接平铺任意多个组件，不存在「单 Bundle 最多 10 个」
        // 的编译上限。此处把所有已实现的组件作为顶层 buildExpression 平铺列出，
        // 确保每个组件都被 WidgetKit 单独注册，桌面上全部可选。

        // 自有模板（扑克）+ 交互式小组件（9）
        WigPlayWidget()
        InteractiveToggleWidgetConfig()
        InteractiveCounterWidgetConfig()
        InteractiveTaskListWidgetConfig()
        InteractiveQuickActionsWidgetConfig()
        InteractiveTimerWidgetConfig()
        InteractiveHabitWidgetConfig()
        InteractiveRatingWidgetConfig()
        InteractiveWaterWidgetConfig()

        // 模板静态小组件（10）
        WDKWidget(kind: "com.wigplay.widget.wdk.weather", displayName: "天气", description: "当前天气状况", supportedFamilies: [.systemSmall, .systemMedium, .systemLarge]) {
            AnyView(WeatherContentView(weatherData: .sample, customization: .weather))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.calendar", displayName: "日历", description: "今日日程概览", supportedFamilies: [.systemSmall, .systemMedium, .systemLarge]) {
            AnyView(CalendarContentView(events: CalendarEvent.sample, customization: .calendar))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.fitness", displayName: "健身", description: "今日运动数据", supportedFamilies: [.systemSmall, .systemMedium, .systemLarge]) {
            AnyView(FitnessContentView(fitnessData: .sample, customization: .fitness))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.news", displayName: "资讯", description: "最新头条", supportedFamilies: [.systemSmall, .systemMedium, .systemLarge]) {
            AnyView(NewsContentView(newsItems: NewsItem.sample, customization: .news))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.social", displayName: "社交", description: "社交动态", supportedFamilies: [.systemSmall, .systemMedium, .systemLarge]) {
            AnyView(SocialContentView(socialUpdates: SocialUpdate.sample, customization: .social))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.productivity", displayName: "效率", description: "任务与专注", supportedFamilies: [.systemSmall, .systemMedium, .systemLarge]) {
            AnyView(ProductivityContentView(productivityData: .sample, customization: .productivity))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.entertainment", displayName: "娱乐", description: "影视推荐", supportedFamilies: [.systemSmall, .systemMedium, .systemLarge]) {
            AnyView(EntertainmentContentView(entertainmentItems: EntertainmentItem.sample, customization: .entertainment))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.finance", displayName: "财经", description: "投资组合概览", supportedFamilies: [.systemSmall, .systemMedium, .systemLarge]) {
            AnyView(FinanceContentView(financeData: .sample, customization: .finance))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.health", displayName: "健康", description: "健康指标", supportedFamilies: [.systemSmall, .systemMedium, .systemLarge]) {
            AnyView(HealthContentView(healthData: .sample, customization: .health))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.travel", displayName: "出行", description: "行程与航班", supportedFamilies: [.systemSmall, .systemMedium, .systemLarge]) {
            AnyView(TravelContentView(travelData: .sample, customization: .travel))
        }

        // 图表小组件（9）
        WDKWidget(kind: "com.wigplay.widget.wdk.bar", displayName: "柱状图", description: "柱状图表", supportedFamilies: [.systemSmall, .systemMedium]) {
            AnyView(WidgetBarChart(data: WDKSampleData.bar(), title: "周活跃", color: .blue))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.line", displayName: "折线图", description: "折线趋势", supportedFamilies: [.systemSmall, .systemMedium]) {
            AnyView(WidgetLineChart(data: WDKSampleData.timeSeries(), title: "趋势", color: .green))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.sparkline", displayName: "迷你折线", description: "迷你走势", supportedFamilies: [.systemSmall, .systemMedium]) {
            AnyView(WidgetSparkline(data: [1, 3, 2, 5, 4, 6, 5, 7], color: .orange))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.pie", displayName: "饼图", description: "占比分布", supportedFamilies: [.systemSmall, .systemMedium]) {
            AnyView(WidgetPieChart(data: WDKSampleData.pie(), title: "时间分配"))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.progressring", displayName: "进度环", description: "目标进度", supportedFamilies: [.systemSmall, .systemMedium]) {
            AnyView(WidgetProgressRing(progress: 0.7, title: "目标", color: .blue))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.multiline", displayName: "多线图", description: "多序列对比", supportedFamilies: [.systemSmall, .systemMedium]) {
            AnyView(WidgetMultiLineChart(series: WDKSampleData.multiLine(), title: "对比"))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.stats", displayName: "指标卡", description: "关键指标", supportedFamilies: [.systemSmall, .systemMedium]) {
            AnyView(WidgetStatsChart(stats: WDKSampleData.stats(), title: "指标"))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.hbar", displayName: "横向柱", description: "横向对比", supportedFamilies: [.systemSmall, .systemMedium]) {
            AnyView(WidgetHorizontalBarChart(data: WDKSampleData.horizontal(), title: "平台"))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.activity", displayName: "活动图", description: "本周活动", supportedFamilies: [.systemSmall, .systemMedium]) {
            AnyView(WidgetActivityChart(weeklyData: WDKSampleData.weekly(), title: "本周"))
        }

        // 锁屏小组件 A（10）
        WDKWidget(kind: "com.wigplay.widget.wdk.ls.circularprogress", displayName: "锁屏·圆环进度", description: "环形进度", supportedFamilies: [.accessoryCircular]) {
            AnyView(CircularProgressWidget(progress: 0.7, icon: "star.fill", color: .blue))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.ls.circularicon", displayName: "锁屏·圆形图标", description: "图标", supportedFamilies: [.accessoryCircular]) {
            AnyView(CircularIconWidget(icon: "heart.fill", color: .red))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.ls.circularring", displayName: "锁屏·圆环", description: "进度环", supportedFamilies: [.accessoryCircular]) {
            AnyView(CircularRingWidget(progress: 0.6, color: .green))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.ls.rectext", displayName: "锁屏·文本", description: "标题+副标题", supportedFamilies: [.accessoryRectangular]) {
            AnyView(RectangularTextWidget(title: "会议", subtitle: "10:00 AM"))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.ls.rectstats", displayName: "锁屏·统计", description: "多项指标", supportedFamilies: [.accessoryRectangular]) {
            AnyView(RectangularStatsWidget(stats: [("步数", "8432"), ("心率", "72")]))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.ls.rectprogress", displayName: "锁屏·进度", description: "线性进度", supportedFamilies: [.accessoryRectangular]) {
            AnyView(RectangularProgressWidget(progress: 0.6, label: "下载"))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.ls.rectcalendar", displayName: "锁屏·日程", description: "今日事件", supportedFamilies: [.accessoryRectangular]) {
            AnyView(RectangularCalendarWidget(events: [("站会", "9:00"), ("评审", "15:00")]))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.ls.rectweather", displayName: "锁屏·天气", description: "天气概况", supportedFamilies: [.accessoryRectangular]) {
            AnyView(RectangularWeatherWidget(temperature: 22, condition: "晴"))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.ls.inlinetext", displayName: "锁屏·内联文本", description: "单行文本", supportedFamilies: [.accessoryInline]) {
            AnyView(InlineTextWidget(text: "3 条新消息"))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.ls.inlinestats", displayName: "锁屏·内联统计", description: "行内指标", supportedFamilies: [.accessoryInline]) {
            AnyView(InlineStatsWidget(primary: "8.4k", secondary: "步数"))
        }

        // 锁屏小组件 B（5）
        WDKWidget(kind: "com.wigplay.widget.wdk.ls.battery", displayName: "锁屏·电量", description: "电量状态", supportedFamilies: [.accessoryCircular, .accessoryRectangular, .accessoryInline]) {
            AnyView(WDKLockBatteryView())
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.ls.timer", displayName: "锁屏·计时器", description: "计时", supportedFamilies: [.accessoryCircular, .accessoryRectangular, .accessoryInline]) {
            AnyView(WDKLockTimerView())
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.ls.fitness", displayName: "锁屏·健身", description: "健身数据", supportedFamilies: [.accessoryCircular, .accessoryRectangular, .accessoryInline]) {
            AnyView(WDKLockFitnessView())
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.ls.countdown", displayName: "锁屏·倒计时", description: "事件倒计时", supportedFamilies: [.accessoryCircular, .accessoryRectangular, .accessoryInline]) {
            AnyView(WDKLockCountdownView())
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.ls.quickaction", displayName: "锁屏·快捷操作", description: "快捷操作", supportedFamilies: [.accessoryCircular, .accessoryRectangular, .accessoryInline]) {
            AnyView(WDKLockQuickActionView())
        }

        // StandBy 小组件（7）
        WDKWidget(kind: "com.wigplay.widget.wdk.standby.clock", displayName: "StandBy·时钟", description: "大号时钟", supportedFamilies: [.systemMedium, .systemLarge]) {
            AnyView(StandByClockWidget())
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.standby.photo", displayName: "StandBy·照片", description: "照片展示", supportedFamilies: [.systemMedium, .systemLarge]) {
            AnyView(StandByPhotoWidget())
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.standby.weather", displayName: "StandBy·天气", description: "天气展示", supportedFamilies: [.systemMedium, .systemLarge]) {
            AnyView(StandByWeatherWidget(temperature: 22, condition: "sunny", location: "San Francisco"))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.standby.calendar", displayName: "StandBy·日历", description: "今日日程", supportedFamilies: [.systemMedium, .systemLarge]) {
            AnyView(StandByCalendarWidget(events: [("团队站会", Date()), ("午餐", Date().addingTimeInterval(3600))]))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.standby.fitness", displayName: "StandBy·健身", description: "健身环", supportedFamilies: [.systemMedium, .systemLarge]) {
            AnyView(StandByFitnessWidget(steps: 8432, goal: 10000, calories: 420))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.standby.music", displayName: "StandBy·音乐", description: "正在播放", supportedFamilies: [.systemMedium, .systemLarge]) {
            AnyView(StandByMusicWidget(trackName: "Shape of You", artist: "Ed Sheeran", isPlaying: true))
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.standby.countdown", displayName: "StandBy·倒计时", description: "日子倒计时", supportedFamilies: [.systemMedium, .systemLarge]) {
            AnyView(StandByCountdownWidget(title: "假期", targetDate: Date().addingTimeInterval(86400 * 12)))
        }

        // 组件库示例（2）
        WDKWidget(kind: "com.wigplay.widget.wdk.gallery.crypto", displayName: "加密货币", description: "BTC 行情", supportedFamilies: [.systemSmall, .systemMedium]) {
            AnyView(CryptoWidgetView())
        }
        WDKWidget(kind: "com.wigplay.widget.wdk.gallery.fitness", displayName: "健身·示例", description: "步数示例", supportedFamilies: [.systemSmall, .systemMedium]) {
            AnyView(FitnessWidgetView())
        }

        // 实时活动（10）
        WDKLiveActivityWidget(attributesType: DeliveryActivityAttributes.self) { AnyView(DeliveryLiveActivityView(context: $0)) } makeIsland: { deliveryIsland($0) }
        WDKLiveActivityWidget(attributesType: RideActivityAttributes.self) { AnyView(RideLiveActivityView(context: $0)) } makeIsland: { rideIsland($0) }
        WDKLiveActivityWidget(attributesType: SportsActivityAttributes.self) { AnyView(SportsLiveActivityView(context: $0)) } makeIsland: { sportsIsland($0) }
        WDKLiveActivityWidget(attributesType: TimerActivityAttributes.self) { AnyView(TimerLiveActivityView(context: $0)) } makeIsland: { timerIsland($0) }
        WDKLiveActivityWidget(attributesType: WorkoutActivityAttributes.self) { AnyView(WorkoutLiveActivityView(context: $0)) } makeIsland: { workoutIsland($0) }
        WDKLiveActivityWidget(attributesType: NowPlayingActivityAttributes.self) { AnyView(NowPlayingLiveActivityView(context: $0)) } makeIsland: { nowPlayingIsland($0) }
        WDKLiveActivityWidget(attributesType: FlightActivityAttributes.self) { AnyView(FlightLiveActivityView(context: $0)) } makeIsland: { flightIsland($0) }
        WDKLiveActivityWidget(attributesType: ParkingActivityAttributes.self) { AnyView(ParkingLiveActivityView(context: $0)) } makeIsland: { parkingIsland($0) }
        WDKLiveActivityWidget(attributesType: OrderActivityAttributes.self) { AnyView(OrderLiveActivityView(context: $0)) } makeIsland: { orderIsland($0) }
        WDKLiveActivityWidget(attributesType: MeetingActivityAttributes.self) { AnyView(MeetingLiveActivityView(context: $0)) } makeIsland: { meetingIsland($0) }
    }
}

