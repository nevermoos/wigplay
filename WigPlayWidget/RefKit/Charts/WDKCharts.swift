// WDKCharts.swift
// 迁移自 iOS-Widget-Development-Kit/Sources/Charts/WidgetCharts.swift
// 9 个图表小组件视图（柱/折线/迷你图/饼/进度环/多线/统计/横向柱/活动）。
// 原文件为自包含 SwiftUI 视图，无外部依赖，仅将源文件名统一到 RefKit 目录。
// 这些视图在 WDKWidgetRegistry 中被包装为真实 Widget 配置以便上屏。

import SwiftUI
import Charts

// MARK: - Data Models
public struct ChartDataPoint: Identifiable {
    public let id = UUID()
    public let label: String
    public let value: Double
    
    public init(label: String, value: Double) {
        self.label = label
        self.value = value
    }
}

public struct TimeSeriesDataPoint: Identifiable {
    public let id = UUID()
    public let timestamp: Date
    public let value: Double
    
    public init(timestamp: Date, value: Double) {
        self.timestamp = timestamp
        self.value = value
    }
}

// MARK: - Bar Chart
@available(iOS 16.0, *)
public struct WidgetBarChart: View {
    let data: [ChartDataPoint]
    let title: String
    let color: Color
    
    public init(data: [ChartDataPoint], title: String = "Bar Chart", color: Color = .blue) {
        self.data = data
        self.title = title
        self.color = color
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            
            Chart(data) { point in
                BarMark(
                    x: .value("Label", point.label),
                    y: .value("Value", point.value)
                )
                .foregroundStyle(color)
                .cornerRadius(4)
            }
            .frame(height: 100)
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - Line Chart
@available(iOS 16.0, *)
public struct WidgetLineChart: View {
    let data: [TimeSeriesDataPoint]
    let title: String
    let color: Color
    
    public init(data: [TimeSeriesDataPoint], title: String = "Line Chart", color: Color = .green) {
        self.data = data
        self.title = title
        self.color = color
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            
            Chart(data) { point in
                LineMark(
                    x: .value("Time", point.timestamp),
                    y: .value("Value", point.value)
                )
                .foregroundStyle(color)
                .interpolationMethod(.catmullRom)
            }
            .frame(height: 100)
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - Sparkline
@available(iOS 16.0, *)
public struct WidgetSparkline: View {
    let data: [Double]
    let color: Color
    
    public init(data: [Double], color: Color = .orange) {
        self.data = data
        self.color = color
    }
    
    public var body: some View {
        Chart(Array(data.enumerated()), id: \.offset) { index, value in
            LineMark(
                x: .value("Index", index),
                y: .value("Value", value)
            )
            .foregroundStyle(color)
        }
        .chartYAxis(.hidden)
        .chartXAxis(.hidden)
        .frame(height: 40)
        .padding(.horizontal)
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - Pie Chart
@available(iOS 16.0, *)
public struct WidgetPieChart: View {
    let data: [ChartDataPoint]
    let title: String
    
    public init(data: [ChartDataPoint], title: String = "Pie Chart") {
        self.data = data
        self.title = title
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            
            Chart(data) { point in
                SectorMark(
                    angle: .value("Value", point.value),
                    innerRadius: .ratio(0.5)
                )
                .foregroundStyle(by: .value("Label", point.label))
            }
            .frame(height: 100)
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - Progress Ring
@available(iOS 16.0, *)
public struct WidgetProgressRing: View {
    let progress: Double
    let title: String
    let color: Color
    
    public init(progress: Double, title: String = "Progress", color: Color = .blue) {
        self.progress = progress
        self.title = title
        self.color = color
    }
    
    public var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(color.opacity(0.2), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(color, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut, value: progress)
                
                Text("\(Int(progress * 100))%")
                    .font(.headline)
                    .foregroundColor(.primary)
            }
            .frame(width: 80, height: 80)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - Multi-line Chart
@available(iOS 16.0, *)
public struct WidgetMultiLineChart: View {
    let series: [(name: String, data: [TimeSeriesDataPoint], color: Color)]
    let title: String
    
    public init(series: [(name: String, data: [TimeSeriesDataPoint], color: Color)], title: String = "Multi-line Chart") {
        self.series = series
        self.title = title
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            
            Chart {
                ForEach(Array(series.enumerated()), id: \.offset) { _, s in
                    ForEach(s.data) { point in
                        LineMark(
                            x: .value("Time", point.timestamp),
                            y: .value("Value", point.value)
                        )
                        .foregroundStyle(s.color)
                        .interpolationMethod(.catmullRom)
                    }
                }
            }
            .frame(height: 100)
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - Stats Chart
@available(iOS 16.0, *)
public struct WidgetStatsChart: View {
    let stats: [(label: String, value: String, trend: Double)]
    let title: String
    
    public init(stats: [(label: String, value: String, trend: Double)], title: String = "Stats") {
        self.stats = stats
        self.title = title
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            
            ForEach(Array(stats.enumerated()), id: \.offset) { _, stat in
                HStack {
                    Text(stat.label)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(stat.value)
                        .font(.caption)
                        .fontWeight(.medium)
                    Image(systemName: stat.trend >= 0 ? "arrow.up.right" : "arrow.down.right")
                        .font(.caption2)
                        .foregroundColor(stat.trend >= 0 ? .green : .red)
                }
            }
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - Horizontal Bar Chart
@available(iOS 16.0, *)
public struct WidgetHorizontalBarChart: View {
    let data: [ChartDataPoint]
    let title: String
    
    public init(data: [ChartDataPoint], title: String = "Horizontal Bar") {
        self.data = data
        self.title = title
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            
            ForEach(data) { point in
                HStack {
                    Text(point.label)
                        .font(.caption2)
                        .frame(width: 50, alignment: .leading)
                    GeometryReader { geometry in
                        Rectangle()
                            .fill(Color.blue)
                            .frame(width: geometry.size.width * CGFloat(point.value / (data.map { $0.value }.max() ?? 1)))
                            .frame(height: 8)
                            .cornerRadius(4)
                    }
                }
            }
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - Activity Chart
@available(iOS 16.0, *)
public struct WidgetActivityChart: View {
    let weeklyData: [Double]
    let title: String
    
    public init(weeklyData: [Double], title: String = "Activity") {
        self.weeklyData = weeklyData
        self.title = title
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            
            HStack(spacing: 4) {
                ForEach(Array(weeklyData.enumerated()), id: \.offset) { index, value in
                    VStack(spacing: 2) {
                        Rectangle()
                            .fill(value > 0.7 ? Color.green : value > 0.4 ? Color.yellow : Color.red)
                            .frame(height: CGFloat(value * 60))
                            .cornerRadius(2)
                        Text(["M", "T", "W", "T", "F", "S", "S"][index])
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .frame(height: 80)
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}
