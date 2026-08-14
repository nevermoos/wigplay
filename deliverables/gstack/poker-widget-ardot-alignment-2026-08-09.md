# 德州扑克小组件 UI 对齐 Ardot 设计稿

- 日期：2026-08-09
- 设计稿：Ardot「德州扑克 iOS 大号小组件 322」（`ardot.tencent.com/file/712800208194353`）
- 改动文件：`WigPlayShared/Models/Poker/Poker.swift`（仅此文件，未触碰数据模型/同步逻辑）
- 校验：`xcodebuild -scheme WigPlayWidget` → BUILD SUCCEEDED

## 设计令牌（从 Ardot Dev Mode + 像素采样提取）

| 令牌 | 值 | 来源 |
|---|---|---|
| 画布底色 felt | `#162D25` | 像素采样 |
| 画布中心高光 | `#254A3C`（径向渐变，从中心到边缘渐隐） | 像素采样 |
| 座位底色 seatBg | `#132821`（略深于 felt） | 像素采样 |
| 筹码/徽标金 chipGold | `#F9D849` | Dev Mode + 像素 |
| 底池胶囊底 potBg | `#040B09` | 像素采样 |
| 底池文字 potText | `#F9D849` | 设计规律（同 chipGold） |
| 阶段徽标底 stageBg | `#F9D849` | 像素采样 |
| 徽标文字 badgeText | `#1A1A1A` | 像素采样 |
| 操作按钮底 btnBg | `#FFFFFF` | Dev Mode |
| 按钮圆角 | `14` | Dev Mode 半径 |
| 按钮阴影 | `(0,3,8,0) #000000 30%` | Dev Mode 投影 |
| Check 文字 | `#1C1C1E`（深灰） | 像素 |
| Call 文字 | `#0A84FF`（iOS systemBlue） | Dev Mode |
| Raise 文字 | `#34C759`（iOS systemGreen） | 像素 `#68CE67` → 取系统色 |
| Fold 文字 | `#FF3B30`（iOS systemRed） | 像素 `#EC5545` → 取系统色 |
| 牌面 cardFace | `#FFFFFF` | Dev Mode |
| 红花色 inkRed | `#D44A3B` | 像素 |
| 黑花色 inkBlack | `#1C1C1E` | 像素 |
| 画布尺寸 | `322×322`（iOS systemLarge） | Dev Mode 根 frame |

## 布局变化（vs 旧设计）

- 旧版：座位排一圈 + 公共牌/底池居中 + 4 按钮排在底部控制条。
- 新版（large）：
  - 牌桌：深绿毡 `#162D25` + 中心径向高光 `#254A3C`。
  - 6 个座位分布在**非角边缘**：顶中 / 左中 / 左下 / 底中 / 右下 / 右中。
  - 中央垂直堆叠：阶段徽标（黄底黑字）→ 底池胶囊（近黑底金字）→ 公共牌 5 张 →「待行动 / 等待中… / 摊牌」徽标（黄底黑字）。
  - **四角操作按钮**：过牌↖ / 跟注↗ / 加注↙ / 弃牌↘，全部白色胶囊 + 彩色文字 + 阴影 0,3,8,0@30%。
  - 座位紧凑化：两张手牌 + 右上角金色筹码胶囊（如 `1.5k`）+ 下方深色下注药丸（如 `20`）+ 庄家/盲注圆点 + 「你」标记 + 当前行动者金环。

## Family 适配

`boardView` 通过画布宽高比自动区分尺寸（新增判断 `W > H * 1.5`）：

- **systemLarge（正方形）**：走 `PokerLargeBoard` —— 四角按钮 + 中央堆叠 + 径向高光的新设计。
- **systemMedium（宽矩形）**：走 `PokerMediumBoard` —— 保留椭圆牌桌 + 6 环座位 + 底部按钮条的布局，但按钮同样换成白底彩字胶囊风格，底池/徽标令牌与新设计统一。

> 说明：Ardot 设计稿面向 322×322 systemLarge。medium 受几何限制无法塞入四角布局，故保留底部按钮条（仅对齐颜色/形状/质感），与之前评估的约束一致。

## 交互（复用既有 WidgetTapIntent）

过牌/跟注/加注/弃牌/全押 → `WidgetAction`；摊牌后中央下方显示「下一手」→ `.deal`。摊位静止帧渲染，动画在 `reloadTimelines` 刷新时生效。

## 关键提交

- 本次重做：`Poker.swift`（FlatTheme 令牌 + large 四角布局 + 紧凑 SeatNode + CornerActionButton + medium 同步新令牌）。
