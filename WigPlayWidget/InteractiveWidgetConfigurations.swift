// InteractiveWidgetConfigurations.swift
// 迁移自 iOS-Widget-Development-Kit 的交互式小组件套件。
//
// 该文件将 InteractiveWidgets.swift 中 8 个可复用交互视图包装为真实的
// WidgetKit Widget 配置，使其出现在主屏幕上并响应点按。状态从 wigplay 的
// App Group（group.com.wigplay）读取，从而与 App 及小组件间保持数据同步。
//
// 交互逻辑、动画、数据共享与用户行为与原套件完全一致：
// - 开关 / 计数器 / 任务清单 / 习惯打卡 通过持久化 Intent（ToggleIntent /
//   IncrementIntent）改写 App Group 并在 perform() 中刷新时间线，会实时更新；
// - 快捷操作 / 计时器 / 评分 / 喝水 使用 ActionIntent，仅广播本地通知并刷新
//   时间线（与原套件一样不持久化状态），保持原始行为不变。
//
// 该文件仅编译进 WigPlayWidget（小组件扩展）Target。

import SwiftUI
import WidgetKit
import AppIntents

/// wigplay 工程统一使用的 App Group。
private let interactiveAppGroup = "group.com.wigplay"

private func interactiveDefaults() -> UserDefaults? {
    UserDefaults(suiteName: interactiveAppGroup)
}

