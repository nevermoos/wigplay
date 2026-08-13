# WigPlay 项目长期记忆

## WidgetKit 交互调试可复用手法（重要）
- 工程里 `WigPlayShared` **不是独立 framework target**，是源码直接编进 `WigPlay` 和
  `WigPlayWidget` 两个 target。无法单独 build framework。
- `AppGroupStore.shared` 强制解包 App Group 的 `UserDefaults(suiteName:)`，无 entitlements 的
  测试二进制会直接崩 → **不要直接调用需 store 的路径（perform/loadState/saveState）**。
- 绕过法：直接测 `AnyWidgetTemplate(template).applyCalculatorKey(&data, key:)` 等"纯内存"
  方法（不碰 AppGroupStore/WidgetCenter），验证模板状态逻辑。
- 编译测试桩：
  `SDK=$(xcrun --sdk iphonesimulator --show-sdk-path); xcrun swiftc -sdk "$SDK" \
   -target arm64-apple-ios17.0-simulator -F "$SDK/System/Library/Frameworks" \
   <WigPlayShared 各 .swift> harness.swift -o /tmp/calctest`
  运行：`xcrun simctl boot <UDID>` 后 `xcrun simctl spawn <UDID> /tmp/calctest`
  （模拟器可直接读 host /tmp 路径）。

## 历史坑（勿重复踩）
- WidgetKit 交互按钮：用 `.position()` 绝对定位 + 内联 `Button(intent:)` + 显式 `.frame`，
  不要包自定义 View（命中区会失效）。德州/五子棋已验证；计算器曾因 CalcButton 包装踩坑。
- `project.pbxproj` 含真机签名 DEVELOPMENT_TEAM=S6UKJ5YS9C，**禁止重生成/修改**（会破坏真机
  构建）。所有修复只改 Swift 源文件。
- git remote: https://gitee.com/nevermoos/wigplay.git，分支 master。
