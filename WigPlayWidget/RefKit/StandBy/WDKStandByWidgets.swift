// WDKStandByWidgets.swift
// 迁移自 iOS-Widget-Development-Kit/Sources/StandBy/StandByWidgets.swift
// StandBy（充电架）小组件视图：时钟 / 照片 / 天气 / 日历 / 健身 / 音乐 / 倒计时，
// 以及 StandByConfiguration 与 StandByOptimized 修饰符。原文件自包含，无外部依赖。

import SwiftUI

// MARK: - StandBy Clock Widget
@available(iOS 16.0, *)
public struct StandByClockWidget: View {
    let date: Date
    
    public init(date: Date = Date()) {
        self.date = date
    }
    
    public var body: some View {
        VStack(spacing: 4) {
            Text(date, style: .time)
                .font(.system(size: 64, weight: .thin, design: .rounded))
                .foregroundColor(.white)
            Text(date, style: .date)
                .font(.caption)
                .foregroundColor(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

// MARK: - StandBy Photo Widget
@available(iOS 16.0, *)
public struct StandByPhotoWidget: View {
    let imageName: String
    
    public init(imageName: String = "photo") {
        self.imageName = imageName
    }
    
    public var body: some View {
        Image(systemName: imageName)
            .resizable()
            .aspectRatio(contentMode: .fill)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .background(Color.black)
    }
}

// MARK: - StandBy Weather Widget
@available(iOS 16.0, *)
public struct StandByWeatherWidget: View {
    let temperature: Int
    let condition: String
    let location: String
    
    public init(temperature: Int, condition: String, location: String) {
        self.temperature = temperature
        self.condition = condition
        self.location = location
    }
    
    public var body: some View {
        VStack(spacing: 8) {
            Image(systemName: condition.contains("sun") ? "sun.max.fill" : "cloud.fill")
                .font(.system(size: 48))
                .foregroundColor(.yellow)
            Text("\(temperature)°")
                .font(.system(size: 56, weight: .thin))
                .foregroundColor(.white)
            Text(location)
                .font(.caption)
                .foregroundColor(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

// MARK: - StandBy Calendar Widget
@available(iOS 16.0, *)
public struct StandByCalendarWidget: View {
    let events: [(title: String, time: Date)]
    
    public init(events: [(title: String, time: Date)]) {
        self.events = events
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today")
                .font(.headline)
                .foregroundColor(.white)
            
            ForEach(Array(events.enumerated()), id: \.offset) { _, event in
                HStack {
                    Text(event.time, style: .time)
                        .font(.caption)
                        .foregroundColor(.yellow)
                    Text(event.title)
                        .font(.subheadline)
                        .foregroundColor(.white)
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding()
        .background(Color.black)
    }
}

// MARK: - StandBy Fitness Widget
@available(iOS 16.0, *)
public struct StandByFitnessWidget: View {
    let steps: Int
    let goal: Int
    let calories: Int
    
    public init(steps: Int, goal: Int, calories: Int) {
        self.steps = steps
        self.goal = goal
        self.calories = calories
    }
    
    public var body: some View {
        VStack(spacing: 16) {
            ProgressRing(progress: Double(steps) / Double(goal), color: .green)
                .frame(width: 120, height: 120)
            Text("\(steps) / \(goal) steps")
                .font(.caption)
                .foregroundColor(.white)
            Text("\(calories) cal")
                .font(.caption)
                .foregroundColor(.orange)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

private struct ProgressRing: View {
    let progress: Double
    let color: Color
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.3), lineWidth: 12)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(color, lineWidth: 12)
                .rotationEffect(.degrees(-90))
        }
    }
}

// MARK: - StandBy Music Widget
@available(iOS 16.0, *)
public struct StandByMusicWidget: View {
    let trackName: String
    let artist: String
    let isPlaying: Bool
    
    public init(trackName: String, artist: String, isPlaying: Bool = false) {
        self.trackName = trackName
        self.artist = artist
        self.isPlaying = isPlaying
    }
    
    public var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "music.note")
                .font(.system(size: 48))
                .foregroundColor(.pink)
            Text(trackName)
                .font(.headline)
                .foregroundColor(.white)
            Text(artist)
                .font(.caption)
                .foregroundColor(.white.opacity(0.7))
            Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                .font(.title)
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

// MARK: - StandBy Countdown Widget
@available(iOS 16.0, *)
public struct StandByCountdownWidget: View {
    let title: String
    let targetDate: Date
    
    public init(title: String, targetDate: Date) {
        self.title = title
        self.targetDate = targetDate
    }
    
    public var body: some View {
        let remaining = max(0, targetDate.timeIntervalSinceNow)
        let days = Int(remaining) / 86400
        let hours = (Int(remaining) % 86400) / 3600
        
        VStack(spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.white)
            Text("\(days)d \(hours)h")
                .font(.system(size: 48, weight: .thin, design: .rounded))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

// MARK: - StandBy Configuration
@available(iOS 16.0, *)
public struct StandByConfiguration {
    public var isNightMode: Bool
    public var showSeconds: Bool
    public var backgroundColor: Color
    
    public init(isNightMode: Bool = true, showSeconds: Bool = false, backgroundColor: Color = .black) {
        self.isNightMode = isNightMode
        self.showSeconds = showSeconds
        self.backgroundColor = backgroundColor
    }
    
    public static let `default` = StandByConfiguration()
}

// MARK: - StandBy Optimized Modifier
@available(iOS 16.0, *)
public struct StandByOptimizedModifier: ViewModifier {
    let configuration: StandByConfiguration
    
    public init(configuration: StandByConfiguration = .default) {
        self.configuration = configuration
    }
    
    public func body(content: Content) -> some View {
        content
            .preferredColorScheme(configuration.isNightMode ? .dark : .light)
            .background(configuration.backgroundColor)
    }
}

@available(iOS 16.0, *)
public extension View {
    func standByOptimized(_ configuration: StandByConfiguration = .default) -> some View {
        modifier(StandByOptimizedModifier(configuration: configuration))
    }
}
