// WDKLockScreenWidgets.swift
// 迁移自 iOS-Widget-Development-Kit/Sources/LockScreen/LockScreenWidgets.swift
// 锁屏小组件视图（circular / rectangular / inline / 电池 / 计时器 / 健身 / 倒计时 / 快捷操作）。
// 原文件为自包含 SwiftUI 视图，无外部依赖。在 WDKWidgetRegistry 中被包装为
// accessoryCircular / accessoryRectangular / accessoryInline 真实 Widget 配置。

import SwiftUI
import WidgetKit

// MARK: - Circular Widgets
@available(iOS 16.0, *)
public struct CircularProgressWidget: View {
    let progress: Double
    let icon: String
    let color: Color
    
    public init(progress: Double, icon: String = "star.fill", color: Color = .blue) {
        self.progress = progress
        self.icon = icon
        self.color = color
    }
    
    public var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.3), lineWidth: 4)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(color, lineWidth: 4)
                .rotationEffect(.degrees(-90))
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
        }
    }
}

@available(iOS 16.0, *)
public struct CircularIconWidget: View {
    let icon: String
    let color: Color
    
    public init(icon: String, color: Color = .blue) {
        self.icon = icon
        self.color = color
    }
    
    public var body: some View {
        Image(systemName: icon)
            .font(.title)
            .foregroundColor(color)
    }
}

@available(iOS 16.0, *)
public struct CircularRingWidget: View {
    let progress: Double
    let color: Color
    
    public init(progress: Double, color: Color = .green) {
        self.progress = progress
        self.color = color
    }
    
    public var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.3), lineWidth: 4)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(color, lineWidth: 4)
                .rotationEffect(.degrees(-90))
        }
    }
}

// MARK: - Rectangular Widgets
@available(iOS 16.0, *)
public struct RectangularTextWidget: View {
    let title: String
    let subtitle: String
    
