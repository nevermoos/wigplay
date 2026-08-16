// WDKWidgetRegistry.swift
// 交互式组件库（RefKit）的通用 Widget 包装器与样例数据。
// 该文件只定义“可复用的注册基础设施”，真正的全部小组件注册集中在
// WigPlayWidgetBundle.swift 的 WidgetBundle 中，便于一处查看/管理。

import SwiftUI
import WidgetKit

// MARK: - 通用静态时间线（所有 RefKit 静态小组件共用）
struct WDKTimelineEntry: TimelineEntry {
    let date: Date
}

struct WDKTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> WDKTimelineEntry {
        WDKTimelineEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (WDKTimelineEntry) -> Void) {
        completion(WDKTimelineEntry(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WDKTimelineEntry>) -> Void) {
        completion(Timeline(entries: [WDKTimelineEntry(date: Date())], policy: .atEnd))
    }
}

/// 通用静态 Widget 包装器：用一行即可把任意 SwiftUI 视图注册为小组件。
///
/// 注意：此处使用 `() -> AnyView` 而非泛型 `WDKWidget<Content: View>`。
/// 原因是 `Widget` 协议的 `Body` 关联类型在「泛型 Content + `@WidgetBuilder` + `some WidgetConfiguration`」
/// 组合下无法被正确推断（编译器会退化成要求 `init()` 而报「does not conform to protocol 'Widget'」）。
/// 通过把内容擦除为 `AnyView`，`Body` 变为完全具体的类型，即可正常遵循 `Widget`。
@available(iOS 16.0, *)
struct WDKWidget: Widget {
    // 注意：Widget 协议要求类型可被默认初始化（`init()`）。
    // 这里给所有存储属性提供默认值，从而生成隐式 `init()` 以满足协议；
    // 同时 Swift 仍会生成带默认参数的成员初始化器，供 WidgetBundle 中按名传参使用。
    var kind: String = ""
    var displayName: String = ""
    var description: String = ""
    var supportedFamilies: [WidgetFamily] = []
    var content: () -> AnyView = { AnyView(EmptyView()) }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WDKTimelineProvider()) { _ in
            content()
        }
        .configurationDisplayName(displayName)
        .description(description)
        .supportedFamilies(supportedFamilies)
    }
}

// MARK: - 锁屏族感知包装视图（部分锁屏视图需要 widgetFamily 参数）
@available(iOS 16.0, *)
struct WDKLockBatteryView: View {
    @Environment(\.widgetFamily) private var family
    var body: some View { LockScreenBatteryWidget(level: 0.78, family: family) }
}

@available(iOS 16.0, *)
struct WDKLockTimerView: View {
    @Environment(\.widgetFamily) private var family
    var body: some View { LockScreenTimerWidget(remaining: 125, family: family) }
}

@available(iOS 16.0, *)
struct WDKLockFitnessView: View {
    @Environment(\.widgetFamily) private var family
    var body: some View { LockScreenFitnessWidget(steps: 8432, heartRate: 72, family: family) }
}

@available(iOS 16.0, *)
struct WDKLockCountdownView: View {
    @Environment(\.widgetFamily) private var family
    var body: some View { LockScreenCountdownWidget(eventName: "假期", targetDate: Date().addingTimeInterval(86400 * 12), family: family) }
}

@available(iOS 16.0, *)
struct WDKLockQuickActionView: View {
    @Environment(\.widgetFamily) private var family
    var body: some View {
        LockScreenQuickActionWidget(actions: [
            (icon: "message.fill", color: .blue),
            (icon: "phone.fill", color: .green),
            (icon: "camera.fill", color: .orange)
        ], family: family)
    }
}

// MARK: - 图表样例数据
enum WDKSampleData {
    static func bar() -> [ChartDataPoint] {
        [ChartDataPoint(label: "一", value: 8), ChartDataPoint(label: "二", value: 12),
         ChartDataPoint(label: "三", value: 6), ChartDataPoint(label: "四", value: 15),
         ChartDataPoint(label: "五", value: 9)]
    }

    static func timeSeries(base: Double = 10) -> [TimeSeriesDataPoint] {
        let now = Date()
        return (0..<6).map { i in
            TimeSeriesDataPoint(timestamp: now.addingTimeInterval(TimeInterval(i) * 3600), value: base + Double(i) * 2)
        }
    }

    static func pie() -> [ChartDataPoint] {
        [ChartDataPoint(label: "工作", value: 40), ChartDataPoint(label: "学习", value: 30),
         ChartDataPoint(label: "娱乐", value: 20), ChartDataPoint(label: "其他", value: 10)]
    }

    static func multiLine() -> [(name: String, data: [TimeSeriesDataPoint], color: Color)] {
        [("访问量", timeSeries(base: 5), .blue), ("转化", timeSeries(base: 2), .green)]
    }

    static func stats() -> [(label: String, value: String, trend: Double)] {
        [("DAU", "12.3k", 5.2), ("留存", "48%", -1.1), ("ARPU", "¥32", 3.4)]
    }

    static func horizontal() -> [ChartDataPoint] {
        [ChartDataPoint(label: "iOS", value: 70), ChartDataPoint(label: "Android", value: 50),
         ChartDataPoint(label: "Web", value: 30)]
    }

    static func weekly() -> [Double] {
        [0.8, 0.5, 0.9, 0.3, 0.7, 1.0, 0.6]
    }
}
