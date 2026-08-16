import SwiftUI

/// 对弈页：保留原有的 3 个可交互棋盘游戏（五子棋 / 扑克 / 计算器），点击进入游戏。
struct GamesListView: View {
    @State private var templates: [AnyWidgetTemplate] = TemplateRegistry.shared.allTemplates

    private let columns = [GridItem(.adaptive(minimum: 150, maximum: 200), spacing: 16)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(templates) { template in
                        NavigationLink(destination: GameHostView(kind: template.kind)) {
                            GameCard(template: template)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .navigationTitle("对弈")
        }
    }
}

private struct GameCard: View {
    let template: AnyWidgetTemplate

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            template.boardView(stateData: Data())
                .frame(height: 110)
                .frame(maxWidth: .infinity)
                .clipped()
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))

            Text(template.displayName)
                .font(.headline)
            Text(template.description)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
                .frame(height: 32, alignment: .top)
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.primary.opacity(0.06), lineWidth: 1))
    }
}