    public init(title: String, subtitle: String) {
        self.title = title
        self.subtitle = subtitle
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

@available(iOS 16.0, *)
public struct RectangularStatsWidget: View {
    let stats: [(label: String, value: String)]
    
    public init(stats: [(label: String, value: String)]) {
        self.stats = stats
    }
    
    public var body: some View {
        HStack(spacing: 12) {
            ForEach(Array(stats.enumerated()), id: \.offset) { _, stat in
                VStack(alignment: .leading, spacing: 1) {
                    Text(stat.value)
                        .font(.headline)
                        .foregroundColor(.primary)
                    Text(stat.label)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
        }
    }
}

@available(iOS 16.0, *)
public struct RectangularProgressWidget: View {
    let progress: Double
    let label: String
    
    public init(progress: Double, label: String) {
        self.progress = progress
        self.label = label
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            ProgressView(value: progress)
                .tint(.blue)
        }
    }
}

@available(iOS 16.0, *)
public struct RectangularCalendarWidget: View {
    let events: [(title: String, time: String)]
    
    public init(events: [(title: String, time: String)]) {
        self.events = events
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(Array(events.enumerated()), id: \.offset) { _, event in
                HStack {
                    Text(event.time)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(event.title)
                        .font(.caption)
                        .foregroundColor(.primary)
                        .lineLimit(1)
                }
            }
        }
    }
}

@available(iOS 16.0, *)
public struct RectangularWeatherWidget: View {
    let temperature: Int
    let condition: String
    
    public init(temperature: Int, condition: String) {
        self.temperature = temperature
        self.condition = condition
    }
    
    public var body: some View {
        HStack {
            Image(systemName: "cloud.sun.fill")
                .foregroundColor(.yellow)
            Text("\(temperature)°")
                .font(.headline)
                .foregroundColor(.primary)
            Text(condition)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - Inline Widgets
@available(iOS 16.0, *)
public struct InlineTextWidget: View {
    let text: String
    
    public init(text: String) {
        self.text = text
    }
    
    public var body: some View {
        Text(text)
            .font(.caption)
            .foregroundColor(.primary)
    }
}

@available(iOS 16.0, *)
public struct InlineStatsWidget: View {
    let primary: String
    let secondary: String
    
    public init(primary: String, secondary: String) {
        self.primary = primary
        self.secondary = secondary
    }
    
    public var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "bolt.fill")
                .foregroundColor(.yellow)
            Text(primary)
                .font(.caption)
                .fontWeight(.medium)
            Text(secondary)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - Advanced Lock Screen Widgets
@available(iOS 16.0, *)
public struct LockScreenBatteryWidget: View {
    let level: Double
    let family: WidgetFamily
    
    public init(level: Double, family: WidgetFamily = .accessoryCircular) {
        self.level = level
        self.family = family
    }
    
    public var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                Circle()
                    .stroke(Color.green.opacity(0.3), lineWidth: 4)
                Circle()
                    .trim(from: 0, to: level)
                    .stroke(Color.green, lineWidth: 4)
                    .rotationEffect(.degrees(-90))
                Text("\(Int(level * 100))%")
                    .font(.caption2)
            }
        case .accessoryRectangular:
            HStack {
                Image(systemName: "battery.100")
                    .foregroundColor(.green)
                Text("\(Int(level * 100))%")
                    .font(.caption)
            }
        default:
            Text("\(Int(level * 100))%")
                .font(.caption2)
        }
    }
}

@available(iOS 16.0, *)
public struct LockScreenTimerWidget: View {
    let remaining: TimeInterval
    let family: WidgetFamily
    
    public init(remaining: TimeInterval, family: WidgetFamily = .accessoryRectangular) {
        self.remaining = remaining
        self.family = family
    }
    
    public var body: some View {
        let minutes = Int(remaining) / 60
        let seconds = Int(remaining) % 60
        
        switch family {
        case .accessoryCircular:
            Text(String(format: "%d:%02d", minutes, seconds))
                .font(.caption2)
                .fontWeight(.bold)
        default:
            HStack {
                Image(systemName: "timer")
                    .foregroundColor(.orange)
                Text(String(format: "%d:%02d", minutes, seconds))
                    .font(.caption)
                    .fontWeight(.medium)
            }
        }
    }
}

@available(iOS 16.0, *)
public struct LockScreenFitnessWidget: View {
    let steps: Int
    let heartRate: Int
    let family: WidgetFamily
    
    public init(steps: Int, heartRate: Int, family: WidgetFamily = .accessoryRectangular) {
        self.steps = steps
        self.heartRate = heartRate
        self.family = family
    }
    
    public var body: some View {
        switch family {
        case .accessoryCircular:
            VStack {
                Image(systemName: "heart.fill")
                    .foregroundColor(.red)
                    .font(.caption)
                Text("\(heartRate)")
                    .font(.caption2)
                    .fontWeight(.bold)
            }
        default:
            HStack {
                Label("\(steps)", systemImage: "shoeprints.fill")
                Spacer()
                Label("\(heartRate)", systemImage: "heart.fill")
            }
            .font(.caption)
            .foregroundColor(.primary)
        }
    }
}

@available(iOS 16.0, *)
public struct LockScreenCountdownWidget: View {
    let eventName: String
    let targetDate: Date
    let family: WidgetFamily
    
    public init(eventName: String, targetDate: Date, family: WidgetFamily = .accessoryRectangular) {
        self.eventName = eventName
        self.targetDate = targetDate
        self.family = family
    }
    
    public var body: some View {
        let remaining = targetDate.timeIntervalSinceNow
        let days = max(0, Int(remaining) / 86400)
        
        switch family {
        case .accessoryCircular:
            Text("\(days)d")
                .font(.caption)
                .fontWeight(.bold)
        default:
            HStack {
                Image(systemName: "calendar")
                    .foregroundColor(.blue)
                Text("\(eventName): \(days)d")
                    .font(.caption)
            }
        }
    }
}

@available(iOS 16.0, *)
public struct LockScreenQuickActionWidget: View {
    let actions: [(icon: String, color: Color)]
    let family: WidgetFamily
    
    public init(actions: [(icon: String, color: Color)], family: WidgetFamily = .accessoryCircular) {
        self.actions = actions
        self.family = family
    }
    
    public var body: some View {
        switch family {
        case .accessoryCircular:
            Image(systemName: actions.first?.icon ?? "star.fill")
                .font(.title3)
                .foregroundColor(actions.first?.color ?? .blue)
        default:
            HStack(spacing: 8) {
                ForEach(Array(actions.enumerated()), id: \.offset) { _, action in
                    Image(systemName: action.icon)
                        .foregroundColor(action.color)
                }
            }
        }
    }
}
