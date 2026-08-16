import SwiftUI
import WidgetKit

@main
struct WigPlayWidgetBundle: WidgetBundle {
    /// 小组件扩展是独立进程，必须在入口注册内置模板，
    /// 否则 TemplateRegistry 为空、组件渲染空白并触发
    /// "Please adopt containerBackground API" 错误。
    init() {
        registerBuiltinTemplates()
    }

    var body: some Widget {
        // 桌面只暴露这一种小组件（大 / 中 / 小三种尺寸）。
        // 具体呈现哪种功能，由用户在「编辑组件」时通过「选择组件功能」决定。
        WigPlayWidget()
    }
}
