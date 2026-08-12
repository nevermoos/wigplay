# WigPlay

一个用于在 **iPhone 桌面小组件（WidgetKit）** 上运行交互式小游戏的 iOS Swift 框架。

内置多种桌面小组件模板，组件为大尺寸（`systemLarge`），可响应不同区域的点击触发不同效果——因此在桌面上就能下五子棋、玩灯光板等小游戏。

## 特性

- **多模板机制**：通过 `WidgetGameTemplate` 协议 + 类型擦除注册表，新增一个桌面小游戏只需实现一个类型并注册。
- **大尺寸交互**：组件采用 `systemLarge`，15×15 五子棋也能舒适地点击落子。
- **跨进程状态同步**：主 App 与 Widget 扩展通过 **App Groups** 共享棋盘状态，并以 **Darwin 通知** 实时互刷。
- **Timeline 驱动刷新**：`WidgetTapIntent` 在每次点击后写回状态并调用 `WidgetCenter.reloadTimelines`，实现事件驱动的组件更新。
- **已落地模板**：五子棋（15×15，含五连胜负判定）、德州扑克（1 人 vs 5 AI）、计算器（桌面多行显示，完整保留加减乘除输入过程；扁平浅色 UI 与德州扑克风格统一，紧凑布局适配小组件边界）。

## 架构

```
┌─────────────────┐         App Groups (group.com.wigplay)        ┌────────────────────┐
│  主 App (WigPlay) │ ◀──────────────── 共享 UserDefaults ────────▶ │ Widget Extension   │
│  - 模板画廊       │ ◀──── Darwin 通知 (stateChanged) 实时刷新 ───▶ │ (WigPlayWidget)    │
│  - 同屏对弈视图   │                                              │ - TimelineProvider │
└────────┬────────┘                                              │ - 大尺寸棋盘渲染   │
         │ 复用同一套 boardView                                    └─────────┬──────────┘
         ▼                                                              ▼
┌──────────────────────────────────────────────────────────────────────────────┐
│  WigPlayShared（主App 与 Widget 双编译）                                          │
│   · AppGroupStore     共享状态读写层                                            │
│   · StateSync         Darwin 通知桥                                            │
│   · WidgetTemplate    模板协议 + 类型擦除 (AnyWidgetTemplate)                    │
│   · TemplateRegistry   按 kind 注册/查找的异构模板表                             │
│   · WidgetTapIntent   通用点击意图（携带 kind+坐标）                            │
│   · Models/Gomoku     五子棋状态 + 模板                                          │
│   · Models/Poker      德州扑克牌局状态 + 模板                                      │
│   · Models/Calculator 计算器表达式状态 + 模板                                      │
└──────────────────────────────────────────────────────────────────────────────┘
```

### 交互闭环

1. 用户在组件上点按某个格子 → `Button(intent: WidgetTapIntent(kind:row:col:))`。
2. 意图 `perform()` 从注册表取出对应模板，读取 App Group 中的当前状态，应用落子变换，写回状态。
3. 意图发送 Darwin 通知 `stateChanged` 并调用 `WidgetCenter.reloadTimelines(ofKind:)`。
4. Widget 的 `TimelineProvider` 重新读取状态并渲染；主 App 的 `StateSync` 观察者收到通知后同步刷新界面。

> 主 App 与 Widget 复用 **完全相同** 的 `AnyWidgetTemplate.boardView`，因此两边棋盘表现一致。

## 目录结构

```
WigPlay/
├── WigPlay/                主 App 目标
│   ├── WigPlayApp.swift      @main 入口，启动注册模板
│   ├── GalleryView.swift     模板画廊（列出已注册模板）
│   └── GameHostView.swift    同屏对弈视图（镜像组件体验）
├── WigPlayWidget/           Widget 扩展目标
│   ├── WigPlayWidgetBundle.swift  @main 入口
│   └── WigPlayWidget.swift        Provider / Entry / 大尺寸配置
├── WigPlayShared/           共享层（双目标编译）
│   ├── AppGroupStore.swift
│   ├── StateSync.swift
│   ├── WidgetConstants.swift
│   ├── WidgetTemplate.swift  协议 + 类型擦除
│   ├── TemplateRegistry.swift
│   ├── WidgetTapIntent.swift
│   ├── BuiltinTemplates.swift 注册入口
│   └── Models/{Gomoku,Poker,Calculator}/
├── tools/gen_xcodeproj.py   依据目录结构生成 Xcode 工程
└── WigPlay.xcodeproj/       由脚本生成的工程（仅 project.pbxproj 受版本管理）
```

## 如何运行

1. 用 Xcode 打开 `WigPlay.xcodeproj`。
2. 在 **Signing & Capabilities** 中为 `WigPlay` 和 `WigPlayWidget` 选择你的 Development Team。
3. 两个目标都开启 **App Groups** 能力，勾选 `group.com.wigplay`（须与 `WidgetConstants.appGroupID` 一致）。
4. 运行 `WigPlay` 到 iPhone 模拟器/真机，打开 App 选择「五子棋」。
5. 回到桌面，长按进入「编辑」→「添加小组件」→ 选择 **WigPlay** 的 `systemLarge` 组件；长按已添加的小组件进入「编辑」可切换「五子棋 / 德州扑克 / 计算器」。
6. 桌面组件交互：五子棋点格落子；德州扑克点按钮下注；计算器点数字与运算符，完整输入（含 + − × ÷）实时显示于组件上方的多行区域，点「=」得出结果。App 内均可重置。

> 注意：组件的点击交互依赖 iOS 17+ 的 `Button(intent:)`。部署目标已设为 iOS 17.0。

## 如何新增一个模板

只需三步，无需改动 Widget 或 App 宿主代码：

```swift
struct MyGame: WidgetGameTemplate {
    typealias State = MyGameState           // 任意 Codable, Equatable 状态
    let kind = "mygame"
    let displayName = "我的游戏"
    let description = "一句话说明"
    let rows = 8; let cols = 8
    let accentColor = .purple

    func initialState() -> MyGameState { .init() }
    func applyTap(_ s: inout MyGameState, at p: GridPosition) -> TapResult { /* 落子/判定 */ .accepted }
    func cellView(state s: MyGameState, position p: GridPosition) -> some View { /* 单格渲染 */ }
}

// 在 BuiltinTemplates.swift 中注册：
TemplateRegistry.shared.register(MyGame())
```

框架会自动完成网格布局、点击意图绑定、状态读写与跨进程刷新。

## 提交历史

| Commit | 内容 |
|--------|------|
| `feat(shared)` | 共享数据层：App Groups 存储 + 跨进程状态同步 |
| `feat(core)`   | 模板注册框架：协议 / 类型擦除 / 注册表 / 统一点击意图 |
| `feat(app)`    | 主 App 宿主界面与路由 |
| `feat(widget)` | Widget Extension 脚手架并接入注册表 |
| `feat(gomoku)` | 五子棋桌面小组件（15×15 落子 + 五连胜负判定） |
| `feat(calculator)` | 计算器桌面小组件（多行显示 + 优先级表达式求值） |
| `style(calculator)` | 计算器重构：修复连续运算逻辑、扁平浅色 UI 对齐德州扑克、按键按宽高双约束自适应不溢出 |
| `build(config)`| Xcode 工程生成、entitlements、README |
