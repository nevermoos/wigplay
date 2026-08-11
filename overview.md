# WigPlay — 交付概览

## 目标
开发一个 iOS Swift 框架，支持在桌面小组件（WidgetKit）上运行交互式小游戏；先搭整体架构，再实现「五子棋」桌面组件。

## 已交付
- **整体架构（4 层）**
  - 主 App `WigPlay`：模板画廊 + 同屏对弈视图。
  - Widget Extension `WigPlayWidget`：`systemLarge` 大尺寸组件，Timeline 驱动。
  - 共享层 `WigPlayShared`：App Groups 状态读写、Darwin 通知桥、模板协议/注册表、统一点击意图，被两个目标双编译。
- **模板注册机制**：`WidgetGameTemplate` 协议 + `AnyWidgetTemplate` 类型擦除 + `TemplateRegistry`，新增游戏只需实现一个类型并在 `BuiltinTemplates` 注册。
- **五子棋组件**：15×15 棋盘，点击落子、自动切换黑白、终局锁定、四方向五连胜负判定；通过 `WidgetTapIntent` + App Groups + `reloadTimelines` 实现桌面点击交互与状态同步。
- **工程与文档**：Xcode 工程（由 Xcode 托管的 `project.pbxproj`）、App Groups entitlements、README。

## 编译验证结论（2026-08-04）
**当前提交版本没有任何编译错误，可完整通过编译（含真实签名）。** 已用 `xcodebuild` 实测以下全部 `BUILD SUCCEEDED`，0 error / 0 warning：
- 模拟器 Debug
- 设备 Debug（`CODE_SIGN_STYLE=Automatic`，真实 codesign，profile 含 App Groups）
- 设备 Release（whole-module 优化 + AppIntents 校验）
- Widget 目标独立构建

签名身份：`Apple Development: mochenatsz@163.com (85WMD2QF4Y)`；Team：`S6UKJ5YS9C`；provisioning profile：`iOS Team Provisioning Profile: com.wigplay.WigPlay`。

## 早期编译失败的根因（已修复）
- 提交的 `project.pbxproj` 中 `PRODUCT_BUNDLE_IDENTIFIER` 曾为过期值 `com.weituo.artest` / `com.weituo.arteset`，子扩展 ID 非父 App 的合法子域前缀，触发 Embed App Extensions 阶段 `Embedded binary's bundle identifier is not prefixed with the parent app's bundle identifier`（EXIT=65）。
- 已统一为 `com.wigplay.WigPlay`（App）与 `com.wigplay.WigPlay.WigPlayWidget`（Widget，合法子域前缀）并重新生成 pbxproj，干净构建通过。该修复已提交。

## 本次修复：Widget 背景视图缺失 + 编辑态选游戏浮窗（2026-08-04）
- 错误：`The widget background view is missing. Please ensure that you have called the containerBackground(for: .widget){…} modifier in your widget view.`
- 修复：在 `WigPlayWidget.body` 的 `AppIntentConfiguration` 内容闭包用 `.containerBackground(for: .widget) { Color(.systemBackground) }` 包裹 `WidgetBoardView`。
- 编辑态选游戏浮窗：将小组件由 `StaticConfiguration` 改为 `AppIntentConfiguration` + `AppIntentTimelineProvider`；新增 `ConfigureWidgetIntent`（`AppIntent` & `WidgetConfigurationIntent`），其 `game` 参数为 `WidgetGameOption`（`AppEnum`：gomoku / lightboard，对应模板 kind）。编辑态点按小组件即弹出系统提供的参数选择表（浮窗）；确认后 `perform()` 写入 `activeTemplateKind` 并 `reloadTimelines`。
- 仅改动已纳入构建的现有文件（`WigPlayWidget/WigPlayWidget.swift`、`WigPlayShared/WidgetTapIntent.swift`），**未新增文件**，故不触碰 `project.pbxproj`（避免破坏已验证可签名的 Xcode 托管工程）。
- 验证：模拟器 + 设备（真实签名）构建均 `BUILD SUCCEEDED`，0 error / 0 warning；AppIntents metadata 校验通过。

