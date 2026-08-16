import SwiftUI
import WidgetKit

/// 首页组件库：展示已迁移的全部小组件，支持搜索、分类筛选与点击查看详情。
struct ComponentLibraryView: View {
    @State private var searchText: String = ""
    @State private var selectedCategory: WidgetCategory? = nil

    private var categories: [WidgetCategory?] {
        [nil] + WidgetCategory.allCases.map { Optional($0) }
    }

    private var filtered: [CatalogWidget] {
        WidgetCatalog.all.filter { widget in
            let matchCategory = selectedCategory == nil || widget.category == selectedCategory
            if searchText.isEmpty { return matchCategory }
            let q = searchText.lowercased()
            return matchCategory &&
                (widget.name.lowercased().contains(q) ||
                 widget.description.lowercased().contains(q) ||
                 widget.category.displayName.lowercased().contains(q))
        }
    }

    private let columns = [GridItem(.adaptive(minimum: 160, maximum: 220), spacing: 16)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // 概览
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("全部组件 · 共 \(WidgetCatalog.all.count) 个")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Text("游戏、交互与非游戏组件统一在此浏览与预览")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16)

                    // 分类筛选
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(categories, id: \.self) { category in
                                CategoryChip(
                                    title: category?.displayName ?? "全部",
                                    systemImage: category?.systemImage ?? "square.grid.3x3.fill",
                                    color: category?.accent ?? .primary,
                                    isSelected: selectedCategory == category
                                ) {
                                    withAnimation(.spring(response: 0.3)) {
                                        selectedCategory = category
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    if filtered.isEmpty {
                        emptyState
                    } else {
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(filtered) { widget in
                                if let playKind = widget.playKind {
                                    NavigationLink(destination: GameHostView(kind: playKind)) {
                                        WidgetCard(widget: widget)
                                    }
                                    .buttonStyle(.plain)
                                } else {
                                    NavigationLink(destination: WidgetDetailView(widget: widget)) {
                                        WidgetCard(widget: widget)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.vertical, 16)
            }
            .navigationTitle("组件")
            .searchable(text: $searchText, prompt: "搜索组件")
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.largeTitle)
                .foregroundColor(.secondary)
            Text("未找到匹配的组件")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }
}

private struct CategoryChip: View {
    let title: String
    let systemImage: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                Text(title)
            }
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(isSelected ? color.opacity(0.2) : Color(.secondarySystemBackground), in: Capsule())
            .overlay(Capsule().stroke(isSelected ? color : Color.clear, lineWidth: 1.5))
            .foregroundColor(isSelected ? color : .primary)
        }
    }
}

private struct WidgetCard: View {
    let widget: CatalogWidget

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // 预览缩略图
            widget.preview()
                .frame(height: 116)
                .frame(maxWidth: .infinity)
                .clipped()
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(alignment: .topLeading) {
                    Text(widget.category.displayName)
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(widget.category.accent.opacity(0.85), in: Capsule())
                        .foregroundColor(.white)
                        .padding(8)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(widget.name)
                    .font(.headline)
                    .lineLimit(1)
                Text(widget.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .frame(height: 32, alignment: .top)
            }
            .padding(.horizontal, 16)
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.primary.opacity(0.06), lineWidth: 1))
    }
}
