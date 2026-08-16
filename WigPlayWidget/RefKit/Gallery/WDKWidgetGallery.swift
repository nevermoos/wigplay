// WDKWidgetGallery.swift
// 迁移自 iOS-Widget-Development-Kit/Sources/WidgetDevelopmentKit/Templates/WidgetGallery.swift
// 组件库中的两个示例小组件视图（加密货币 / 健身）。原文件自包含，无外部依赖。

import SwiftUI

// MARK: - Crypto Widget
struct CryptoWidgetView: View {
    @State private var price = 43250.0
    @State private var change = 2.3
    @State private var isLoading = false
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "bitcoinsign.circle.fill")
                    .font(.title)
                    .foregroundColor(.orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text("BTC/USD")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("$\(price, specifier: "%.0f")")
                        .font(.title2)
                        .fontWeight(.bold)
                }
                Spacer()
            }
            
            HStack {
                Image(systemName: change >= 0 ? "arrow.up.right" : "arrow.down.right")
                    .foregroundColor(change >= 0 ? .green : .red)
                Text("\(abs(change), specifier: "%.1f")%")
                    .font(.caption)
                    .foregroundColor(change >= 0 ? .green : .red)
                Spacer()
            }
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - Fitness Widget
struct FitnessWidgetView: View {
    @State private var steps = 8432
    @State private var goal = 10000
    @State private var isLoading = false
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "figure.walk")
                    .font(.title)
                    .foregroundColor(.green)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Steps")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(steps)")
                        .font(.title2)
                        .fontWeight(.bold)
                }
                Spacer()
            }
            
            ProgressView(value: Double(steps), total: Double(goal))
                .tint(.green)
            
            Text("\(goal - steps) to goal")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}