## ⚠️ 重要告诫：不要用手写脚本重新生成 pbxproj
- `tools/gen_xcodeproj.py` 生成的 pbxproj **在 Xcode 自动签名下会让 Widget Extension 的 provisioning profile 匹配失败**（即便逻辑内容与提交版等价，手写 pbxproj 的格式/段落顺序对 Xcode 自动签名解析敏感）。已用隔离测试证实：同一命令下提交版 `BUILD SUCCEEDED`，脚本生成版报 `No profiles for ...WigPlayWidget`。
- **提交版 `project.pbxproj` 是由 Xcode 托管、能正常签名的版本，是唯一的权威来源。切勿用脚本覆盖它。**
- 若需新增源文件：在 Xcode 中 Add Files / 新建文件，让 Xcode 正确更新 `project.pbxproj`（同时保留 Team 与签名配置）。

## 本次完善：五子棋交互体验（2026-08-04，commit `3fec410`）
- **棋盘格效果**：`WidgetTemplate.gridView` 用 `GeometryReader` 取正方形边长，新增私有 `BoardGridShape`（`Shape`）在白色底板上绘制 cols 条竖线 / rows 条横线，线穿过每个交叉点中心，与棋子像素级对齐。仅 `showsBoardGrid == true` 的模板启用（五子棋开启，灯光板不受影响）。
- **高对比棋色**：棋子由原「黑/白」改为「黑/红」（`Stone.white` 重命名为 `Stone.red`，保留 rawValue=2，旧存档兼容）；红子在白底上加浅灰描边，最近一手用蓝色环、获胜五子用金色环区分，白底对比充足。
- **精准触控**：`showsBoardGrid` 时 `Grid` 的行列间距设为 0，cell 相邻无死区，手指点按精确落到对应交叉点；每格 `Button(intent:)` 整格可点。
- **悔棋 / 重来 / 胜负流程**：
  - 协议 `WidgetGameTemplate` 新增 `supportsUndo` / `showsBoardGrid`（默认 false）与 `undo(_:)`（默认 no-op）；`GomokuGame` 增加 `history` 与 `winningLine` 字段。
  - `applyTap` 落子入栈、连成五子时记录 `winningLine` 并返回 `.gameOver(winner: 黑棋/红棋)`；`undo` 出栈还原该手并把行棋权交还落子方（含终局撤销）。
  - `WidgetTapIntent` 新增 `WidgetAction`（`AppEnum`：none/undo/reset）参数，`perform()` 按动作分三分支；`boardView` 在 `supportsUndo` 时底部加「悔棋 / 重来」胶囊按钮，Widget 与 App 共用同一交互闭环。
  - `GameHostView`（App 内）移除重复的「重置棋局」按钮，仅保留「刷新组件」。
- 验证：模拟器 `xcodebuild -target WigPlay CODE_SIGNING_ALLOWED=NO` 构建 `BUILD SUCCEEDED`（App 内嵌 Widget 扩展一并编译、AppIntents metadata 提取通过）；`project.pbxproj` 未改动。

## 本次优化：极简棋盘 + 人机对战（2026-08-04，commit `df04dfd`）
- **最大化棋盘 / 极简 UI**：`boardView` 移除「五子棋」标题与悔棋/重来按钮条，外层 `padding` 由 10 降到 6；棋盘 `gridView` 以 `GeometryReader` 取正方形边长居中铺满，仅底部 28pt 空当保留唯一「重新开始」胶囊（走 `WidgetTapIntent(action:.reset)`）。225 个交叉点全部可点，不做角标遮挡。
- **人机对战**：玩家先手落子（黑），`WidgetTapIntent.perform()` 在 `action == .none` 且落子成功后，若模板 `supportsAI` 则立即调用 `aiRespond` 让手机（红）自动应战，AI 与玩家落子在同一次 `reloadTimelines` 中一起呈现。
- **AI 启发式**（`GomokuTemplate`）：遍历空位按四方向「连子数 + 活端数」评分（五连 100000 / 四活 10000 / 四眠 2000 / 三活 1000 …），综合分 `attack + defend*11/10`（防守略优先），取最高分落子；含终局判定与获胜连线高亮。协议 `WidgetGameTemplate` 新增 `supportsAI`/`aiRespond`（带默认 false / no-op），`AnyWidgetTemplate` 透传。
- 验证：模拟器 `xcodebuild -target WigPlay CODE_SIGNING_ALLOWED=NO` 构建 `BUILD SUCCEEDED`，AppIntents metadata 提取通过；`project.pbxproj` 未改动。

## 运行须知
Xcode 打开工程 → 两个目标已设 Development Team `S6UKJ5YS9C` → 已开启 App Groups `group.com.wigplay` → 运行 App 选「五子棋」→ 桌面添加 WigPlay 大尺寸组件即可对弈。部署目标 iOS 17.0。
