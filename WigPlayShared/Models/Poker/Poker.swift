import SwiftUI

public struct PokerTemplate: WidgetGameTemplate {
    public let kind = "poker"
    public let displayName = "德州扑克"
    public let description = "1 人 vs 5 AI 人机对战"
    public let rows = 1
    public let cols = 1
    public let accentColor = Color(hex: 0x6DEEB6)
    /// 统一背景：单一绿色填充（去掉任何渐变 / 对比色牌桌），与德州扑克桌面完全一致。
    public static let widgetBackground = Color(hex: 0x126B3E)

    public func initialState() -> PokerGame { PokerGame() }

    public func applyTap(_ state: inout PokerGame, at position: GridPosition) -> TapResult {
        return .rejected
    }

    public func applyIntentAction(_ state: inout PokerGame, action: WidgetAction, value: Int?) -> TapResult {
        switch action {
        case .fold:  state.applyHumanMove(.fold)
        case .check: state.applyHumanMove(.check)
        case .call:  state.applyHumanMove(.call)
        case .raise: state.applyHumanMove(.raise)
        case .allIn: state.applyHumanMove(.allIn)
        case .raiseTo:
            if let v = value { state.setPendingRaise(v) }
        case .deal:  state.startNextHand()
        default:     return .rejected
        }
        return .accepted
    }

    /// 德州扑克使用完全自定义的 `boardView`，单格渲染器仅作协议占位。
    @ViewBuilder
    public func cellView(state: PokerGame, position: GridPosition) -> some View {
        Color.clear
    }

    /// 逐帧动画：第 0 帧为人类行动后的当前局面（电脑行动前），
    /// 之后每个电脑玩家的行动各成一帧，直到轮到人类或本手结束。
    /// 同时把 `data` 推进到所有帧播完后的最终状态。
    public func animationFrames(for data: inout Data) -> [Data] {
        guard var game = try? JSONDecoder().decode(PokerGame.self, from: data) else { return [] }
        var frames: [Data] = []
        if let first = try? JSONEncoder().encode(game) { frames.append(first) }
        // 上限保护：极端全下大战也不生成过多帧。
        var steps = 0
        while game.aiStep() && steps < 48 {
            steps += 1
            if let encoded = try? JSONEncoder().encode(game) { frames.append(encoded) }
        }
        guard steps > 0, let final = try? JSONEncoder().encode(game) else { return [] }
        data = final
        return frames
    }

    public func boardView(stateData: Data) -> AnyView {
        guard TemplateRegistry.shared.template(for: kind) != nil else {
            return AnyView(Text("加载失败").foregroundStyle(.secondary))
        }
        let decoded = try? JSONDecoder().decode(PokerGame.self, from: stateData)
        let expectedCount = PokerGame().players.count
        let game = (decoded?.players.count == expectedCount) ? decoded! : PokerGame()

        return AnyView(
            GeometryReader { geo in
                let W = geo.size.width
                let H = geo.size.height
                // iOS systemLarge ≈ 正方形；systemMedium 宽高比 > 1.5
                let isMedium = W > H * 1.5
                if isMedium {
                    PokerMediumBoard(game: game, kind: kind, W: W, H: H)
                } else {
                    PokerLargeBoard(game: game, kind: kind, W: W, H: H)
                }
            }
            .containerBackground(Color(hex: 0x126B3E), for: .widget)
        )
    }
}

/// 身份标签统一为「你」/ A~E 圆形章；大小盲由座位上方徽标标识。

/// 下注药丸文案：显示本轮回合下注额（盲注角色由专门的 blindLabel 单独高亮）。
fileprivate func betLabel(for i: Int, in game: PokerGame) -> String? {
    let p = game.players[i]
    guard p.betThisRound > 0 else { return nil }
    return "\(p.betThisRound)"
}

/// 大盲 / 小盲角色徽标（仅翻牌前显示，对所有玩家含电脑均清晰可见）。
fileprivate func blindLabel(for i: Int, in game: PokerGame) -> String? {
    guard game.stage == .preflop else { return nil }
    if i == game.smallBlindIndex { return "小盲 SB" }
    if i == game.bigBlindIndex { return "大盲 BB" }
    return nil
}

/// 最近一位行动者的动作徽标（跟注 40 / 加注到 120 / 过牌……）：
/// 逐帧动画中它会在座位间「移动」，让人类玩家看清每一步下注。
/// 弃牌 / 全下 / 获胜座位已有专门状态徽标，这里不重复显示。
fileprivate func actionBadgeText(for i: Int, in game: PokerGame) -> String? {
    guard game.lastActorIndex == i, let text = game.lastActionText, !text.isEmpty else { return nil }
    let p = game.players[i]
    if p.folded || p.isAllIn || game.winnerIndices.contains(i) { return nil }
    return text
}

/// 行动徽标底色：跟注蓝、加注绿、全下金、过牌灰、弃牌红。
fileprivate func actionBadgeColor(for text: String) -> Color {
    if text.hasPrefix("跟注") { return FlatTheme.callText }
    if text.hasPrefix("加注") { return FlatTheme.raiseText }
    if text.hasPrefix("全下") { return FlatTheme.chipGold }
    if text.hasPrefix("弃牌") { return FlatTheme.foldText }
    return Color(hex: 0x5B7A6C)  // 过牌
}

