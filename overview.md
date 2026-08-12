# WigPlay — 德州扑克人机对战桌面组件

## 完成内容

在保留五子棋（含极简布局 + 人机对战）不变的前提下，移除了「灯光板」组件，新增了完整的**德州扑克人机对战桌面组件**，并持续完善规则与体验。当前为 **6 名玩家：1 名真人 + 5 名 AI**。

### 代码变更
- **新增** `WigPlayShared/Models/Poker/PokerModel.swift`（纯模型，仅依赖 Foundation，可独立单元测试）
  - 牌模型：`Suit / Rank / Card`、`Deck`
  - 牌型评估：`HandEvaluator`（7 张牌取 5 张暴力枚举最佳牌型，含高牌/对子/两对/三条/顺子/同花/葫芦/四条/同花顺/皇家同花顺，含 A-2-3-4-5 车轮顺）
  - 牌局状态：`PokerGame`（`Codable`）、`PokerPlayer`、`PokerStage`（翻牌前/翻牌/转牌/河牌/摊牌/结算）
  - **完整下注规则**：发牌、小盲/大盲（每局随庄家按钮顺时针轮换）、跟注/加注/过牌/弃牌/全下、下注轮推进、翻牌/转牌/河牌、比牌胜负判定
  - **边池结算（side pot）**：按各玩家本手累计下注分层构建主池与边池，正确分配死钱（folded 玩家贡献）与短码全下边池
  - **重置与自动弃牌**：电脑玩家筹码归零后本手自动弃牌；当 5 个电脑玩家筹码全为 0 或用户自身筹码为 0 时整局重置为初始 1000
  - AI 决策：按「牌力 vs 底池赔率」启发式决定弃牌/过牌/跟注/加注
- **保留并完善** `WigPlayShared/Models/Poker/Poker.swift`（SwiftUI 视图 + 模板）
  - `PokerTemplate.boardView`：6 座位环形布局 + 公共牌 + 底池 + 当前行动玩家黄色高亮 + 操作胶囊
  - **玩家以颜色区分**（非「AI 一二三四五」）：每位以浅色底色垫底作为身份标识（你/红/蓝/绿/橙/紫）
  - **分别展示「手头总筹码」与「本局已押筹码」**；座位显示庄家 D / 小盲 / 大盲徽标
  - `applyIntentAction` 路由 `.deal/.fold/.check/.call/.raise/.allIn`
- **扩展** `WigPlayShared/WidgetTapIntent.swift`：`WidgetAction` 增加 `.allIn`（全押），`perform()` 的 `default` 分支路由到 `applyIntentAction`
- **更新** `WigPlayShared/BuiltinTemplates.swift`：注册 `PokerTemplate()` 取代 `LightBoardTemplate()`
- **重新生成** `WigPlay.xcodeproj/project.pbxproj`（`tools/gen_xcodeproj.py` 自动纳入 `PokerModel.swift`）
- **删除** `WigPlayShared/Models/LightBoard/`

### 关键设计
- 模型与视图分离：`PokerModel.swift` 不依赖 SwiftUI / AppIntents，可用 `swift` 直接编译做仿真测试；模板层负责渲染与意图映射（引入内部 `PokerMove` 枚举解耦）。

## 验证
- 独立 Swift 仿真测试（`/tmp` 临时脚本，已验证后清理）：牌型评估全类别通过；构造边池场景（主池+边池+死钱）正确；盲注每局轮换；重置条件正确；随机 8000 手对局 **筹码守恒、无负数、必然终止**。
- `xcodebuild -target WigPlay -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO build` → **BUILD SUCCEEDED**（App 与 Widget 两个 target 均编译通过）

## 用户可用入口
- 桌面小组件编辑态（长按 → 选「小游戏」）→ 选「德州扑克」，点「下一手」开始；轮到真人时底部出现「弃牌 / 过牌或跟注 / 加注 / 全押」胶囊，AI 自动应战。
- 主 App 内同样可在 Gallery 选择德州扑克并交互。
