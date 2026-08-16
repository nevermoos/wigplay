import SwiftUI
import WidgetKit

/// 组件详情页：多尺寸预览、元信息展示，以及「使用」入口（实时活动可直接启动，其它组件给出添加到主屏指引）。
struct WidgetDetailView: View {
    let widget: CatalogWidget
    @State private var selectedFamily: WidgetFamily
    @State private var isFullscreen = false
    @State private var didStart = false

    init(widget: CatalogWidget) {
        self.widget = widget
        _selectedFamily = State(initialValue: widget.supportedFamilies.first ?? .systemMedium)
    }

    private var isLive: Bool { widget.category == .liveActivity }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // 预览区
                previewSection

                // 信息区
                infoSection

                // 使用区
                useSection
            }
            .padding(20)
        }
        .navigationTitle(widget.name)
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .overlay { if isFullscreen { fullscreenOverlay } }
    }

    // MARK: 预览
    private var previewSection: some View {
        VStack(spacing: 14) {
            if !isLive {
                // 尺寸选择
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(widget.supportedFamilies, id: \.self) { family in
                            FamilyChip(label: familyLabel(family), isSelected: selectedFamily == family) {
                                selectedFamily = family
                            }
                        }
                    }
                }
            }

            Button {
                isFullscreen = true
            } label: {
                widget.preview()
                    .frame(width: previewSize.width, height: previewSize.height)
                    .frame(maxWidth: .infinity)
                    .background(previewBackground)
                    .clipShape(clipShape)
                    .shadow(color: .black.opacity(0.15), radius: 10, y: 4)
                    .scaleEffect(isLive ? 1 : 1)
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity)

            if !isLive {
                Text("点击预览可全屏查看")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var previewSize: CGSize { isLive ? CGSize(width: 320, height: 96) : sizeFor(selectedFamily) }

    private var previewBackground: some View {
        LinearGradient(
            colors: [widget.category.accent.opacity(0.12), Color(.secondarySystemBackground)],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }

    private var clipShape: some Shape {
        if selectedFamily == .accessoryCircular { return AnyShape(Circle()) }
        return AnyShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: 信息
    private var infoSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: widget.category.systemImage)
                        .foregroundColor(widget.category.accent)
                    Text(widget.category.displayName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(widget.category.accent)
                }
                Text(widget.name)
                    .font(.title2.bold())
                Text(widget.description)
                    .font(.body)
                    .foregroundColor(.secondary)
            }

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                Text(isLive ? "展示位置" : "支持的尺寸")
                    .font(.subheadline.bold())
                if isLive {
                    Label("灵动岛 / 锁屏实时活动", systemImage: "bolt.fill")
                        .font(.caption)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color(.secondarySystemBackground), in: Capsule())
                } else {
                    FlowLayout(spacing: 8) {
                        ForEach(widget.supportedFamilies, id: \.self) { family in
                            Label {
                                Text(familyLabel(family))
                            } icon: {
                                Image(systemName: familyIcon(family))
                            }
                            .font(.caption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color(.secondarySystemBackground), in: Capsule())
                        }
                    }
                }
            }

            HStack(spacing: 12) {
                Text("主题色")
                    .font(.subheadline.bold())
                RoundedRectangle(cornerRadius: 6)
                    .fill(widget.category.accent)
                    .frame(width: 28, height: 28)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.primary.opacity(0.15)))
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: 使用
    @ViewBuilder
    private var useSection: some View {
        if isLive {
            VStack(alignment: .leading, spacing: 12) {
                Text("使用")
                    .font(.subheadline.bold())
                Button {
                    widget.startActivity?()
                    didStart = true
                } label: {
                    Label("启动实时活动", systemImage: "bolt.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(widget.category.accent, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundColor(.white)
                }
                .disabled(widget.startActivity == nil)
                Text(didStart ? "已启动，可在灵动岛 / 锁屏查看实时活动。" : "点击后将向系统请求一个实时活动，您可以在支持的设备的灵动岛与锁屏上体验。")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text("使用")
                    .font(.subheadline.bold())
                HStack(spacing: 12) {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(.green)
                        .font(.title3)
                    Text("在 iOS 主屏长按空白处进入编辑模式，点击左上角「+」，搜索 **WigPlay** 即可添加此组件到主屏幕。")
                        .font(.callout)
                        .foregroundColor(.secondary)
                }
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        }
    }

    // MARK: 全屏
    private var fullscreenOverlay: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.opacity(0.9).ignoresSafeArea()
            widget.preview()
                .frame(maxWidth: 360, maxHeight: 360)
                .padding(40)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(LinearGradient(colors: [widget.category.accent.opacity(0.12), Color(.secondarySystemBackground)], startPoint: .topLeading, endPoint: .bottomTrailing))
                )
            Button {
                isFullscreen = false
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.largeTitle)
                    .foregroundColor(.white.opacity(0.9))
                    .padding()
            }
        }
        .onTapGesture { isFullscreen = false }
    }

    // MARK: 工具
    private func sizeFor(_ family: WidgetFamily) -> CGSize {
        switch family {
        case .systemSmall: return CGSize(width: 155, height: 155)
        case .systemMedium: return CGSize(width: 329, height: 155)
        case .systemLarge: return CGSize(width: 329, height: 345)
        case .accessoryCircular: return CGSize(width: 76, height: 76)
        case .accessoryRectangular: return CGSize(width: 176, height: 44)
        case .accessoryInline: return CGSize(width: 200, height: 24)
        default: return CGSize(width: 329, height: 155)
        }
    }

    private func familyLabel(_ family: WidgetFamily) -> String {
        switch family {
        case .systemSmall: return "小"
        case .systemMedium: return "中"
        case .systemLarge: return "大"
        case .accessoryCircular: return "圆形"
        case .accessoryRectangular: return "矩形"
        case .accessoryInline: return "线性"
        default: return "通用"
        }
    }

    private func familyIcon(_ family: WidgetFamily) -> String {
        switch family {
        case .systemSmall, .systemMedium, .systemLarge: return "rectangle"
        case .accessoryCircular: return "circle"
        case .accessoryRectangular: return "rectangle.split.2x2"
        case .accessoryInline: return "text.line"
        default: return "rectangle"
        }
    }
}

