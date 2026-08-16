# WigPlay Overview

WigPlay（Widget + Play）是一款 iOS「桌面小组件组件库」应用。核心思路是：App 作为组件浏览与添加入口，真实的内容与交互发生在桌面小组件上。

- **App 主体**（`WigPlay` Target）：`ComponentLibraryView` 组件库首页（精选推荐、分类筛选、搜索），`WidgetDetailView` 组件详情（多尺寸预览 + 添加引导）。
- **共享层**（`WigPlayShared`）：`WidgetFunction` 统一定义全部 32 种组件功能并归类（游戏 / 工具 / 信息 / 图表）；游戏类经 `TemplateRegistry` 提供可交互模板。
- **小组件**（`WigPlayWidget` Extension）：`WigPlayWidgetBundle` 仅暴露一个 `WigPlayWidget`，用户通过「编辑组件 → 选择组件功能」（AppIntent `WidgetFunction`）切换展示内容，支持小 / 中 / 大三种尺寸。

构建环境：Xcode 26 / iOS 17.0+ / SwiftUI + WidgetKit + AppIntents。两个 Target 通过 App Group `group.com.wigplay` 共享状态。

> 注意：灵动岛 / Live Activity 相关实现已移除，请勿再引用。
