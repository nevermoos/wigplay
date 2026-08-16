// WDKTemplateWidgets.swift
// 迁移自 iOS-Widget-Development-Kit 的以下源（统一到 RefKit/Widgets）：
//   - Sources/Widgets/WidgetContentView.swift（10 类小组件的内容视图 + 子视图）
//   - Sources/Widgets/WidgetViews.swift（底部的数据模型 WeatherData…TravelData）
//
// 说明：参考工程的 WeatherWidgetView/CalendarWidgetView… 等“加载器”视图使用
// @State + onAppear 模拟异步加载，在 WidgetKit 实际渲染时会长期停留在 Loading 态，
// 无法作为真正可用的小组件。因此此处仅迁移“内容视图 + 数据模型”（即真实 UI 与数据），
// 并在 WDKWidgetRegistry / WigPlayWidgetBundle 中用静态示例数据将其包装为可用的
// Widget 配置。配置模型改用 WDKWidgetCustomization（见 WDKConfiguration.swift）。

import SwiftUI

// MARK: - 数据模型（与参考工程 WidgetViews.swift 完全一致）
public struct WeatherData {
    public let temperature: Int
    public let condition: String
    public let humidity: Int
    public let windSpeed: Int
}

public struct CalendarEvent {
    public let title: String
    public let time: String
    public let location: String
}

public struct FitnessData {
    public let steps: Int
    public let calories: Int
    public let activeMinutes: Int
    public let workouts: Int
}

public struct NewsItem {
    public let title: String
    public let summary: String
    public let category: String
}

public struct SocialUpdate {
    public let platform: String
    public let content: String
    public let likes: Int
}

public struct ProductivityData {
    public let tasksCompleted: Int
    public let tasksRemaining: Int
    public let focusTime: Int
    public let productivityScore: Int
}

public struct EntertainmentItem {
    public let title: String
    public let type: String
    public let rating: Double
}

public struct FinanceData {
    public let portfolioValue: Double
    public let dailyChange: Double
    public let topStock: String
    public let marketTrend: String
}

public struct HealthData {
    public let heartRate: Int
    public let sleepHours: Double
    public let waterIntake: Int
    public let mood: String
}

public struct TravelData {
    public let destination: String
    public let departureTime: String
    public let flightNumber: String
    public let weather: String
}

// MARK: - 示例数据（用于包装为可用 Widget 配置）
extension WeatherData {
    public static let sample = WeatherData(temperature: 22, condition: "sunny", humidity: 65, windSpeed: 12)
}
extension CalendarEvent {
    public static let sample: [CalendarEvent] = [
        CalendarEvent(title: "团队站会", time: "9:00 AM", location: "会议室 A"),
        CalendarEvent(title: "与 Sam 午餐", time: "12:30 PM", location: "咖啡厅"),
        CalendarEvent(title: "项目评审", time: "3:00 PM", location: "Zoom")
    ]
}
extension FitnessData {
    public static let sample = FitnessData(steps: 8432, calories: 420, activeMinutes: 45, workouts: 1)
}
extension NewsItem {
    public static let sample: [NewsItem] = [
        NewsItem(title: "全新 iPhone 发布", summary: "...", category: "科技"),
        NewsItem(title: "市场大涨", summary: "...", category: "财经")
    ]
}
extension SocialUpdate {
    public static let sample: [SocialUpdate] = [
        SocialUpdate(platform: "Twitter", content: "来看看这个全新的组件库！", likes: 128),
        SocialUpdate(platform: "Instagram", content: "今天日落真美", likes: 45)
    ]
}
extension ProductivityData {
    public static let sample = ProductivityData(tasksCompleted: 7, tasksRemaining: 3, focusTime: 120, productivityScore: 85)
}
extension EntertainmentItem {
    public static let sample: [EntertainmentItem] = [
        EntertainmentItem(title: "黑客帝国", type: "电影", rating: 4.8),
        EntertainmentItem(title: "怪奇物语", type: "剧集", rating: 4.5)
    ]
}
extension FinanceData {
    public static let sample = FinanceData(portfolioValue: 125000, dailyChange: 1250, topStock: "AAPL", marketTrend: "看涨")
}
extension HealthData {
    public static let sample = HealthData(heartRate: 72, sleepHours: 7.5, waterIntake: 8, mood: "不错")
}
extension TravelData {
    public static let sample = TravelData(destination: "巴黎", departureTime: "10:30 AM", flightNumber: "AF123", weather: "晴")
}

// MARK: - Weather Content View
@available(iOS 16.0, *)
public struct WeatherContentView: View {
    let weatherData: WeatherData
    let customization: WDKWidgetCustomization

