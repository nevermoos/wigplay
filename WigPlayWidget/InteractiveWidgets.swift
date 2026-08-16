// InteractiveWidgets.swift
// 迁移自 iOS-Widget-Development-Kit (Sources/Interactive/InteractiveWidgets.swift)
//
// 本文件包含该开发套件中全部交互式小组件的源码：可复用的 SwiftUI 视图、
// 配套 AppIntent、交互协议及按钮样式。迁移时仅将 App Group 从原来的
// "group.widget.interactive" 调整为 wigplay 工程使用的 "group.com.wigplay"，
// 其余交互逻辑、动画、数据共享与用户交互行为保持与原套件完全一致。
//
// 该文件仅编译进 WigPlayWidget（小组件扩展）Target。

import SwiftUI
import WidgetKit
import AppIntents

// MARK: - 交互协议
public protocol InteractiveWidgetProtocol {
    associatedtype IntentType: AppIntent
    var title: String { get }
    var supportedFamilies: [WidgetFamily] { get }
}

public protocol WidgetIntentProtocol: AppIntent {
    static var intentIdentifier: String { get }
}

// MARK: - 共享 AppIntent

/// 通用开关交互：持久化到 App Group 并刷新时间线。
public struct ToggleIntent: AppIntent {
    public static var title: LocalizedStringResource = "Toggle Item"
    
    @Parameter(title: "Item ID")
    public var itemId: String
    
    @Parameter(title: "New State")
    public var newState: Bool
    
    public init() {}
    
    public init(itemId: String, newState: Bool) {
        self.itemId = itemId
        self.newState = newState
    }
    
