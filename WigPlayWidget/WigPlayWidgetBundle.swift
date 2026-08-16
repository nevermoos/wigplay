import SwiftUI
import WidgetKit

@main
struct WigPlayWidgetBundle: WidgetBundle {
    var body: some Widget {
        // 桌面只暴露这一种小组件（大 / 中 / 小三种尺寸）。
        // 具体呈现哪种功能，由用户在「编辑组件」时通过「选择组件功能」决定。
        WigPlayWidget()
    }
}
