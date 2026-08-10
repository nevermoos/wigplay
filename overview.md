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
- **工程与文档**：脚本生成可构建 `project.pbxproj`、App Groups entitlements、README（架构/交互闭环/运行指南/新增模板指南）。

## 验证
- 逐目标 `swiftc -typecheck`（iOS 模拟器 SDK）全部通过。
- `xcodebuild`（模拟器 + 设备 SDK）均编译成功，产出 `WigPlay.app` 与内嵌 `WigPlayWidget.appex` 通用二进制。

## 编译失败修复（2026-08-04）
- **根因**：提交的 `project.pbxproj` 中 `PRODUCT_BUNDLE_IDENTIFIER` 为过期值 `com.weituo.artest`（App）/ `com.weituo.arteset`（Widget）。子扩展 ID 非父 App 的合法子域前缀，触发 Embed App Extensions 阶段 `Embedded binary's bundle identifier is not prefixed with the parent app's bundle identifier`（EXIT=65）。早期 `-quiet` 构建掩盖了该错误。
- **修复**：`tools/gen_xcodeproj.py` 将 Widget Bundle ID 统一为 `com.wigplay.WigPlay.WigPlayWidget`（父 App `com.wigplay.WigPlay`，合法前缀）；Debug 配置 `ONLY_ACTIVE_ARCH = NO` 消除命令行模拟器告警；重新生成 pbxproj。
- **结果**：`xcodebuild clean build` → EXIT=0，0 error / 0 warning，原有功能逻辑未改动。
- commit `a91e039`（fix(build)）已推送到 `origin/master`。

## Git
- 7 个语义化 commit，已分步推送到 `origin/master`：
  1. `feat(shared)` 共享数据层
  2. `feat(core)` 模板注册框架
  3. `feat(app)` 主 App 宿主界面
  4. `feat(widget)` Widget Extension 脚手架
  5. `feat(gomoku)` 五子棋组件
  6. `build(config)` Xcode 工程 + 文档
  7. `fix(build)` 修正 Widget Bundle ID 前缀，修复 Embed App Extensions 编译失败

## 运行须知
Xcode 打开工程 → 为两个目标设置 Development Team → 开启 App Groups `group.com.wigplay` → 运行 App 选「五子棋」→ 桌面添加 WigPlay 大尺寸组件即可对弈。部署目标 iOS 17.0。
