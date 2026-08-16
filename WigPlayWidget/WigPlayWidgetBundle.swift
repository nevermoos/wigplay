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
        // 桌面暴露两种小组件：
        // 1. WigPlayWidget：内置的游戏 / 工具组件，编辑时选「组件功能」。
        // 2. WigPlayScriptWidget：用户用 JavaScript 自定义界面的脚本组件，
        //    编辑时选「脚本」，由运行时执行 JSX。
        WigPlayWidget()
        WigPlayScriptWidget()
    }
}