    public init(weatherData: WeatherData, customization: WDKWidgetCustomization) {
        self.weatherData = weatherData
        self.customization = customization
    }

    public var body: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading) {
                    Text("\(weatherData.temperature)°")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(customization.textColor)

                    Text(weatherData.condition.capitalized)
                        .font(.caption)
                        .foregroundColor(customization.textColor.opacity(0.8))
                }

                Spacer()

                Image(systemName: weatherIcon)
                    .font(.title2)
                    .foregroundColor(customization.accentColor)
            }

            HStack {
                WeatherDetailView(title: "湿度", value: "\(weatherData.humidity)%")
                Spacer()
                WeatherDetailView(title: "风速", value: "\(weatherData.windSpeed) km/h")
            }
        }
        .padding(customization.padding)
        .containerBackground(customization.backgroundColor, for: .widget)
        .cornerRadius(customization.cornerRadius)
    }

    private var weatherIcon: String {
        switch weatherData.condition.lowercased() {
        case "sunny": return "sun.max.fill"
        case "cloudy": return "cloud.fill"
        case "rainy": return "cloud.rain.fill"
        case "snowy": return "cloud.snow.fill"
        default: return "cloud.fill"
        }
    }
}

@available(iOS 16.0, *)
public struct WeatherDetailView: View {
    let title: String
    let value: String

    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
            Text(value)
                .font(.caption)
                .fontWeight(.medium)
        }
    }
}

// MARK: - Calendar Content View
@available(iOS 16.0, *)
public struct CalendarContentView: View {
    let events: [CalendarEvent]
    let customization: WDKWidgetCustomization

    public init(events: [CalendarEvent], customization: WDKWidgetCustomization) {
        self.events = events
        self.customization = customization
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "calendar")
                    .foregroundColor(customization.accentColor)
                Text("今日日程")
                    .font(.headline)
                    .foregroundColor(customization.textColor)
                Spacer()
            }

            ForEach(events.prefix(3), id: \.title) { event in
                CalendarEventRow(event: event, customization: customization)
            }
        }
        .padding(customization.padding)
        .containerBackground(customization.backgroundColor, for: .widget)
        .cornerRadius(customization.cornerRadius)
    }
}

@available(iOS 16.0, *)
public struct CalendarEventRow: View {
    let event: CalendarEvent
    let customization: WDKWidgetCustomization

    public var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(customization.textColor)
                    .lineLimit(1)

                Text(event.time)
                    .font(.caption2)
                    .foregroundColor(customization.textColor.opacity(0.7))
            }

            Spacer()

            Text(event.location)
                .font(.caption2)
                .foregroundColor(customization.accentColor)
                .lineLimit(1)
        }
    }
}

// MARK: - Fitness Content View
@available(iOS 16.0, *)
public struct FitnessContentView: View {
    let fitnessData: FitnessData
    let customization: WDKWidgetCustomization

    public init(fitnessData: FitnessData, customization: WDKWidgetCustomization) {
        self.fitnessData = fitnessData
        self.customization = customization
    }

    public var body: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading) {
                    Text("\(fitnessData.steps)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(customization.textColor)
                    Text("步数")
                        .font(.caption)
                        .foregroundColor(customization.textColor.opacity(0.8))
                }

                Spacer()

                VStack(alignment: .trailing) {
                    Text("\(fitnessData.calories)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(customization.accentColor)
                    Text("卡路里")
                        .font(.caption)
                        .foregroundColor(customization.accentColor.opacity(0.8))
                }
            }

            HStack {
                FitnessMetricView(title: "活动", value: "\(fitnessData.activeMinutes)m")
                Spacer()
                FitnessMetricView(title: "训练", value: "\(fitnessData.workouts)")
            }
        }
        .padding(customization.padding)
        .containerBackground(customization.backgroundColor, for: .widget)
        .cornerRadius(customization.cornerRadius)
    }
}

@available(iOS 16.0, *)
public struct FitnessMetricView: View {
    let title: String
    let value: String

    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
            Text(value)
                .font(.caption)
                .fontWeight(.medium)
        }
    }
}

// MARK: - News Content View
@available(iOS 16.0, *)
public struct NewsContentView: View {
    let newsItems: [NewsItem]
    let customization: WDKWidgetCustomization