/// 当前正在「思考」的电脑玩家徽标（人类轮次不显示）。
fileprivate func thinkingBadgeText(for i: Int, in game: PokerGame) -> String? {
    guard game.stage != .handover, game.stage != .showdown,
          game.currentPlayerIndex == i else { return nil }
    let p = game.players[i]
    guard !p.isHuman, !p.folded, !p.isAllIn else { return nil }
    return "思考中…"
}

/// 大小盲注徽标底色：小盲亮蓝、大盲亮粉红，颜色编码一眼可辨。
fileprivate func blindColor(for text: String) -> Color {
    return text.hasPrefix("小") ? FlatTheme.sbBg : FlatTheme.bbBg
}

/// 把筹码数字格式化为设计稿样式（1.5k / 980）。
fileprivate func formatChips(_ n: Int) -> String {
    // 完整显示四位数筹码（如 9800）；仅当达到五位数（≥10000）才缩写为 k。
    if n >= 10000 {
        let v = Double(n) / 1000.0
        return v >= 100 ? "\(Int(v))k" : String(format: "%.1fk", v)
    }
    return "\(n)"
}

/// 座位底色按玩家状态分级（绿色系由深到浅），替代原先统一的 seatBg：
/// · 已行动且在局 → 较深；· 未行动且未弃牌 → 中等；· 已弃牌 → 变浅。
fileprivate func seatBackgroundColor(for p: PokerPlayer) -> Color {
    if p.folded { return FlatTheme.seatBgFolded }
    if p.hasActedThisRound { return FlatTheme.seatBgActive }
    return FlatTheme.seatBgPending
}

fileprivate func stageText(for stage: PokerStage) -> String {
    switch stage {
    case .preflop:  return "翻牌前"
    case .flop:     return "翻牌 FLOP"
    case .turn:     return "转牌 TURN"
    case .river:    return "河牌 RIVER"
    case .showdown: return "SHOWDOWN"
    case .handover: return "摊牌"
    @unknown default: return ""
    }
}

/// 计算玩家座位的屏幕锚点：座位顺序固定不变（人类恒为底中锚点3，AI 依次固定映射到
/// 顶中→右上→右下→左下→左上）。小盲/大盲仅在这些固定座位之间轮转，
/// 不再移动玩家位置，确保「ABCD 座位顺序固定」，盲注每局顺时针同步转动。
fileprivate func pokerSeatCenters(in game: PokerGame, anchors: [CGPoint]) -> [CGPoint] {
    let humanIdx = game.players.firstIndex(where: { $0.isHuman }) ?? 0
    var centers = Array(repeating: CGPoint.zero, count: 6)
    centers[humanIdx] = anchors[3]
    // AI 锚点按玩家下标顺序固定映射，座位保持稳定。
    let aiAnchors = [0, 1, 2, 4, 5]
    var k = 0
    for i in 0..<6 where i != humanIdx {
        centers[i] = anchors[aiAnchors[k]]
        k += 1
    }
    return centers
}

// MARK: - LARGE 布局（设计稿「德州扑克 iOS 大号小组件 322」：
//             人类固定底中、顶中为小盲/大盲轮转起点、四角座位环绕、四角操作按钮、中央底池+公共牌）

private struct PokerLargeBoard: View {
    let game: PokerGame
    let kind: String
    let W, H: CGFloat
 
