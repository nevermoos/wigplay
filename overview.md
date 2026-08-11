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

## ⚠️ 重要告诫：不要用手写脚本重新生成 pbxproj
- `tools/gen_xcodeproj.py` 生成的 pbxproj **在 Xcode 自动签名下会让 Widget Extension 的 provisioning profile 匹配失败**（即便逻辑内容与提交版等价，手写 pbxproj 的格式/段落顺序对 Xcode 自动签名解析敏感）。已用隔离测试证实：同一命令下提交版 `BUILD SUCCEEDED`，脚本生成版报 `No profiles for ...WigPlayWidget`。
- **提交版 `project.pbxproj` 是由 Xcode 托管、能正常签名的版本，是唯一的权威来源。切勿用脚本覆盖它。**
- 若需新增源文件：在 Xcode 中 Add Files / 新建文件，让 Xcode 正确更新 `project.pbxproj`（同时保留 Team 与签名配置）。

## 运行须知
Xcode 打开工程 → 两个目标已设 Development Team `S6UKJ5YS9C` → 已开启 App Groups `group.com.wigplay` → 运行 App 选「五子棋」→ 桌面添加 WigPlay 大尺寸组件即可对弈。部署目标 iOS 17.0。
