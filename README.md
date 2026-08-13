# WigPlay

> 把小游戏搬上 iPhone 桌面小组件（Widget）：在桌面直接落子、下注、计算，即玩即走。

WigPlay 是一款基于 **WidgetKit + App Intents + SwiftUI** 的 iOS 应用，内置 **五子棋**、**德州扑克**、**计算器** 三款可交互桌面小组件。游戏状态在桌面组件与主 App 间通过 App Group 持久化共享。

---

## 文档导航

| 文档 | 视角 | 内容 |
| --- | --- | --- |
| [产品文档.md](产品文档.md) | 产品 / 体验 | 产品定义、目标用户、功能清单、用户旅程、组件尺寸、路线图 |
| [工作文档.md](工作文档.md) | 研发 / 架构 | 工程结构、核心架构与数据流、协议契约、构建运行、历史坑与约束 |
| [overview.md](overview.md) | 概览 | 功能特性速览 |
| [deliverables/gstack/](deliverables/gstack/) | 交付物 | 设计评审（如德州扑克视觉优化） |

---

## 工程结构（速览）

```
WigPlay/          主 App target（画廊页 + 镜像预览）
WigPlayWidget/    小组件扩展 target（Provider / Widget）
WigPlayShared/    共享源码（直接编译进上面两个 target，非独立 framework）
  ├─ WidgetConstants / AppGroupStore / TemplateRegistry
  ├─ WidgetTemplate（协议 + 类型擦除）/ BuiltinTemplates
  ├─ WidgetTapIntent / GridPosition / StateSync
  └─ Models/{Gomoku, Poker, Calculator}
tools/            工程生成脚本（⚠️ 禁止重跑，见下）
```

> ⚠️ **硬约束**：`project.pbxproj` 含真机签名，**禁止修改 / 重生成**（含 `tools/gen_xcodeproj.py`）。所有修复只改 Swift 源文件。详见 [工作文档.md](工作文档.md) 第 9 节。

---

## 快速开始

### 运行主 App
用 Xcode 打开 `WigPlay.xcodeproj`，选 `WigPlay` scheme，运行到模拟器或真机。

### 添加桌面小组件
1. 长按 iPhone 桌面进入编辑模式 → 点 `+` → 搜索 / 选择 **WigPlay**。
2. 在弹出的系统配置面板里选择游戏（五子棋 / 德州扑克 / 计算器）。
3. 添加到桌面后即可在组件上直接点击游玩；也可在 `WigPlay` App 的画廊页点选切换当前游戏。

### 模拟器编译验证（无需真机）
```bash
xcodebuild -project WigPlay.xcodeproj -scheme WigPlayWidget \
  -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' build
```

### 调试
Xcode / 设备日志按 subsystem `com.wigplay.widget` 过滤，可看到点击意图日志，用于判定点击是否送达。

---

## 内置游戏

- **五子棋（gomoku）**：15×15 人机对弈，支持悔棋 / 重来。
- **德州扑克（poker）**：1 人 vs 5 AI，含盲注、翻牌/转牌/河牌、摊牌；操作含弃牌/过牌/跟注/加注/全押/发牌。
- **计算器（calculator）**：四则表达式计算，双行显示并记录完整输入。

---

## 许可

本项目为内部 / 演示用途，仓库地址：`https://gitee.com/nevermoos/wigplay.git`（分支 `master`）。