    var body: some View {
        let u = min(W, H)
        let pad: CGFloat = 8
        let cornerBtnW = W * 0.215
        let cornerBtnH = max(H * 0.13, 34)

        let handCardW = min(u * 0.060, 22)
        let handCardH = handCardW * 1.42
        let commCardW = min(u * 0.074, 26)
        let commCardH = commCardW * 1.42

        let chipFont = u * 0.031
        let betFont  = u * 0.030
        let potFont  = u * 0.050
        let stageFont = u * 0.038
        let btnFont  = u * 0.038

        let cx = W / 2
        let cy = H / 2

        // 座位尺寸：所有 6 名玩家（含人类）统一为 78×58 @322，发牌区域尺寸完全一致。
        let seatW      = handCardW * 2 + u * 0.150      // ≈87@322（更宽，容纳四位下注）
        let seatH      = handCardH + u * 0.112           // ≈62@322（更高，容纳四位下注药丸）

        // 6 个屏幕锚点（椭圆牌桌环，对齐设计稿）：
        // 0=顶中 1=右上 2=右下 3=底中(你) 4=左下 5=左上
        let anchors: [CGPoint] = [
            CGPoint(x: cx,       y: H * 0.185),  // 顶中
            CGPoint(x: W * 0.855, y: H * 0.375),  // 右上
            CGPoint(x: W * 0.855, y: H * 0.665),  // 右下
            CGPoint(x: cx,       y: H * 0.78),   // 底中（你）—上移给底部加注滑杆让出空间，避免重叠
            CGPoint(x: W * 0.145, y: H * 0.665),  // 左下
            CGPoint(x: W * 0.145, y: H * 0.375)   // 左上
        ]

        // 玩家→锚点：人类固定底中，其余 5 名 AI 沿椭圆环铺开。
        let seatCenters = pokerSeatCenters(in: game, anchors: anchors)



        let sText = stageText(for: game.stage)
        let isHumanTurn = game.currentPlayerIndex == 0
            && !game.players[0].folded
            && !game.players[0].isAllIn
            && game.stage != .handover
        let toCall = game.toCall(for: 0)

        ZStack {
            // 透明背景：德州扑克板不再自己绘制底色，透出 widget 容器的系统默认
            // 渐变底，与整个小组件背景统一（containerBackground 已设为 Color.clear）。
            Color.clear

            // 6 个边缘座位
            ForEach(0..<6, id: \.self) { i in
                let p = game.players[i]
                SeatNode(player: p, index: i,
                         isCurrent: game.currentPlayerIndex == i && game.stage != .handover,
                         reveal: p.isHuman || game.stage == .handover,
                         center: seatCenters[i],
                         seatW: seatW, seatH: seatH,
                         cardSize: CGSize(width: handCardW, height: handCardH),
                         chipFont: chipFont, betFont: betFont,
                         betText: betLabel(for: i, in: game),
                         blindText: blindLabel(for: i, in: game),
                         isWinner: game.winnerIndices.contains(i),
                         cornerOnRight: seatCenters[i].x < W * 0.28,
                         isHumanTurn: isHumanTurn && i == 0,
                         actionBadge: actionBadgeText(for: i, in: game),
                         thinkingBadge: thinkingBadgeText(for: i, in: game))
            }

            // 中央垂直堆叠：阶段小标（非结束局）→ 底池 → 公共牌
            VStack(spacing: 4) {
                if !sText.isEmpty && game.stage != .handover {
                    Text(sText)
                        .font(.system(size: stageFont, weight: .bold, design: .rounded))
                        .foregroundStyle(FlatTheme.badgeText)
                        .padding(.horizontal, 7).padding(.vertical, 1.5)
                        .background(Capsule().fill(FlatTheme.chipGold))
                }
                if game.pot > 0 {
                    Text("底池 \(game.pot)")
                        .font(.system(size: potFont, weight: .bold, design: .rounded))
                        .foregroundStyle(FlatTheme.potText)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .padding(.horizontal, 10).padding(.vertical, 3)
                        .background(Capsule().fill(FlatTheme.potBg))
                        .id("pot-\(game.pot)")
                        .transition(.scale(scale: 0.7).combined(with: .opacity))
                        .animation(.spring(response: 0.28, dampingFraction: 0.65),
                                   value: game.pot)
                }
                CommunityView(cards: game.community,
                              cardSize: CGSize(width: commCardW, height: commCardH))
            }
            .position(x: cx, y: cy)

            // 四角操作按钮
            if game.stage == .handover {
                CornerActionButton(label: "下一手", en: "NEXT",
                                   textColor: FlatTheme.raiseText,
                                   fill: FlatTheme.btnBg,
                                   kind: kind, action: .deal,
                                   btnW: cornerBtnW * 1.4, btnH: 34,
                                   btnFont: btnFont)
                    .position(x: cx, y: H - 22)
            } else if isHumanTurn {
                // 四角按钮在 X / Y 方向均镜像对齐：上沿与下沿到边缘的内边距相同。
                let insetY = pad + cornerBtnH / 2
                let topY = insetY
                let botY = H - insetY
                // 左上：全押
                CornerActionButton(label: "全押", en: "ALL IN",
                                   textColor: FlatTheme.foldText,
                                   fill: FlatTheme.btnBg,
                                   kind: kind, action: .allIn,
                                   btnW: cornerBtnW, btnH: cornerBtnH,
                                   btnFont: btnFont)
                    .position(x: pad + cornerBtnW / 2 + 2, y: topY)
                // 右上：跟注 / 过牌（二者逻辑互斥，合并为一个按钮）
                CornerActionButton(
                    label: toCall > 0 ? "跟注" : "过牌",
                    en: toCall > 0 ? "CALL" : "CHECK",
                    textColor: toCall > 0 ? FlatTheme.callText : FlatTheme.checkText,
                    fill: FlatTheme.btnBg,
                    kind: kind,
                    action: toCall > 0 ? .call : .check,
                    btnW: cornerBtnW, btnH: cornerBtnH,
                    btnFont: btnFont)
                    .position(x: W - pad - cornerBtnW / 2 - 2, y: topY)
                // 左下：加注
                CornerActionButton(label: "加注", en: "RAISE",
                                   textColor: FlatTheme.raiseText,
                                   fill: FlatTheme.btnBg,
                                   kind: kind, action: .raise,
                                   btnW: cornerBtnW, btnH: cornerBtnH,
                                   btnFont: btnFont)
                    .position(x: pad + cornerBtnW / 2 + 2, y: botY)
                // 右下：弃牌
                CornerActionButton(label: "弃牌", en: "FOLD",
                                   textColor: FlatTheme.foldText,
                                   fill: FlatTheme.btnBg,
                                   kind: kind, action: .fold,
                                   btnW: cornerBtnW, btnH: cornerBtnH,
                                   btnFont: btnFont)
                    .position(x: W - pad - cornerBtnW / 2 - 2, y: botY)
                // 加注滑杆：底部中央，位于人类座位下方，最大值 = 当前玩家剩余筹码
                RaiseSliderView(game: game, kind: kind,
                                sliderW: W - 2 * (pad + cornerBtnW + 8),
                                sliderH: 12, font: btnFont * 0.92)
                    .position(x: cx, y: H - 14)
            } else {
                Text("等待其他玩家…")
                    .font(.system(size: btnFont * 0.9))
                    .foregroundStyle(FlatTheme.waitText)
                    .position(x: cx, y: H - 18)
            }

            // 整场对局结束的胜负横幅（与每局「赢」标签并存，明确谁赢下全场）
            if let mr = game.matchResult {
                Text(mr == .win ? "🏆 你赢下全场" : mr == .lose ? "电脑赢下全场" : "全场结束 · 平局")
                    .font(.system(size: potFont * 0.92, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .padding(.horizontal, 14).padding(.vertical, 6)
                    .background(Capsule().fill(FlatTheme.potBg))
                    .position(x: cx, y: cy)
            }
        }
        .frame(width: W, height: H)
        // 移除 .clipped()：让 widget 容器的圆角遮罩自动裁剪，避免矩形裁剪在
        // 圆角处露出 containerBackground 产生边缘渐变。
    }
}

// MARK: - MEDIUM 布局（保留椭圆牌桌 + 6 环座位 + 底部按钮条；按钮换成新白底彩字风格）

private struct PokerMediumBoard: View {
    let game: PokerGame
    let kind: String
    let W, H: CGFloat

    var body: some View {
        let pad: CGFloat = 6
        let controlH = min(max(H * 0.26, 50), 92)
        let fieldTop = pad
        let fieldBottom = H - controlH - pad
        let fieldW = max(W - 2 * pad, 1)
        let fieldH = max(fieldBottom - fieldTop, 1)
        let cx = W / 2
        let cy = fieldTop + fieldH / 2
        let u = min(W, H)

        let chipFont = u * 0.037
        let betFont  = u * 0.038
        let potFont  = u * 0.050
        let btnFont  = u * 0.042
        let nameFont = u * 0.044

        let cardW = min(u * 0.060, 26)
        let cardH = cardW * 1.42
        let commCardW = min(u * 0.072, 24)
        let commCardH = commCardW * 1.42

        // 紧凑座位（适配新 SeatNode 两行布局：身份+筹码 / 手牌+下注）
        let seatW = max(cardW * 2 + 24, 60)
        let seatH = cardH + 28
        let rx = max((fieldW / 2 - pad - seatW / 2) / 0.86, seatW * 0.6)
        let ry = max(fieldH / 2 - pad - seatH / 2, seatH * 0.6)

        let dx = rx * 0.86
        let dy = ry * 0.5
        let c0 = CGPoint(x: cx,      y: cy + ry)
        let c1 = CGPoint(x: cx - dx, y: cy + dy)
        let c2 = CGPoint(x: cx - dx, y: cy - dy)
        let c3 = CGPoint(x: cx,      y: cy - ry)
        let c4 = CGPoint(x: cx + dx, y: cy - dy)
        let c5 = CGPoint(x: cx + dx, y: cy + dy)
        let seatCenters = [c0, c1, c2, c3, c4, c5]

        ZStack {
            // 透明背景：与 Large 布局一致，透出系统默认渐变底，统一背景。
            Color.clear

            CommunityView(cards: game.community,
                          cardSize: CGSize(width: commCardW, height: commCardH))
                .position(x: cx, y: cy - commCardH * 0.10)

            // 阶段徽标 + 底池（沿用 medium 的金点 + 黑胶囊风格，对齐新令牌）
            VStack(spacing: 3) {
                let sText = stageText(for: game.stage)
                if !sText.isEmpty {
                    Text(sText)
                        .font(.system(size: potFont * 0.40,
                                      weight: .bold, design: .rounded))
                        .foregroundStyle(FlatTheme.badgeText)
                        .padding(.horizontal, 7).padding(.vertical, 1.5)
                        .background(Capsule().fill(FlatTheme.chipGold))
                }
                if game.pot > 0 {
                    Text("底池 \(game.pot)")
                        .font(.system(size: potFont, weight: .bold, design: .rounded))
                        .foregroundStyle(FlatTheme.potText)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .padding(.horizontal, 9).padding(.vertical, 3.5)
                        .background(Capsule().fill(FlatTheme.potBg))
                        .animation(.spring(response: 0.3, dampingFraction: 0.8),
                                   value: game.pot)
                }
            }
            .position(x: cx, y: cy + commCardH * 0.95)

            ForEach(0..<6, id: \.self) { i in
                let p = game.players[i]
                SeatNode(player: p, index: i,
                         isCurrent: game.currentPlayerIndex == i && game.stage != .handover,
                         reveal: p.isHuman || game.stage == .handover,
                         center: seatCenters[i],
                         seatW: seatW, seatH: seatH,
                         cardSize: CGSize(width: cardW, height: cardH),
                         chipFont: chipFont, betFont: betFont,
                         betText: betLabel(for: i, in: game),
                         blindText: blindLabel(for: i, in: game),
                         isWinner: game.winnerIndices.contains(i),
                         cornerOnRight: seatCenters[i].x < W * 0.30,
                         isHumanTurn: game.currentPlayerIndex == 0
                            && !game.players[0].folded
                            && !game.players[0].isAllIn
                            && game.stage != .handover
                            && i == 0,
                         actionBadge: actionBadgeText(for: i, in: game),
                         thinkingBadge: thinkingBadgeText(for: i, in: game))
            }

            // 底部控制条（按钮换成白底彩字胶囊）
            ControlBar(game: game, kind: kind, canvasW: W, canvasH: H,
                       controlH: controlH, pad: pad, btnFont: btnFont,
                       nameFont: nameFont)

            // 整场对局结束的胜负横幅（明确谁赢下全场）
            if let mr = game.matchResult {
                Text(mr == .win ? "🏆 你赢下全场" : mr == .lose ? "电脑赢下全场" : "全场结束 · 平局")
                    .font(.system(size: max(nameFont * 0.9, 13),
                                  weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .background(Capsule().fill(FlatTheme.potBg))
                    .position(x: cx, y: cy)
            }
        }
        .frame(width: W, height: H)
        // 移除 .clipped()：让 widget 容器的圆角遮罩自动裁剪。
    }
}

// MARK: - 底部操作条（medium 专用，按钮采用新白底彩字胶囊风格）

private struct ControlBar: View {
    let game: PokerGame
    let kind: String
    let canvasW: CGFloat
    let canvasH: CGFloat
    let controlH: CGFloat
    let pad: CGFloat
    let btnFont: CGFloat
    let nameFont: CGFloat

    var body: some View {
        let cyBar = canvasH - controlH / 2
        ZStack {
            Rectangle()
                .fill(Color.clear)
                .frame(width: canvasW, height: controlH)
                .position(x: canvasW / 2, y: cyBar)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(FlatTheme.seatBorder)
                        .frame(height: 1)
                }

            if game.stage == .handover {
                VStack(spacing: 3) {
                    if let info = game.winnerInfo {
                        Text(info)
                            .font(.system(size: nameFont * 0.92, weight: .semibold))
                            .foregroundStyle(FlatTheme.seatText)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .frame(maxWidth: canvasW - pad * 2)
                    }
                    Button(intent: WidgetTapIntent(kind: kind, action: .deal)) {
                        Text("下一手")
                            .font(.system(size: btnFont * 1.05,
                                          weight: .bold, design: .rounded))
                            .foregroundStyle(FlatTheme.raiseText)
                            .padding(.horizontal, canvasW * 0.08)
                            .padding(.vertical, controlH * 0.18)
                            .background(
                                Capsule().fill(FlatTheme.btnBg)
                                    .shadow(color: .black.opacity(0.28),
                                            radius: 2.5, y: 1.5)
                            )
                    }
                    .buttonStyle(.plain)
                }
                .position(x: canvasW / 2, y: cyBar)
            } else if game.currentPlayerIndex == 0
                        && !game.players[0].folded
                        && !game.players[0].isAllIn {
                let toCall = game.toCall(for: 0)
                let spacing = min(canvasW * 0.02, 8)
                let btnW = (canvasW - 2 * pad - 3 * spacing) / 4
                let btnH = controlH * 0.50
                VStack(spacing: 3) {
                    // 加注滑杆（最大值 = 当前玩家剩余筹码）
                    RaiseSliderView(game: game, kind: kind,
                                    sliderW: canvasW - 2 * pad - 10,
                                    sliderH: 8,
                                    font: max(btnFont * 0.9, 11))
                    HStack(spacing: spacing) {
                        CornerActionButton(label: "弃牌", en: "FOLD",
                                           textColor: FlatTheme.foldText,
                                           fill: FlatTheme.btnBg,
                                           kind: kind, action: .fold,
                                           btnW: btnW, btnH: btnH, btnFont: btnFont)
                        CornerActionButton(
                            label: toCall > 0 ? "跟注" : "过牌",
                            en: toCall > 0 ? "CALL" : "CHECK",
                            textColor: toCall > 0 ? FlatTheme.callText : FlatTheme.checkText,
                            fill: FlatTheme.btnBg,
                            kind: kind,
                            action: toCall > 0 ? .call : .check,
                            btnW: btnW, btnH: btnH, btnFont: btnFont)
                        CornerActionButton(label: "加注", en: "RAISE",
                                           textColor: FlatTheme.raiseText,
                                           fill: FlatTheme.btnBg,
                                           kind: kind, action: .raise,
                                           btnW: btnW, btnH: btnH, btnFont: btnFont)
                        CornerActionButton(label: "全押", en: "ALL IN",
                                           textColor: FlatTheme.foldText,
                                           fill: FlatTheme.btnBg,
                                           kind: kind, action: .allIn,
                                           btnW: btnW, btnH: btnH, btnFont: btnFont)
                    }
                    .frame(width: canvasW - 2 * pad)
                }
                .frame(width: canvasW - 2 * pad)
                .position(x: canvasW / 2, y: cyBar)
            } else {
                Text("等待其他玩家…")
                    .font(.system(size: btnFont * 0.95))
                    .foregroundStyle(FlatTheme.waitText)
                    .position(x: canvasW / 2, y: cyBar)
            }
        }
        .frame(width: canvasW, height: canvasH)
    }
}

// MARK: - 操作按钮（白底胶囊 + 彩色文字 + 阴影，对齐 Figma 设计稿）

private struct CornerActionButton: View {
    let label: String
    let en: String
    let textColor: Color
    let fill: Color
    let kind: String
    let action: WidgetAction
    let btnW: CGFloat
    let btnH: CGFloat
    let btnFont: CGFloat

    var body: some View {
        Button(intent: WidgetTapIntent(kind: kind, action: action)) {
            VStack(spacing: -1) {
                Text(label)
                    .font(.system(size: btnFont, weight: .bold, design: .rounded))
                    .foregroundStyle(textColor)
                    .lineLimit(1).minimumScaleFactor(0.6)
                Text(en)
                    .font(.system(size: btnFont * 0.58,
                                  weight: .semibold, design: .rounded))
                    .foregroundStyle(textColor.opacity(0.88))
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
            .frame(width: btnW, height: btnH)
            .background(
                Capsule()
                    .fill(fill)
                    .shadow(color: .black.opacity(0.30),
                            radius: 3, x: 0, y: 2.5)
            )
        }
        .buttonStyle(.plain)
    }
}

/// 加注滑杆（分段可点）：每段对应一个加注增量，已选段高亮。
/// 取值范围 = [最小合法加注增量, 当前玩家剩余全部筹码]，最大值为剩余筹码。
private struct RaiseSliderView: View {
    let game: PokerGame
    let kind: String
    let sliderW: CGFloat
    let sliderH: CGFloat
    let font: CGFloat
    let segments = 16

    var body: some View {
        let (lo, hi) = game.raiseAmountBounds()
        let sliderValue = (game.pendingRaise >= lo && game.pendingRaise <= hi)
            ? game.pendingRaise : lo
        let span = max(1, hi - lo)
        let segW = (sliderW - CGFloat(segments - 1) * 2) / CGFloat(segments)
        VStack(spacing: 2) {
            Text("加注 ＋\(sliderValue)")
                .font(.system(size: font, weight: .bold, design: .rounded))
                .foregroundStyle(FlatTheme.raiseText)
                .lineLimit(1).minimumScaleFactor(0.55)
                .frame(maxWidth: sliderW)
            HStack(spacing: 2) {
                ForEach(0..<segments, id: \.self) { k in
                    let frac = Double(k) / Double(segments - 1)
                    let amt = lo + Int(Double(span) * frac)
                    let filled = amt <= sliderValue
                    Button(intent: WidgetTapIntent(kind: kind, action: .raiseTo, raiseValue: Double(amt))) {
                        Capsule()
                            .fill(filled ? FlatTheme.raiseText : Color.white.opacity(0.22))
                            .frame(width: segW, height: sliderH)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(width: sliderW, height: sliderH)
        }
    }
}

// MARK: - 紧凑座位卡（左：手牌；右：金色筹码 + 下注；大小盲标记 + 你标签）

fileprivate struct SeatNode: View {
    let player: PokerPlayer
    let index: Int
    let isCurrent: Bool
    let reveal: Bool
    let center: CGPoint
    let seatW: CGFloat
    let seatH: CGFloat
    let cardSize: CGSize
    let chipFont: CGFloat
    let betFont: CGFloat
    let betText: String?
    let blindText: String?
    let isWinner: Bool
    let cornerOnRight: Bool
    let isHumanTurn: Bool
    /// 最近一次行动的动作徽标文案（如「跟注 40」）；nil 不显示。
    let actionBadge: String?
    /// 「思考中…」徽标：轮到该电脑玩家行动但尚未行动时显示。
    let thinkingBadge: String?

    private var identity: Color { Color(hex: UInt32(player.seatHex)) }

    /// 角落状态徽标文案：赢 > 弃牌 > 全押。
    private var statusText: String? {
        if isWinner { return "赢" }
        if player.folded { return "弃牌" }
        if player.isAllIn { return "ALL IN" }
        return nil
    }
    private var statusColor: Color {
        if isWinner { return FlatTheme.raiseText }
        return FlatTheme.foldText
    }

    /// 左上角圆形身份标签文案：人类为「你」，电脑玩家依次为 A~E（按座位索引 1..5）。
    /// 所有 6 名玩家的座位底部颜色（seatBg）保持统一，身份仅靠该圆形章区分。
    private var idLabel: String {
        if player.isHuman { return "你" }
        // AI 玩家索引 1..5 → A..E
        return String(Character(UnicodeScalar(64 + index)!))
    }

    private var idBadge: some View {
        Text(idLabel)
            .font(.system(size: chipFont * 0.95, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: chipFont * 2.0, height: chipFont * 2.0)
            .background(Circle().fill(identity))
            .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 1))
    }

    var body: some View {
        ZStack {
            // 座位主体（牌面 + 下注）：按玩家状态动态着色（见 seatBackgroundColor），弃牌时底色变浅以清晰反馈。
            Group {
                // 座位底色：按玩家状态动态分级（已行动/未行动/已弃牌），提供清晰的状态反馈。
                // 注：座位不绘制任何描边线圈（白色/金色环、庄家徽标均已去除）。
                RoundedRectangle(cornerRadius: FlatTheme.seatR, style: .continuous)
                    .fill(seatBackgroundColor(for: player))
                    .frame(width: seatW, height: seatH)
                    // 当前行动者金色描边：轮到谁行动一眼可辨（配合逐帧动画使用）。
                    .overlay(
                        RoundedRectangle(cornerRadius: FlatTheme.seatR, style: .continuous)
                            .stroke(FlatTheme.chipGold,
                                    lineWidth: (isCurrent && !player.folded && !player.isAllIn) ? 1.8 : 0)
                            .animation(.spring(response: 0.30, dampingFraction: 0.8), value: isCurrent)
                    )

                // 2×2 网格（上排=身份 + 筹码，下排=手牌 + 下注）
                VStack(spacing: seatH * 0.12) {
                    // 上排：左=圆形身份章（你 / A~E），右=金色筹码
                    HStack(spacing: 3) {
                        idBadge
                        Spacer(minLength: 0)
                        Text(formatChips(player.chips))
                            .font(.system(size: chipFont, weight: .bold, design: .rounded))
                            .foregroundStyle(FlatTheme.badgeText)
                            .lineLimit(1).minimumScaleFactor(0.6)
                            .padding(.horizontal, 6).padding(.vertical, 1.5)
                            .background(Capsule().fill(FlatTheme.chipGold))
                            .id("seat-chip-\(player.chips)")
                            .transition(.scale(scale: 0.8).combined(with: .opacity))
                            .animation(.spring(response: 0.30, dampingFraction: 0.8),
                                       value: player.chips)
                    }

                    // 下排：左=两张手牌（并列微间距），右=下注
                    HStack(spacing: cardSize.width * 0.12) {
                        HStack(spacing: cardSize.width * 0.12) {
                            ForEach(0..<2, id: \.self) { idx in
                                if (reveal || player.isHuman), idx < player.hand.count {
                                    PokerCardView(card: player.hand[idx], size: cardSize)
                                } else {
                                    PokerCardBack(size: cardSize)
                                }
                            }
                        }
                        .transition(.scale(scale: 0.85).combined(with: .opacity))
                        .animation(.spring(response: 0.32, dampingFraction: 0.85),
                                   value: reveal)

                        Spacer(minLength: 0)
                        if let bet = betText {
                            Text(bet)
                                .font(.system(size: betFont, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .lineLimit(1).minimumScaleFactor(0.55)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Capsule().fill(FlatTheme.betPillBg))
                                .id("seat-bet-\(bet)")
                                .transition(.scale(scale: 0.85).combined(with: .opacity))
                                .animation(.spring(response: 0.30, dampingFraction: 0.8),
                                           value: bet)
                        }
                    }
                }
                .padding(EdgeInsets(top: seatH * 0.08, leading: 6, bottom: seatH * 0.06, trailing: 6))
                .frame(width: seatW, height: seatH, alignment: .center)
            }

            // 大小盲注 + 状态（弃牌 / 全押 / 赢）统一置于发牌区域正上方居中：
            // 颜色编码让大小盲注一眼可辨，弃牌等状态清晰对应到具体玩家。
            // 位置：座位水平正中（seatW/2）、垂直紧贴座位上沿（让徽标压在牌面上方），
            // 确保一眼就能对应到是哪个玩家的状态。
            VStack(spacing: 2) {
                if let blind = blindText {
                    Text(blind)
                        .font(.system(size: max(betFont * 1.05, 11), weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .padding(.horizontal, 6).padding(.vertical, 1.5)
                        .background(Capsule().fill(blindColor(for: blind)))
                        .shadow(color: .black.opacity(0.35), radius: 1.5, y: 0.5)
                }
                // 「思考中…」徽标：当前轮到的电脑玩家，逐帧动画的等待节奏来源。
                if let thinking = thinkingBadge {
                    Text(thinking)
                        .font(.system(size: max(betFont * 0.92, 10), weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .padding(.horizontal, 6).padding(.vertical, 1.5)
                        .background(Capsule().fill(FlatTheme.callText.opacity(0.92)))
                        .shadow(color: .black.opacity(0.35), radius: 1.5, y: 0.5)
                        .id("thinking-\(index)-\(thinking)")
                        .transition(.scale(scale: 0.85).combined(with: .opacity))
                        .animation(.spring(response: 0.30, dampingFraction: 0.8),
                                   value: thinking)
                }
                // 最近行动徽标：跟注 / 加注到 / 过牌……随逐帧动画在座位间移动。
                if let action = actionBadge {
                    Text(action)
                        .font(.system(size: max(betFont * 0.95, 10), weight: .bold, design: .rounded))
                        .foregroundStyle(action.hasPrefix("全下") ? FlatTheme.badgeText : .white)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .padding(.horizontal, 6).padding(.vertical, 1.5)
                        .background(Capsule().fill(actionBadgeColor(for: action)))
                        .shadow(color: .black.opacity(0.35), radius: 1.5, y: 0.5)
                        .id("action-\(index)-\(action)")
                        .transition(.scale(scale: 0.85).combined(with: .opacity))
                        .animation(.spring(response: 0.30, dampingFraction: 0.8),
                                   value: action)
                }
                if let status = statusText {
                    // 弃牌状态字号略大、底色更深，确保一眼可辨是哪个玩家弃牌。
                    let isFold = (status == "弃牌")
                    Text(status)
                        .font(.system(size: max(betFont * (isFold ? 1.10 : 0.95), isFold ? 12 : 10),
                                      weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .padding(.horizontal, isFold ? 7 : 5).padding(.vertical, 1.5)
                        .background(Capsule().fill(statusColor))
                        .shadow(color: .black.opacity(0.40), radius: 2, y: 0.8)
                }
            }
            // 放到座位正上方居中：用 offset 相对于 ZStack 中心向上偏移，
            // 使徽标底边紧贴座位顶边（seatH/2 到顶边 + 徽标自身约 seatH*0.3 的高度）。
            .offset(x: 0, y: -seatH * 0.5 - seatH * 0.18)
        }
        .frame(width: seatW, height: seatH)
        .position(center)
    }
}

// MARK: - 公共牌（中央摊开 5 张）

fileprivate struct CommunityView: View {
    let cards: [Card]
    let cardSize: CGSize
    var body: some View {
        HStack(spacing: cardSize.width * 0.08) {
            ForEach(0..<5, id: \.self) { i in
                Group {
                    if i < cards.count {
                        PokerCardView(card: cards[i], size: cardSize)
                    } else {
                        RoundedRectangle(cornerRadius: FlatTheme.cardR,
                                         style: .continuous)
                            .stroke(Color.white.opacity(0.40), lineWidth: 1)
                            .frame(width: cardSize.width,
                                   height: cardSize.height)
                    }
                }
                .transition(.scale(scale: 0.85).combined(with: .opacity))
                .animation(.spring(response: 0.32, dampingFraction: 0.85)
                            .delay(Double(i) * 0.06),
                           value: cards.count)
            }
        }
    }
}

// MARK: - 单张牌面

fileprivate struct PokerCardView: View {
    let card: Card
    var size: CGSize = CGSize(width: 34, height: 48)

    private var ink: Color {
        card.suit.isRed ? FlatTheme.inkRed : FlatTheme.inkBlack
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: FlatTheme.cardR, style: .continuous)
                .fill(FlatTheme.cardFace)
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 0) {
                    VStack(alignment: .leading, spacing: -1) {
                        Text(card.rank.label)
                            .font(.system(size: size.height * 0.28,
                                          weight: .bold, design: .rounded))
                        Text(card.suit.symbol)
                            .font(.system(size: size.height * 0.22))
                    }
                    .foregroundStyle(ink)
                    Spacer(minLength: 0)
                }
                Spacer(minLength: 0)
                Text(card.suit.symbol)
                    .font(.system(size: size.height * 0.50, weight: .bold))
                    .foregroundStyle(ink)
                Spacer(minLength: 0)
            }
            .padding(EdgeInsets(top: 2.5, leading: 3.5, bottom: 2, trailing: 3.5))
        }
        .overlay(
            RoundedRectangle(cornerRadius: FlatTheme.cardR, style: .continuous)
                .stroke(FlatTheme.cardBorder, lineWidth: 0.8)
        )
        .shadow(color: .black.opacity(0.22), radius: 1.5, x: 0, y: 1)
        .frame(width: size.width, height: size.height)
    }
}

// MARK: - 牌背（对角交叉纹路）

fileprivate struct PokerCardBack: View {
    var size: CGSize = CGSize(width: 28, height: 40)
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: FlatTheme.cardR, style: .continuous)
                .fill(FlatTheme.cardBackFill)
            // 用 GeometryReader 让交叉线与内框始终贴合实际渲染尺寸，
            // 避免原先硬编码 size 坐标叠加 .padding 造成的错位。
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                Path { p in
                    p.move(to: CGPoint(x: 3, y: 3))
                    p.addLine(to: CGPoint(x: w - 3, y: h - 3))
                    p.move(to: CGPoint(x: w - 3, y: 3))
                    p.addLine(to: CGPoint(x: 3, y: h - 3))
                }
                .stroke(FlatTheme.cardBackLine,
                        style: StrokeStyle(lineWidth: 0.8, lineCap: .round))
            }
        }
        .shadow(color: .black.opacity(0.22), radius: 1.5, x: 0, y: 1)
        .frame(width: size.width, height: size.height)
    }
}

// MARK: - Color 扩展

fileprivate extension Color {
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }
}

// MARK: - 设计令牌（对齐 Ardot 设计稿「德州扑克 iOS 大号小组件 322」）

private enum FlatTheme {
    // 牌面
    static let cardFace      = Color(hex: 0xFFFFFF)
    static let cardBorder    = Color(hex: 0xE2E8F0)
    static let inkRed        = Color(hex: 0xD44A3B)
    static let inkBlack      = Color(hex: 0x1C1C1E)
    static let cardBackFill  = Color(hex: 0x52659C)
    static let cardBackLine  = Color(hex: 0x6B7FA8)

    // 筹码 / 徽标金（Figma 精确值 #F9D849）
    static let chipGold      = Color(hex: 0xF9D849)
    static let badgeText     = Color(hex: 0x1A1A1A)

    // 底池胶囊：近黑底 + 金字
    static let potBg         = Color(hex: 0x040B09)
    static let potText       = Color(hex: 0xF9D849)

    // 座位底色按状态分级（绿色系：深 → 浅），三档对比明显：
    static let seatBgActive  = Color(hex: 0x0A4A2A).opacity(0.90)  // 较深：已行动且在局（仍在游戏）
    static let seatBgPending = Color(hex: 0x228C56).opacity(0.48)  // 中等：未行动、未弃牌
    static let seatBgFolded  = Color(hex: 0xA9D6BC).opacity(0.18)  // 明显变浅：已弃牌
    // 大小盲注徽标底色（颜色编码：小盲亮蓝 / 大盲亮粉红，一眼分辨）
    static let sbBg          = Color(hex: 0x38BDF8)
    static let bbBg          = Color(hex: 0xFB7185)
    static let seatBorder    = Color(hex: 0x3DA06A).opacity(0.6)
    static let seatText      = Color(hex: 0xE0E6E2)
    static let betPillBg     = Color.black.opacity(0.55)
    static let waitText      = Color(hex: 0x8FA39A)

    // 操作按钮（Figma 设计稿：白底胶囊 + 彩色文字 + 阴影 0,3,8,0 @30%）
    static let btnBg         = Color(hex: 0xFFFFFF)
    static let checkText     = Color(hex: 0x1C1C1E)
    static let callText      = Color(hex: 0x0A84FF)
    static let raiseText     = Color(hex: 0x34C759)
    static let foldText      = Color(hex: 0xFF3B30)

    static let cardR: CGFloat = 6
    static let seatR: CGFloat = 10
}