    public init(newsItems: [NewsItem], customization: WDKWidgetCustomization) {
        self.newsItems = newsItems
        self.customization = customization
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "newspaper")
                    .foregroundColor(customization.accentColor)
                Text("最新资讯")
                    .font(.headline)
                    .foregroundColor(customization.textColor)
                Spacer()
            }

            ForEach(newsItems.prefix(2), id: \.title) { item in
                NewsItemRow(item: item, customization: customization)
            }
        }
        .padding(customization.padding)
        .containerBackground(customization.backgroundColor, for: .widget)
        .cornerRadius(customization.cornerRadius)
    }
}

@available(iOS 16.0, *)
public struct NewsItemRow: View {
    let item: NewsItem
    let customization: WDKWidgetCustomization

    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(item.title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(customization.textColor)
                .lineLimit(2)

            HStack {
                Text(item.category)
                    .font(.caption2)
                    .foregroundColor(customization.accentColor)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(customization.accentColor.opacity(0.1))
                    .cornerRadius(4)

                Spacer()
            }
        }
    }
}

// MARK: - Social Content View
@available(iOS 16.0, *)
public struct SocialContentView: View {
    let socialUpdates: [SocialUpdate]
    let customization: WDKWidgetCustomization

    public init(socialUpdates: [SocialUpdate], customization: WDKWidgetCustomization) {
        self.socialUpdates = socialUpdates
        self.customization = customization
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "bubble.left.and.bubble.right")
                    .foregroundColor(customization.accentColor)
                Text("社交动态")
                    .font(.headline)
                    .foregroundColor(customization.textColor)
                Spacer()
            }

            ForEach(socialUpdates.prefix(2), id: \.content) { update in
                SocialUpdateRow(update: update, customization: customization)
            }
        }
        .padding(customization.padding)
        .containerBackground(customization.backgroundColor, for: .widget)
        .cornerRadius(customization.cornerRadius)
    }
}

@available(iOS 16.0, *)
public struct SocialUpdateRow: View {
    let update: SocialUpdate
    let customization: WDKWidgetCustomization

    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(update.platform)
                    .font(.caption2)
                    .foregroundColor(customization.accentColor)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(customization.accentColor.opacity(0.1))
                    .cornerRadius(4)

                Spacer()

                Text("\(update.likes) 赞")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Text(update.content)
                .font(.caption)
                .foregroundColor(customization.textColor)
                .lineLimit(2)
        }
    }
}

// MARK: - Productivity Content View
@available(iOS 16.0, *)
public struct ProductivityContentView: View {
    let productivityData: ProductivityData
    let customization: WDKWidgetCustomization

    public init(productivityData: ProductivityData, customization: WDKWidgetCustomization) {
        self.productivityData = productivityData
        self.customization = customization
    }

    public var body: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading) {
                    Text("\(productivityData.tasksCompleted)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(customization.textColor)
                    Text("已完成")
                        .font(.caption)
                        .foregroundColor(customization.textColor.opacity(0.8))
                }

                Spacer()

                VStack(alignment: .trailing) {
                    Text("\(productivityData.productivityScore)%")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(customization.accentColor)
                    Text("效率分")
                        .font(.caption)
                        .foregroundColor(customization.accentColor.opacity(0.8))
                }
            }

            HStack {
                ProductivityMetricView(title: "剩余", value: "\(productivityData.tasksRemaining)")
                Spacer()
                ProductivityMetricView(title: "专注", value: "\(productivityData.focusTime)m")
            }
        }
        .padding(customization.padding)
        .containerBackground(customization.backgroundColor, for: .widget)
        .cornerRadius(customization.cornerRadius)
    }
}

@available(iOS 16.0, *)
public struct ProductivityMetricView: View {
    let title: String
    let value: String

    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
            Text(value)
                .font(.caption)
                .fontWeight(.medium)
        }
    }
}

// MARK: - Entertainment Content View
@available(iOS 16.0, *)
public struct EntertainmentContentView: View {
    let entertainmentItems: [EntertainmentItem]
    let customization: WDKWidgetCustomization

    public init(entertainmentItems: [EntertainmentItem], customization: WDKWidgetCustomization) {
        self.entertainmentItems = entertainmentItems
        self.customization = customization
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "play.circle")
                    .foregroundColor(customization.accentColor)
                Text("娱乐")
                    .font(.headline)
                    .foregroundColor(customization.textColor)
                Spacer()
            }

            ForEach(entertainmentItems.prefix(2), id: \.title) { item in
                EntertainmentItemRow(item: item, customization: customization)
            }
        }
        .padding(customization.padding)
        .containerBackground(customization.backgroundColor, for: .widget)
        .cornerRadius(customization.cornerRadius)
    }
}

@available(iOS 16.0, *)
public struct EntertainmentItemRow: View {
    let item: EntertainmentItem
    let customization: WDKWidgetCustomization

