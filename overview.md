# WigPlay — 德州扑克人机对战桌面组件（Request 7）

## 完成内容

在保留五子棋（含极简布局 + 人机对战）不变的前提下，移除了「灯光板」组件，新增了完整的**德州扑克人机对战桌面组件**（固定 4 名玩家：1 名真人 + 3 名 AI）。

### 代码变更
- **新增** `WigPlayShared/Models/Poker/Poker.swift`（两个 target 均编译）
  - 牌模型：`Suit / Rank / Card`、`Deck`
  - 牌型评估：`HandEvaluator`（7 张牌取 5 张暴力枚举最佳牌型，含高牌/对子/两对/三条/顺子/同花/葫芦/四条/同花顺/皇家同花顺）
  - 牌局：`PokerGame`（`Codable`）、`PokerPlayer`、`PokerStage`（翻牌前/翻牌/转牌/河牌/摊牌/结算）
  - 完整逻辑：发牌、盲注、跟注/加注/弃牌/过牌、回合推进、边池结算、胜负判定与筹码分配（含奇数筹码处理）
  - AI 决策：按「牌力 vs 底池赔率」启发式（翻牌前按起手牌强度，翻牌后按当前最佳牌型）决定弃牌/过牌/跟注/加注
  - `PokerTemplate`：重写 `boardView` 提供专属桌面（座位环形布局 + 公共牌 + 底池 + 当前行动玩家黄色高亮 + 操作胶囊），`applyIntentAction` 路由 `.deal/.fold/.check/.call/.raise`
- **重构** `WigPlayShared/WidgetTemplate.swift`
  - 协议新增可重写的 `boardView(stateData:) -> AnyView` 与 `applyIntentAction(_:action:)`，并把原五子棋网格布局上移为默认实现；`AnyWidgetTemplate` 用 `_board` / `_applyAction` 闭包委派
- **扩展** `WigPlayShared/WidgetTapIntent.swift`
  - `WidgetAction` 扩充 `fold/check/call/raise/deal`，`perform()` 的 `default` 分支路由到 `applyIntentAction`
  - `WidgetGameOption` 由 `lightboard` 改为 `poker`（德州扑克）
- **更新** `WigPlayShared/BuiltinTemplates.swift`：注册 `PokerTemplate()` 取代 `LightBoardTemplate()`
- **手动改写** `WigPlay.xcodeproj/project.pbxproj`：在两个 target 移除 LightBoard 全部引用，新增 `Poker.swift` 引用（仅增删文件引用，不动 Team / 签名设置）
- **删除** `WigPlayShared/Models/LightBoard/`

### 关键修复
- `WidgetGameTemplate.boardView` 返回类型由 `some View` 改为 `AnyView`（协议中 opaque return 非法）
- `Poker.swift` 三处编译错误：`Rank.label` 漏写 `return`、`Int/14.0` 类型不匹配、`.secondary:.orange` 的 `ShapeStyle` 三元类型不一致

## 验证
- `xcodebuild -target WigPlay -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO build` → **BUILD SUCCEEDED**
- 已 commit（`bc1aa1a`）并 push 至 `origin/master`

## 用户可用入口
- 桌面小组件编辑态（长按 → 选「小游戏」）→ 选「德州扑克」，点「下一手」开始；轮到真人时底部出现「弃牌 / 过牌或跟注 / 加注」胶囊，AI 自动应战。
- 主 App 内同样可在 Gallery 选择德州扑克并交互。
