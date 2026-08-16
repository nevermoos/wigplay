# WigPlay

**Widget + Play** —— 把桌面变成你的游戏机与效率中心。

WigPlay 是一款「桌面小组件组件库」App：在 App 内浏览、搜索、筛选、预览几十种小组件，添加到主屏幕后**无需打开 App 即可在组件上直接玩小游戏、查看信息、完成打卡与计数**。

桌面只暴露一种小组件，长按编辑即可在「选择组件功能」中切换展示内容，涵盖 **游戏 / 工具 / 信息 / 图表** 四大类共 **32 种**功能（五子棋、德州扑克、计算器、天气、计时器、各类图表等）。

## 工程构成

| Target | 说明 |
|---|---|
| `WigPlay` | 主 App：组件库浏览与详情（`ComponentLibraryView` / `WidgetDetailView`） |
| `WigPlayShared` | 共享 framework：组件定义（`WidgetFunction`）、模板注册、数据模型 |
| `WigPlayWidget` | Widget Extension：单一可切换组件（`WigPlayWidget`） |

- 构建：Xcode 26 / iOS 部署目标 17.0 / SwiftUI + WidgetKit + AppIntents
- 共享：App Group `group.com.wigplay`

## 文档

- `产品文档.md`：产品定位、功能、组件清单、用户流程
- `技术对接文档.md`：架构、组件分发机制、数据同步、图标注意事项
- `交互文档.md`：信息架构与首页 / 详情 / 桌面编辑交互
- `工作文档.md`：项目结构、改动记录、Bug 修复

## 近期修复

- 修复真机 App 图标空白：`AppIcon` 的 `idiom` 必须为小写 `"iphone"`，且所有 PNG 需带 sRGB profile、无 alpha。
- 灵动岛 / Live Activity 相关实现已按需求移除。