    public var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(customization.textColor)
                    .lineLimit(1)

                Text(item.type)
                    .font(.caption2)
                    .foregroundColor(customization.textColor.opacity(0.7))
            }

            Spacer()

            HStack(spacing: 2) {
                Image(systemName: "star.fill")
                    .font(.caption2)
                    .foregroundColor(.yellow)
                Text(String(format: "%.1f", item.rating))
                    .font(.caption2)
                    .foregroundColor(customization.accentColor)
            }
        }
    }
}

// MARK: - Finance Content View
@available(iOS 16.0, *)
public struct FinanceContentView: View {
    let financeData: FinanceData
    let customization: WDKWidgetCustomization

    public init(financeData: FinanceData, customization: WDKWidgetCustomization) {
        self.financeData = financeData
        self.customization = customization
    }

    public var body: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading) {
                    Text("$\(Int(financeData.portfolioValue))")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(customization.textColor)
                    Text("投资组合")
                        .font(.caption)
                        .foregroundColor(customization.textColor.opacity(0.8))
                }

                Spacer()

                VStack(alignment: .trailing) {
                    Text("$\(Int(financeData.dailyChange))")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(financeData.dailyChange >= 0 ? .green : .red)
                    Text("今日")
                        .font(.caption)
                        .foregroundColor(customization.textColor.opacity(0.8))
                }
            }

            HStack {
                FinanceMetricView(title: "热门股", value: financeData.topStock)
                Spacer()
                FinanceMetricView(title: "趋势", value: financeData.marketTrend)
            }
        }
        .padding(customization.padding)
        .containerBackground(customization.backgroundColor, for: .widget)
        .cornerRadius(customization.cornerRadius)
    }
}

@available(iOS 16.0, *)
public struct FinanceMetricView: View {
    let title: String
    let value: String

    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
            Text(value)
                .font(.caption)
                .fontWeight(.medium)
        }
    }
}

// MARK: - Health Content View
@available(iOS 16.0, *)
public struct HealthContentView: View {
    let healthData: HealthData
    let customization: WDKWidgetCustomization

    public init(healthData: HealthData, customization: WDKWidgetCustomization) {
        self.healthData = healthData
        self.customization = customization
    }

    public var body: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading) {
                    Text("\(healthData.heartRate)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(customization.textColor)
                    Text("BPM")
                        .font(.caption)
                        .foregroundColor(customization.textColor.opacity(0.8))
                }

                Spacer()

                VStack(alignment: .trailing) {
                    Text("\(healthData.sleepHours, specifier: "%.1f")h")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(customization.accentColor)
                    Text("睡眠")
                        .font(.caption)
                        .foregroundColor(customization.accentColor.opacity(0.8))
                }
            }

            HStack {
                HealthMetricView(title: "饮水", value: "\(healthData.waterIntake) 杯")
                Spacer()
                HealthMetricView(title: "心情", value: healthData.mood)
            }
        }
        .padding(customization.padding)
        .containerBackground(customization.backgroundColor, for: .widget)
        .cornerRadius(customization.cornerRadius)
    }
}

@available(iOS 16.0, *)
public struct HealthMetricView: View {
    let title: String
    let value: String

    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
            Text(value)
                .font(.caption)
                .fontWeight(.medium)
        }
    }
}

// MARK: - Travel Content View
@available(iOS 16.0, *)
public struct TravelContentView: View {
    let travelData: TravelData
    let customization: WDKWidgetCustomization

    public init(travelData: TravelData, customization: WDKWidgetCustomization) {
        self.travelData = travelData
        self.customization = customization
    }

    public var body: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading) {
                    Text(travelData.destination)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(customization.textColor)
                    Text("目的地")
                        .font(.caption)
                        .foregroundColor(customization.textColor.opacity(0.8))
                }

                Spacer()

                VStack(alignment: .trailing) {
                    Text(travelData.departureTime)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(customization.accentColor)
                    Text("出发")
                        .font(.caption)
                        .foregroundColor(customization.accentColor.opacity(0.8))
                }
            }

            HStack {
                TravelMetricView(title: "航班", value: travelData.flightNumber)
                Spacer()
                TravelMetricView(title: "天气", value: travelData.weather)
            }
        }
        .padding(customization.padding)
        .containerBackground(customization.backgroundColor, for: .widget)
        .cornerRadius(customization.cornerRadius)
    }
}

@available(iOS 16.0, *)
public struct TravelMetricView: View {
    let title: String
    let value: String

    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
            Text(value)
                .font(.caption)
                .fontWeight(.medium)
        }
    }
}
