import SwiftUI
import WidgetKit

/// In-app mirror of the widget board for a single template.
///
/// It reuses the exact same `AnyWidgetTemplate.boardView` the widget renders,
/// so tapping a cell runs the same `WidgetTapIntent`, mutates the shared state,
/// and keeps the widget in sync via `StateSync`. A Darwin-notification observer
/// refreshes the board whenever the widget (or this view) changes the state.
struct GameHostView: View {
    let kind: String

    @State private var data: Data = Data()
    @State private var token: StateSyncToken?

    private var template: AnyWidgetTemplate? {
        TemplateRegistry.shared.template(for: kind)
    }

    var body: some View {
        Group {
            if let template {
                VStack(spacing: 12) {
                    template.boardView(stateData: data)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    HStack(spacing: 16) {
                        Button("重置棋局", role: .destructive) { reset(template) }
                        Button("刷新组件") { WidgetCenter.shared.reloadTimelines(ofKind: WidgetConstants.widgetKind) }
                    }
                    .buttonStyle(.bordered)
                    .padding(.bottom)

                    Text("把「WigPlay」小组件加到桌面，即可在锁屏外的桌面同屏对弈。")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
            } else {
                Text("未知模板")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(template?.displayName ?? "游戏")
        .onAppear { activate(); refresh() }
        .task { token = StateSync.observe { refresh() } }
    }

    /// Marks this template active and asks WidgetKit to reload the widget.
    private func activate() {
        AppGroupStore.shared.activeTemplateKind = kind
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetConstants.widgetKind)
    }

    private func refresh() {
        if let template {
            data = template.loadState(AppGroupStore.shared)
        }
    }

    private func reset(_ template: AnyWidgetTemplate) {
        let initial = template.initialStateData()
        template.saveState(initial, AppGroupStore.shared)
        refresh()
        StateSync.postStateChanged()
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetConstants.widgetKind)
    }
}