private struct FamilyChip: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.caption.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(isSelected ? Color.accentColor.opacity(0.2) : Color(.secondarySystemBackground), in: Capsule())
                .overlay(Capsule().stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 1.5))
        }
    }
}

/// 简单的横向自动换行布局。
private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(proposal.width ?? 0, subviews: subviews)
        let height = rows.reduce(0) { $0 + ($1.maxHeight) } + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: proposal.width ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrange(bounds.width, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            for (sub, width) in zip(row.views, row.widths) {
                sub.place(at: CGPoint(x: x, y: y), proposal: .unspecified)
                x += width + spacing
            }
            y += row.maxHeight + spacing
        }
    }

    private func arrange(_ maxWidth: CGFloat, subviews: Subviews) -> [(views: [LayoutSubview], widths: [CGFloat], maxHeight: CGFloat)] {
        var rows: [(views: [LayoutSubview], widths: [CGFloat], maxHeight: CGFloat)] = []
        var current: [LayoutSubview] = []
        var currentWidths: [CGFloat] = []
        var currentWidth: CGFloat = 0
        var maxHeight: CGFloat = 0
        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if currentWidth + size.width + (current.isEmpty ? 0 : spacing) > maxWidth, !current.isEmpty {
                rows.append((current, currentWidths, maxHeight))
                current = []
                currentWidths = []
                currentWidth = 0
                maxHeight = 0
            }
            current.append(sub)
            currentWidths.append(size.width)
            currentWidth += size.width + (current.count == 1 ? 0 : spacing)
            maxHeight = max(maxHeight, size.height)
        }
        if !current.isEmpty { rows.append((current, currentWidths, maxHeight)) }
        return rows
    }
}

private struct AnyShape: Shape {
    var make: (CGRect) -> Path
    init<S: Shape>(_ shape: S) { self.make = { rect in shape.path(in: rect) } }
    func path(in rect: CGRect) -> Path { make(rect) }
}