    public func perform() async throws -> some IntentResult {
        let defaults = UserDefaults(suiteName: "group.com.wigplay")
        defaults?.set(newState, forKey: "toggle_\(itemId)")
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// 计数器增减交互：持久化到 App Group 并刷新时间线。
public struct IncrementIntent: AppIntent {
    public static var title: LocalizedStringResource = "Increment Counter"
    
    @Parameter(title: "Counter ID")
    public var counterId: String
    
    @Parameter(title: "Delta")
    public var delta: Int
    
    public init() {}
    
    public init(counterId: String, delta: Int) {
        self.counterId = counterId
        self.delta = delta
    }
    
    public func perform() async throws -> some IntentResult {
        let defaults = UserDefaults(suiteName: "group.com.wigplay")
        let current = defaults?.integer(forKey: "counter_\(counterId)") ?? 0
        defaults?.set(current + delta, forKey: "counter_\(counterId)")
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// 刷新时间线交互（可选提供 widget kind 精确刷新）。
public struct RefreshWidgetIntent: AppIntent {
    public static var title: LocalizedStringResource = "Refresh Widget"
    
    @Parameter(title: "Widget Kind", default: "")
    public var widgetKind: String
    
    public init() {}
    
    public init(widgetKind: String) {
        self.widgetKind = widgetKind
    }
    
    public func perform() async throws -> some IntentResult {
        if widgetKind.isEmpty {
            WidgetCenter.shared.reloadAllTimelines()
        } else {
            WidgetCenter.shared.reloadTimelines(ofKind: widgetKind)
        }
        return .result()
    }
}

/// 通用动作交互：发送本地通知（在扩展进程内广播），不持久化状态，
/// 与原套件行为保持一致。
public struct ActionIntent: AppIntent {
    public static var title: LocalizedStringResource = "Widget Action"
    
    @Parameter(title: "Action ID")
    public var actionId: String
    
    // 注：AppIntents 的 @Parameter 不支持 [String: String] 字典类型（不符合 _IntentValue）。
    // 由于所有调用点均只传入 actionId，parameters 仅作内部携带用，故改为普通存储属性，
    // 不参与意图序列化，保持与原套件一致的通知广播行为。
    public var parameters: [String: String] = [:]
    
    public init() {}
    
    public init(actionId: String, parameters: [String: String] = [:]) {
        self.actionId = actionId
        self.parameters = parameters
    }
    
    public func perform() async throws -> some IntentResult {
        NotificationCenter.default.post(
            name: Notification.Name("WidgetAction"),
            object: nil,
            userInfo: ["actionId": actionId, "parameters": parameters]
        )
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// 评分交互：持久化评分到 App Group 并刷新时间线，按钮点击后评分立即更新。
public struct RatingIntent: AppIntent {
    public static var title: LocalizedStringResource = "Set Rating"

    @Parameter(title: "Rating ID")
    public var ratingId: String

    @Parameter(title: "Rating")
    public var rating: Int

    public init() {}

    public init(ratingId: String, rating: Int) {
        self.ratingId = ratingId
        self.rating = rating
    }

    public func perform() async throws -> some IntentResult {
        let defaults = UserDefaults(suiteName: "group.com.wigplay")
        defaults?.set(rating, forKey: "rating_\(ratingId)")
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// 计时器交互：在 App Group 中维护「剩余秒数 / 是否运行」状态，支持开始-暂停与重置。
public struct TimerIntent: AppIntent {
    public static var title: LocalizedStringResource = "Control Timer"

    @Parameter(title: "Timer ID")
    public var timerId: String

    @Parameter(title: "Action", default: "toggle")
    public var action: String

    public init() {}

    public init(timerId: String, action: String) {
        self.timerId = timerId
        self.action = action
    }

    public func perform() async throws -> some IntentResult {
        let defaults = UserDefaults(suiteName: "group.com.wigplay")
        let remainingKey = "timer_\(timerId)_remaining"
        let runningKey = "timer_\(timerId)_running"
        var remaining = defaults?.double(forKey: remainingKey) ?? 300
        var running = defaults?.bool(forKey: runningKey) ?? false
        if action == "reset" {
            remaining = 300
            running = false
        } else {
            running.toggle()
        }
        defaults?.set(remaining, forKey: remainingKey)
        defaults?.set(running, forKey: runningKey)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// 喝水交互：在 App Group 中累加/扣减饮水量，按钮点击后进度立即更新。
public struct WaterIntent: AppIntent {
    public static var title: LocalizedStringResource = "Add Water"

    @Parameter(title: "Tracker ID")
    public var trackerId: String

    @Parameter(title: "Delta")
    public var delta: Double

    public init() {}

    public init(trackerId: String, delta: Double) {
        self.trackerId = trackerId
        self.delta = delta
    }

    public func perform() async throws -> some IntentResult {
        let defaults = UserDefaults(suiteName: "group.com.wigplay")
        let key = "water_\(trackerId)"
        let current = defaults?.double(forKey: key) ?? 750
        let next = max(0, current + delta)
        defaults?.set(next, forKey: key)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

// MARK: - 共享按钮样式
/// 遵循 `ButtonStyle`（`.buttonStyle(_:)` 要求），按启用/按下状态渲染外观。
public struct InteractiveWidgetButtonStyle: ButtonStyle {
    public var backgroundColor: Color
    public var foregroundColor: Color
    public var isEnabled: Bool

    public init(backgroundColor: Color = .blue, foregroundColor: Color = .white, isEnabled: Bool = true) {
        self.backgroundColor = backgroundColor
        self.foregroundColor = foregroundColor
        self.isEnabled = isEnabled
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(isEnabled ? foregroundColor : .gray)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(isEnabled ? backgroundColor : Color.gray.opacity(0.3))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .scaleEffect(isEnabled ? (configuration.isPressed ? 0.92 : 1.0) : 0.95)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// MARK: - 交互式开关小组件
@available(iOS 17.0, *)
public struct InteractiveToggleWidget: View {
    public let title: String
    public let itemId: String
    public let isOn: Bool
    public let onIcon: String
    public let offIcon: String
    public let onColor: Color
    public let offColor: Color
    
    public init(title: String, itemId: String, isOn: Bool, onIcon: String = "checkmark.circle.fill", offIcon: String = "circle", onColor: Color = .green, offColor: Color = .gray) {
        self.title = title
        self.itemId = itemId
        self.isOn = isOn
        self.onIcon = onIcon
        self.offIcon = offIcon
        self.onColor = onColor
        self.offColor = offColor
    }
    
    public var body: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: isOn ? onIcon : offIcon)
                    .foregroundColor(isOn ? onColor : offColor)
                    .font(.title2)
                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isOn)
                
                Text(title)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Spacer()
            }
            
            Button(intent: ToggleIntent(itemId: itemId, newState: !isOn)) {
                HStack {
                    Image(systemName: isOn ? "xmark.circle.fill" : "checkmark.circle.fill")
                    Text(isOn ? "关闭" : "开启")
                }
            }
            .buttonStyle(InteractiveWidgetButtonStyle(
                backgroundColor: isOn ? offColor : onColor,
                foregroundColor: .white,
                isEnabled: true
            ))
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - 交互式计数器小组件
@available(iOS 17.0, *)
public struct InteractiveCounterWidget: View {
    public let title: String
    public let counterId: String
    public let currentValue: Int
    public let accentColor: Color
    
    public init(title: String, counterId: String, currentValue: Int, accentColor: Color = .blue) {
        self.title = title
        self.counterId = counterId
        self.currentValue = currentValue
        self.accentColor = accentColor
    }
    
    public var body: some View {
        VStack(spacing: 16) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            
            Text("\(currentValue)")
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundColor(accentColor)
                .contentTransition(.numericText())
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: currentValue)
            
            HStack(spacing: 12) {
                Button(intent: IncrementIntent(counterId: counterId, delta: -1)) {
                    Image(systemName: "minus.circle.fill")
                        .font(.title)
                }
                .buttonStyle(.plain)
                .foregroundColor(accentColor)
                
                Button(intent: IncrementIntent(counterId: counterId, delta: 1)) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title)
                }
                .buttonStyle(.plain)
                .foregroundColor(accentColor)
            }
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - 交互式任务清单小组件
@available(iOS 17.0, *)
public struct InteractiveTaskListWidget: View {
    public struct Task: Identifiable {
        public let id: String
        public let title: String
        public var isCompleted: Bool
        public let priority: Priority
        
        public enum Priority: String, CaseIterable {
            case low, medium, high
            
            public var color: Color {
                switch self {
                case .low: return .green
                case .medium: return .orange
                case .high: return .red
                }
            }
        }
        
        public init(id: String, title: String, isCompleted: Bool, priority: Priority) {
            self.id = id
            self.title = title
            self.isCompleted = isCompleted
            self.priority = priority
        }
    }
    
    public let tasks: [Task]
    public let listTitle: String
    
    public init(tasks: [Task], listTitle: String = "任务清单") {
        self.tasks = tasks
        self.listTitle = listTitle
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(listTitle)
                .font(.headline)
                .foregroundColor(.primary)
            
            LazyVStack(spacing: 8) {
                ForEach(tasks) { task in
                    HStack(spacing: 12) {
                        Button(intent: ToggleIntent(itemId: task.id, newState: !task.isCompleted)) {
                            Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(task.isCompleted ? .green : .gray)
                                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: task.isCompleted)
                        }
                        .buttonStyle(.plain)
                        
                        Text(task.title)
                            .font(.subheadline)
                            .strikethrough(task.isCompleted)
                            .foregroundColor(task.isCompleted ? .secondary : .primary)
                        
                        Spacer()
                        
                        Circle()
                            .fill(task.priority.color)
                            .frame(width: 8, height: 8)
                    }
                }
            }
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - 交互式快捷操作小组件
@available(iOS 17.0, *)
public struct InteractiveQuickActionsWidget: View {
    public struct QuickAction: Identifiable {
        public let id: String
        public let title: String
        public let icon: String
        public let color: Color
        public let url: URL?
        
        public init(id: String, title: String, icon: String, color: Color, url: URL? = nil) {
            self.id = id
            self.title = title
            self.icon = icon
            self.color = color
            self.url = url
        }
    }
    
    public let actions: [QuickAction]
    public let columns: Int
    
    public init(actions: [QuickAction], columns: Int = 2) {
        self.actions = actions
        self.columns = columns
    }
    
    public var body: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: columns), spacing: 12) {
                ForEach(actions) { action in
                    if let url = action.url {
                        Link(destination: url) {
                            actionContent(action)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button(intent: ActionIntent(actionId: action.id)) {
                            actionContent(action)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
    
    private func actionContent(_ action: QuickAction) -> some View {
        VStack(spacing: 6) {
            Image(systemName: action.icon)
                .font(.title2)
                .foregroundColor(action.color)
            Text(action.title)
                .font(.caption)
                .foregroundColor(.primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(action.color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .scaleEffect(1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: action.id)
    }
}

// MARK: - 交互式计时器小组件
@available(iOS 17.0, *)
public struct InteractiveTimerWidget: View {
    public let timerId: String
    public let timeRemaining: TimeInterval
    public let isRunning: Bool
    public let title: String
    
    public init(timerId: String, timeRemaining: TimeInterval, isRunning: Bool, title: String = "Timer") {
        self.timerId = timerId
        self.timeRemaining = timeRemaining
        self.isRunning = isRunning
        self.title = title
    }
    
    public var body: some View {
        VStack(spacing: 16) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            
            Text(formatTime(timeRemaining))
                .font(.system(size: 40, weight: .bold, design: .monospaced))
                .foregroundColor(.primary)
                .contentTransition(.numericText())
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: timeRemaining)
            
            HStack(spacing: 12) {
                Button(intent: TimerIntent(timerId: timerId, action: "toggle")) {
                    Image(systemName: isRunning ? "pause.circle.fill" : "play.circle.fill")
                    .font(.title)
                }
                .buttonStyle(.plain)
                .foregroundColor(.blue)

                Button(intent: TimerIntent(timerId: timerId, action: "reset")) {
                    Image(systemName: "arrow.counterclockwise.circle.fill")
                        .font(.title)
                }
                .buttonStyle(.plain)
                .foregroundColor(.red)
            }
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
    
    private func formatTime(_ time: TimeInterval) -> String {
        let total = Int(max(0, time))
        let minutes = total / 60
        let seconds = total % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

// MARK: - 交互式习惯打卡小组件
@available(iOS 17.0, *)
public struct InteractiveHabitWidget: View {
    public struct Habit: Identifiable {
        public let id: String
        public let name: String
        public let icon: String
        public let color: Color
        public var weekProgress: [Bool]
        
        public init(id: String, name: String, icon: String, color: Color, weekProgress: [Bool]) {
            self.id = id
            self.name = name
            self.icon = icon
            self.color = color
            self.weekProgress = weekProgress
        }
    }
    
    public let habits: [Habit]
    public let todayIndex: Int
    
    public init(habits: [Habit], todayIndex: Int = 0) {
        self.habits = habits
        self.todayIndex = todayIndex
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("习惯打卡")
                .font(.headline)
                .foregroundColor(.primary)
            
            LazyVStack(spacing: 10) {
                ForEach(habits) { habit in
                    HStack(spacing: 12) {
                        Image(systemName: habit.icon)
                            .foregroundColor(habit.color)
                            .font(.title3)
                        
                        Text(habit.name)
                            .font(.subheadline)
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        HStack(spacing: 4) {
                            ForEach(0..<6, id: \.self) { day in
                                Circle()
                                    .fill(day < habit.weekProgress.count && habit.weekProgress[day] ? habit.color : Color.gray.opacity(0.3))
                                    .frame(width: 8, height: 8)
                                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: habit.weekProgress)
                            }
                        }
                        
                        Button(intent: ToggleIntent(itemId: "\(habit.id)_\(todayIndex)", newState: !(todayIndex < habit.weekProgress.count && habit.weekProgress[todayIndex]))) {
                            Image(systemName: (todayIndex < habit.weekProgress.count && habit.weekProgress[todayIndex]) ? "checkmark.circle.fill" : "circle")
                                .foregroundColor((todayIndex < habit.weekProgress.count && habit.weekProgress[todayIndex]) ? habit.color : .gray)
                                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: todayIndex < habit.weekProgress.count && habit.weekProgress[todayIndex])
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - 交互式评分小组件
@available(iOS 17.0, *)
public struct InteractiveRatingWidget: View {
    public let ratingId: String
    public let currentRating: Int
    public let maxRating: Int
    public let title: String
    public let subtitle: String?
    
    public init(ratingId: String, currentRating: Int, maxRating: Int = 5, title: String, subtitle: String? = nil) {
        self.ratingId = ratingId
        self.currentRating = currentRating
        self.maxRating = maxRating
        self.title = title
        self.subtitle = subtitle
    }
    
    public var body: some View {
        VStack(spacing: 8) {
            VStack(spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.primary)
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            HStack(spacing: 6) {
                ForEach(1...maxRating, id: \.self) { star in
                    Button(intent: RatingIntent(ratingId: ratingId, rating: star)) {
                        Image(systemName: star <= currentRating ? "star.fill" : "star")
                            .foregroundColor(star <= currentRating ? .yellow : .gray)
                            .font(.title3)
                            .scaleEffect(star == currentRating ? 1.15 : 1.0)
                            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: currentRating)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - 交互式喝水小组件
@available(iOS 17.0, *)
public struct InteractiveWaterWidget: View {
    public let trackerId: String
    public let currentIntake: Double
    public let dailyGoal: Double
    public let glassSize: Double
    
    public init(trackerId: String, currentIntake: Double, dailyGoal: Double = 2000, glassSize: Double = 250) {
        self.trackerId = trackerId
        self.currentIntake = currentIntake
        self.dailyGoal = dailyGoal
        self.glassSize = glassSize
    }
    
    public var body: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "drop.fill")
                    .foregroundColor(.blue)
                    .font(.title2)
                Text("喝水提醒")
                    .font(.headline)
                    .foregroundColor(.primary)
                Spacer()
            }
            
            ZStack {
                Circle()
                    .stroke(Color.blue.opacity(0.2), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: min(1.0, currentIntake / dailyGoal))
                    .stroke(Color.blue, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: currentIntake)
                
                VStack(spacing: 2) {
                    Text("\(Int(currentIntake))")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.primary)
                    Text("ml / \(Int(dailyGoal))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .frame(width: 80, height: 80)
            
            Button(intent: WaterIntent(trackerId: trackerId, delta: glassSize)) {
                Image(systemName: "plus.circle.fill")
                    .font(.title)
            }
            .buttonStyle(.plain)
            .foregroundColor(.blue)
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}