// MARK: - 交互式开关小组件配置
@available(iOS 17.0, *)
struct InteractiveToggleWidgetConfig: Widget {
    let kind = "com.wigplay.widget.interactive.toggle"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: InteractiveToggleProvider()) { entry in
            InteractiveToggleWidget(
                title: entry.title,
                itemId: entry.itemId,
                isOn: entry.isOn,
                onIcon: entry.onIcon,
                offIcon: entry.offIcon,
                onColor: entry.onColor,
                offColor: entry.offColor
            )
        }
        .configurationDisplayName("交互开关")
        .description("轻点即可切换开关状态。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@available(iOS 17.0, *)
struct InteractiveToggleEntry: TimelineEntry {
    let date: Date
    let title: String
    let itemId: String
    let isOn: Bool
    let onIcon: String
    let offIcon: String
    let onColor: Color
    let offColor: Color
}

@available(iOS 17.0, *)
struct InteractiveToggleProvider: TimelineProvider {
    private func sample(isOn: Bool) -> InteractiveToggleEntry {
        InteractiveToggleEntry(
            date: Date(),
            title: "飞行模式",
            itemId: "demo_toggle",
            isOn: isOn,
            onIcon: "checkmark.circle.fill",
            offIcon: "circle",
            onColor: .green,
            offColor: .gray
        )
    }
    
    func placeholder(in context: Context) -> InteractiveToggleEntry { sample(isOn: true) }
    func getSnapshot(in context: Context, completion: @escaping (InteractiveToggleEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<InteractiveToggleEntry>) -> Void) {
        let isOn = interactiveDefaults()?.bool(forKey: "toggle_demo_toggle") ?? false
        completion(Timeline(entries: [sample(isOn: isOn)], policy: .atEnd))
    }
}

// MARK: - 交互式计数器小组件配置
@available(iOS 17.0, *)
struct InteractiveCounterWidgetConfig: Widget {
    let kind = "com.wigplay.widget.interactive.counter"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: InteractiveCounterProvider()) { entry in
            InteractiveCounterWidget(
                title: entry.title,
                counterId: entry.counterId,
                currentValue: entry.currentValue,
                accentColor: entry.accentColor
            )
        }
        .configurationDisplayName("计数器")
        .description("轻点加号 / 减号进行计数。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@available(iOS 17.0, *)
struct InteractiveCounterEntry: TimelineEntry {
    let date: Date
    let title: String
    let counterId: String
    let currentValue: Int
    let accentColor: Color
}

@available(iOS 17.0, *)
struct InteractiveCounterProvider: TimelineProvider {
    private func sample(value: Int) -> InteractiveCounterEntry {
        InteractiveCounterEntry(date: Date(), title: "步数", counterId: "demo_counter", currentValue: value, accentColor: .blue)
    }
    
    func placeholder(in context: Context) -> InteractiveCounterEntry { sample(value: 0) }
    func getSnapshot(in context: Context, completion: @escaping (InteractiveCounterEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<InteractiveCounterEntry>) -> Void) {
        let value = interactiveDefaults()?.integer(forKey: "counter_demo_counter") ?? 0
        completion(Timeline(entries: [sample(value: value)], policy: .atEnd))
    }
}

// MARK: - 交互式任务清单小组件配置
@available(iOS 17.0, *)
struct InteractiveTaskListWidgetConfig: Widget {
    let kind = "com.wigplay.widget.interactive.tasks"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: InteractiveTaskListProvider()) { entry in
            InteractiveTaskListWidget(tasks: entry.tasks, listTitle: entry.listTitle)
        }
        .configurationDisplayName("任务清单")
        .description("勾选完成任务，状态实时保存。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@available(iOS 17.0, *)
struct InteractiveTaskListEntry: TimelineEntry {
    let date: Date
    let tasks: [InteractiveTaskListWidget.Task]
    let listTitle: String
}

@available(iOS 17.0, *)
struct InteractiveTaskListProvider: TimelineProvider {
    private let demoTasks: [(id: String, title: String, priority: InteractiveTaskListWidget.Task.Priority)] = [
        ("task_1", "阅读 10 分钟", .low),
        ("task_2", "健身打卡", .medium),
        ("task_3", "回复邮件", .high),
        ("task_4", "喝水 8 杯", .low)
    ]
    
    private func buildTasks() -> [InteractiveTaskListWidget.Task] {
        let defaults = interactiveDefaults()
        return demoTasks.map { demo in
            let done = defaults?.bool(forKey: "toggle_\(demo.id)") ?? false
            return InteractiveTaskListWidget.Task(id: demo.id, title: demo.title, isCompleted: done, priority: demo.priority)
        }
    }
    
    func placeholder(in context: Context) -> InteractiveTaskListEntry {
        InteractiveTaskListEntry(date: Date(), tasks: buildTasks(), listTitle: "今日任务")
    }
    func getSnapshot(in context: Context, completion: @escaping (InteractiveTaskListEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<InteractiveTaskListEntry>) -> Void) {
        completion(Timeline(entries: [InteractiveTaskListEntry(date: Date(), tasks: buildTasks(), listTitle: "今日任务")], policy: .atEnd))
    }
}

// MARK: - 交互式快捷操作小组件配置
@available(iOS 17.0, *)
struct InteractiveQuickActionsWidgetConfig: Widget {
    let kind = "com.wigplay.widget.interactive.quickactions"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: InteractiveQuickActionsProvider()) { entry in
            InteractiveQuickActionsWidget(actions: entry.actions, columns: entry.columns)
        }
        .configurationDisplayName("快捷操作")
        .description("一键触发常用操作。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@available(iOS 17.0, *)
struct InteractiveQuickActionsEntry: TimelineEntry {
    let date: Date
    let actions: [InteractiveQuickActionsWidget.QuickAction]
    let columns: Int
}

@available(iOS 17.0, *)
struct InteractiveQuickActionsProvider: TimelineProvider {
    private func actions() -> [InteractiveQuickActionsWidget.QuickAction] {
        [
            InteractiveQuickActionsWidget.QuickAction(id: "action_scan", title: "扫码", icon: "qrcode.viewfinder", color: .blue),
            InteractiveQuickActionsWidget.QuickAction(id: "action_pay", title: "付款", icon: "creditcard.fill", color: .green),
            InteractiveQuickActionsWidget.QuickAction(id: "action_call", title: "通话", icon: "phone.fill", color: .orange),
            InteractiveQuickActionsWidget.QuickAction(id: "action_msg", title: "消息", icon: "message.fill", color: .purple)
        ]
    }
    
    func placeholder(in context: Context) -> InteractiveQuickActionsEntry {
        InteractiveQuickActionsEntry(date: Date(), actions: actions(), columns: 2)
    }
    func getSnapshot(in context: Context, completion: @escaping (InteractiveQuickActionsEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<InteractiveQuickActionsEntry>) -> Void) {
        completion(Timeline(entries: [InteractiveQuickActionsEntry(date: Date(), actions: actions(), columns: 2)], policy: .atEnd))
    }
}

// MARK: - 交互式计时器小组件配置
@available(iOS 17.0, *)
struct InteractiveTimerWidgetConfig: Widget {
    let kind = "com.wigplay.widget.interactive.timer"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: InteractiveTimerProvider()) { entry in
            InteractiveTimerWidget(
                timerId: entry.timerId,
                timeRemaining: entry.timeRemaining,
                isRunning: entry.isRunning,
                title: entry.title
            )
        }
        .configurationDisplayName("计时器")
        .description("开始 / 暂停 / 重置计时。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@available(iOS 17.0, *)
struct InteractiveTimerEntry: TimelineEntry {
    let date: Date
    let timerId: String
    let timeRemaining: TimeInterval
    let isRunning: Bool
    let title: String
}

@available(iOS 17.0, *)
struct InteractiveTimerProvider: TimelineProvider {
    private func sample() -> InteractiveTimerEntry {
        InteractiveTimerEntry(date: Date(), timerId: "demo_timer", timeRemaining: 300, isRunning: false, title: "计时器")
    }
    
    func placeholder(in context: Context) -> InteractiveTimerEntry { sample() }
    func getSnapshot(in context: Context, completion: @escaping (InteractiveTimerEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<InteractiveTimerEntry>) -> Void) {
        completion(Timeline(entries: [sample()], policy: .atEnd))
    }
}

// MARK: - 交互式习惯打卡小组件配置
@available(iOS 17.0, *)
struct InteractiveHabitWidgetConfig: Widget {
    let kind = "com.wigplay.widget.interactive.habits"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: InteractiveHabitProvider()) { entry in
            InteractiveHabitWidget(habits: entry.habits, todayIndex: entry.todayIndex)
        }
        .configurationDisplayName("习惯打卡")
        .description("点亮今日习惯，状态实时保存。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@available(iOS 17.0, *)
struct InteractiveHabitEntry: TimelineEntry {
    let date: Date
    let habits: [InteractiveHabitWidget.Habit]
    let todayIndex: Int
}

@available(iOS 17.0, *)
struct InteractiveHabitProvider: TimelineProvider {
    private let todayIndex = 6
    private let demoHabits: [(id: String, name: String, icon: String, color: Color)] = [
        ("habit_water", "喝水", "drop.fill", .cyan),
        ("habit_exercise", "运动", "figure.walk", .green),
        ("habit_read", "阅读", "book.fill", .orange)
    ]
    
    private func buildHabits() -> [InteractiveHabitWidget.Habit] {
        let defaults = interactiveDefaults()
        return demoHabits.map { demo in
            let done = defaults?.bool(forKey: "toggle_\(demo.id)_\(todayIndex)") ?? false
            // 前 6 天为示例进度，索引 6 代表“今天”复选框，读取持久化状态。
            let week: [Bool] = [true, true, false, true, false, true, done]
            return InteractiveHabitWidget.Habit(id: demo.id, name: demo.name, icon: demo.icon, color: demo.color, weekProgress: week)
        }
    }
    
    func placeholder(in context: Context) -> InteractiveHabitEntry {
        InteractiveHabitEntry(date: Date(), habits: buildHabits(), todayIndex: todayIndex)
    }
    func getSnapshot(in context: Context, completion: @escaping (InteractiveHabitEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<InteractiveHabitEntry>) -> Void) {
        completion(Timeline(entries: [InteractiveHabitEntry(date: Date(), habits: buildHabits(), todayIndex: todayIndex)], policy: .atEnd))
    }
}

// MARK: - 交互式评分小组件配置
@available(iOS 17.0, *)
struct InteractiveRatingWidgetConfig: Widget {
    let kind = "com.wigplay.widget.interactive.rating"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: InteractiveRatingProvider()) { entry in
            InteractiveRatingWidget(
                ratingId: entry.ratingId,
                currentRating: entry.currentRating,
                maxRating: entry.maxRating,
                title: entry.title,
                subtitle: entry.subtitle
            )
        }
        .configurationDisplayName("评分")
        .description("点击星星进行评价。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@available(iOS 17.0, *)
struct InteractiveRatingEntry: TimelineEntry {
    let date: Date
    let ratingId: String
    let currentRating: Int
    let maxRating: Int
    let title: String
    let subtitle: String?
}

@available(iOS 17.0, *)
struct InteractiveRatingProvider: TimelineProvider {
    private func sample() -> InteractiveRatingEntry {
        InteractiveRatingEntry(date: Date(), ratingId: "demo_rating", currentRating: 4, maxRating: 5, title: "满意度", subtitle: "本次体验如何？")
    }
    
    func placeholder(in context: Context) -> InteractiveRatingEntry { sample() }
    func getSnapshot(in context: Context, completion: @escaping (InteractiveRatingEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<InteractiveRatingEntry>) -> Void) {
        completion(Timeline(entries: [sample()], policy: .atEnd))
    }
}

// MARK: - 交互式喝水小组件配置
@available(iOS 17.0, *)
struct InteractiveWaterWidgetConfig: Widget {
    let kind = "com.wigplay.widget.interactive.water"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: InteractiveWaterProvider()) { entry in
            InteractiveWaterWidget(
                trackerId: entry.trackerId,
                currentIntake: entry.currentIntake,
                dailyGoal: entry.dailyGoal,
                glassSize: entry.glassSize
            )
        }
        .configurationDisplayName("喝水提醒")
        .description("记录每日饮水量。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@available(iOS 17.0, *)
struct InteractiveWaterEntry: TimelineEntry {
    let date: Date
    let trackerId: String
    let currentIntake: Double
    let dailyGoal: Double
    let glassSize: Double
}

@available(iOS 17.0, *)
struct InteractiveWaterProvider: TimelineProvider {
    private func sample() -> InteractiveWaterEntry {
        InteractiveWaterEntry(date: Date(), trackerId: "demo_water", currentIntake: 750, dailyGoal: 2000, glassSize: 250)
    }
    
    func placeholder(in context: Context) -> InteractiveWaterEntry { sample() }
    func getSnapshot(in context: Context, completion: @escaping (InteractiveWaterEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<InteractiveWaterEntry>) -> Void) {
        completion(Timeline(entries: [sample()], policy: .atEnd))
    }
}
