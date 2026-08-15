import SwiftUI

public struct PokerTemplate: WidgetGameTemplate {
    public let kind = "poker"
    public let displayName = "德州扑克"
    public let description = "1 人 vs 5 AI 人机对战"
    public let rows = 1
    public let cols = 1
    public let accentColor = Color(hex: 0x6DEEB6)
    public static let widgetBackground = Color(hex: 0x162D25)

    public func initialState() -> PokerGame { PokerGame() }

    public func applyTap(_ state: inout PokerGame, at position: GridPosition) -> TapResult {
        return .rejected
    }

    public func applyIntentAction(_ state: inout PokerGame, action: WidgetAction) -> TapResult {
        switch action {
        case .fold:  state.applyHumanMove(.fold)
        case .check: state.applyHumanMove(.check)
        case .call:  state.applyHumanMove(.call)
        case .raise: state.applyHumanMove(.raise)
        case .allIn: state.applyHumanMove(.allIn)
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
        )
    }
}

/// 座位身份徽标：仅庄家显示「D」小圆章（盲注信息改由下注药丸以 SB/BB 标注）。
fileprivate func pokerBadge(for i: Int, in game: PokerGame) -> String? {
    return i == game.dealerIndex ? "D" : nil
}

/// 下注/盲注药丸文案：翻牌前对盲注座位标注 SB/BB，其余显示本轮回合下注额。
fileprivate func betLabel(for i: Int, in game: PokerGame) -> String? {
    let p = game.players[i]
    guard p.betThisRound > 0 else { return nil }
    if game.stage == .preflop {
        if i == game.smallBlindIndex, p.betThisRound == PokerGame.smallBlind {
            return "SB\(p.betThisRound)"
        }
        if i == game.bigBlindIndex, p.betThisRound == PokerGame.bigBlind {
            return "BB\(p.betThisRound)"
        }
    }
    return "\(p.betThisRound)"
}

/// 把筹码数字格式化为设计稿样式（1.5k / 980）。
fileprivate func formatChips(_ n: Int) -> String {
    if n >= 1000 {
        let v = Double(n) / 1000.0
        return v >= 10 ? "\(Int(v))k" : String(format: "%.1fk", v)
    }
    return "\(n)"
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

/// 计算每个玩家座位的屏幕锚点：人类固定底中(锚点3)，其余 5 名 AI 沿椭圆环（自顶中庄家起顺时针）
/// 填入 顶中→右上→右下→左下→左上，贴合设计稿「人类居下、庄家居顶、其余沿左右两侧」的椭圆牌桌。
fileprivate func pokerSeatCenters(in game: PokerGame, anchors: [CGPoint]) -> [CGPoint] {
    let humanIdx = game.players.firstIndex(where: { $0.isHuman }) ?? 0
    var centers = Array(repeating: CGPoint.zero, count: 6)
    centers[humanIdx] = anchors[3]
    let aiAnchors = [0, 1, 2, 4, 5]
    let aiOrder = (0..<6).filter { $0 != humanIdx }
        .sorted { (a, b) -> Bool in
            let oa = (a - game.dealerIndex + 6) % 6
            let ob = (b - game.dealerIndex + 6) % 6
            return oa < ob
        }
    for (k, ai) in aiOrder.enumerated() {
        centers[ai] = anchors[aiAnchors[k]]
    }
    return centers
}

// MARK: - LARGE 布局（设计稿「德州扑克 iOS 大号小组件 322」：
//             人类固定底中、庄家居顶中、四角座位环绕、四角操作按钮、中央底池+公共牌）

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

        let chipFont = u * 0.028
        let betFont  = u * 0.024
        let potFont  = u * 0.046
        let stageFont = u * 0.034
        let btnFont  = u * 0.034

        let cx = W / 2
        let cy = H / 2

        // 座位尺寸：严格对齐设计稿（AI 座位 78×58 @322，人类座位更宽 150×58）。
        let seatW      = handCardW * 2 + u * 0.124      // ≈78@322
        let seatH      = handCardH + u * 0.096           // ≈58@322
        let humanSeatW = seatW * 1.92                     // ≈150@322

        // 6 个屏幕锚点（椭圆牌桌环，对齐设计稿）：
        // 0=顶中(庄家) 1=右上 2=右下 3=底中(你) 4=左下 5=左上
        let anchors: [CGPoint] = [
            CGPoint(x: cx,       y: H * 0.185),  // 顶中
            CGPoint(x: W * 0.855, y: H * 0.375),  // 右上
            CGPoint(x: W * 0.855, y: H * 0.665),  // 右下
            CGPoint(x: cx,       y: H * 0.885),  // 底中（你）
            CGPoint(x: W * 0.145, y: H * 0.665),  // 左下
            CGPoint(x: W * 0.145, y: H * 0.375)   // 左上
        ]

        // 玩家→锚点：人类固定底中，其余 5 名 AI 沿椭圆环铺开。
        let seatCenters = pokerSeatCenters(in: game, anchors: anchors)

        // 牌桌椭圆台面：略小于座位环，使座位恰好坐落在台面边缘（设计稿牌桌隐喻）。
        let tableRX = W * 0.33
        let tableRY = H * 0.33

        let sText = stageText(for: game.stage)
        let isHumanTurn = game.currentPlayerIndex == 0
            && !game.players[0].folded
            && !game.players[0].isAllIn
            && game.stage != .handover
        let toCall = game.toCall(for: 0)
        let statusText = isHumanTurn ? "行动"
            : (game.stage == .handover ? "摊牌" : "等待中…")
        let statusColor: Color = isHumanTurn ? FlatTheme.chipGold
            : (game.stage == .handover ? FlatTheme.chipGold : FlatTheme.seatBg)

        ZStack {
            // 牌桌底色 + 中心径向高光
            FlatTheme.widgetFelt
            RadialGradient(
                colors: [FlatTheme.feltHighlight.opacity(0.95),
                         FlatTheme.feltHighlight.opacity(0.0)],
                center: .center,
                startRadius: 0,
                endRadius: u * 0.40
            )

            // 牌桌椭圆台面 + 描边，强化「牌桌」隐喻（呼应 medium 设计）
            Ellipse()
                .fill(FlatTheme.feltGreen)
                .frame(width: tableRX * 2, height: tableRY * 2)
                .position(x: cx, y: cy)
            Ellipse()
                .stroke(FlatTheme.feltBorder, lineWidth: 2.5)
                .frame(width: tableRX * 2, height: tableRY * 2)
                .position(x: cx, y: cy)

            // 边缘暗角，增强纵深感
            RadialGradient(
                colors: [Color.clear, Color.black.opacity(0.35)],
                center: .center,
                startRadius: u * 0.28,
                endRadius: u * 0.55
            )

            // 6 个边缘座位
            ForEach(0..<6, id: \.self) { i in
                let p = game.players[i]
                SeatNode(player: p, index: i,
                         isCurrent: game.currentPlayerIndex == i,
                         reveal: p.isHuman || game.stage == .handover,
                         center: seatCenters[i],
                         seatW: p.isHuman ? humanSeatW : seatW, seatH: seatH,
                         cardSize: CGSize(width: handCardW, height: handCardH),
                         chipFont: chipFont, betFont: betFont,
                         badge: pokerBadge(for: i, in: game),
                         betText: betLabel(for: i, in: game),
                         isHumanTurn: isHumanTurn && i == 0)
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

            // 顶部居中状态徽标（行动 / 摊牌 / 等待），还原设计稿「行动」金色胶囊
            Text(statusText)
                .font(.system(size: stageFont * 1.05, weight: .bold, design: .rounded))
                .foregroundStyle(isHumanTurn ? FlatTheme.badgeText : FlatTheme.seatText)
                .padding(.horizontal, 10).padding(.vertical, 3)
                .background(Capsule().fill(statusColor))
                .position(x: cx, y: max(H * 0.06, 14))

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
                CornerActionButton(label: "过牌", en: "CHECK",
                                   textColor: FlatTheme.checkText,
                                   fill: FlatTheme.btnBg,
                                   kind: kind, action: .check,
                                   btnW: cornerBtnW, btnH: cornerBtnH,
                                   btnFont: btnFont)
                    .position(x: pad + cornerBtnW / 2 + 2,
                              y: pad + cornerBtnH / 2 + 2)
                CornerActionButton(
                    label: toCall > 0 ? "跟注" : "过牌",
                    en: toCall > 0 ? "CALL" : "CHECK",
                    textColor: toCall > 0 ? FlatTheme.callText : FlatTheme.checkText,
                    fill: FlatTheme.btnBg,
                    kind: kind,
                    action: toCall > 0 ? .call : .check,
                    btnW: cornerBtnW, btnH: cornerBtnH,
                    btnFont: btnFont)
                    .position(x: W - pad - cornerBtnW / 2 - 2,
                              y: pad + cornerBtnH / 2 + 2)
                CornerActionButton(label: "加注", en: "RAISE",
                                   textColor: FlatTheme.raiseText,
                                   fill: FlatTheme.btnBg,
                                   kind: kind, action: .raise,
                                   btnW: cornerBtnW, btnH: cornerBtnH,
                                   btnFont: btnFont)
                    .position(x: pad + cornerBtnW / 2 + 2,
                              y: H - pad - cornerBtnH / 2 - 2)
                CornerActionButton(label: "弃牌", en: "FOLD",
                                   textColor: FlatTheme.foldText,
                                   fill: FlatTheme.btnBg,
                                   kind: kind, action: .fold,
                                   btnW: cornerBtnW, btnH: cornerBtnH,
                                   btnFont: btnFont)
                    .position(x: W - pad - cornerBtnW / 2 - 2,
                              y: H - pad - cornerBtnH / 2 - 2)
            } else {
                Text("等待其他玩家…")
                    .font(.system(size: btnFont * 0.9))
                    .foregroundStyle(FlatTheme.waitText)
                    .position(x: cx, y: H - 18)
            }
        }
        .frame(width: W, height: H)
        .clipped()
    }
}

// MARK: - MEDIUM 布局（保留椭圆牌桌 + 6 环座位 + 底部按钮条；按钮换成新白底彩字风格）

private struct PokerMediumBoard: View {
    let game: PokerGame
    let kind: String
    let W, H: CGFloat

    var body: some View {
        let pad: CGFloat = 6
        let controlH = min(max(H * 0.15, 30), 58)
        let fieldTop = pad
        let fieldBottom = H - controlH - pad
        let fieldW = max(W - 2 * pad, 1)
        let fieldH = max(fieldBottom - fieldTop, 1)
        let cx = W / 2
        let cy = fieldTop + fieldH / 2
        let u = min(W, H)

        let chipFont = u * 0.034
        let betFont  = u * 0.030
        let potFont  = u * 0.046
        let btnFont  = u * 0.038
        let nameFont = u * 0.040

        let cardW = min(u * 0.060, 26)
        let cardH = cardW * 1.42
        let commCardW = min(u * 0.072, 24)
        let commCardH = commCardW * 1.42

        // 紧凑座位（适配新 SeatNode 两行布局：身份+筹码 / 手牌+下注）
        let seatW = max(cardW * 2 + 22, 58)
        let seatH = cardH + 24
        let rx = max((fieldW / 2 - pad - seatW / 2) / 0.86, seatW * 0.6)
        let ry = max(fieldH / 2 - pad - seatH / 2, seatH * 0.6)
        let gap = min(u * 0.02, 10)
        let tableRX = max(rx - seatW / 2 - gap, commCardW * 2.6)
        let tableRY = max(ry - seatH / 2 - gap, commCardH * 1.1)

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
            FlatTheme.widgetFelt
            // 椭圆牌桌 + 描边（沿用原 medium 视觉）
            Ellipse()
                .fill(FlatTheme.feltGreen)
                .frame(width: tableRX * 2, height: tableRY * 2)
                .position(x: cx, y: cy)
            Ellipse()
                .stroke(FlatTheme.feltBorder, lineWidth: 3)
                .frame(width: tableRX * 2, height: tableRY * 2)
                .position(x: cx, y: cy)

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
                         isCurrent: game.currentPlayerIndex == i,
                         reveal: p.isHuman || game.stage == .handover,
                         center: seatCenters[i],
                         seatW: seatW, seatH: seatH,
                         cardSize: CGSize(width: cardW, height: cardH),
                         chipFont: chipFont, betFont: betFont,
                         badge: pokerBadge(for: i, in: game),
                         betText: betLabel(for: i, in: game),
                         isHumanTurn: game.currentPlayerIndex == 0
                            && !game.players[0].folded
                            && !game.players[0].isAllIn
                            && game.stage != .handover
                            && i == 0)
            }

            // 底部控制条（按钮换成白底彩字胶囊）
            ControlBar(game: game, kind: kind, canvasW: W, canvasH: H,
                       controlH: controlH, pad: pad, btnFont: btnFont,
                       nameFont: nameFont)
        }
        .frame(width: W, height: H)
        .clipped()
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
                .fill(FlatTheme.seatBg)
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
                let btnH = controlH * 0.62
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

// MARK: - 紧凑座位卡（左：手牌；右：金色筹码 + 下注/待行动；庄家章 + 你标签 + 金环）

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
    let badge: String?
    let betText: String?
    let isHumanTurn: Bool

    private var identity: Color { Color(hex: UInt32(player.seatHex)) }

    // 左上角身份标识：庄家章 / 你 / 名字（还原设计稿座位左上信息）
    private var identityMark: some View {
        Group {
            if let badge {
                Text(badge)
                    .font(.system(size: chipFont * 0.9, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(3)
                    .background(Circle().fill(identity))
            } else if player.isHuman {
                Text("你")
                    .font(.system(size: chipFont * 0.95, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 5).padding(.vertical, 1)
                    .background(Capsule().fill(identity))
            } else {
                Text(player.name)
                    .font(.system(size: chipFont * 0.95, weight: .medium, design: .rounded))
                    .foregroundStyle(FlatTheme.seatText)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
        }
    }

    var body: some View {
        ZStack {
            // 座位身份底色：玩家专属色，呼应设计稿「颜色区分玩家」
            RoundedRectangle(cornerRadius: FlatTheme.seatR, style: .continuous)
                .fill(identity.opacity(player.isHuman ? 0.22 : 0.12))
                .frame(width: seatW, height: seatH)
            if player.isHuman {
                RoundedRectangle(cornerRadius: FlatTheme.seatR, style: .continuous)
                    .stroke(FlatTheme.chipGold, lineWidth: 1.5)
                    .frame(width: seatW, height: seatH)
            }

            // 2×2 网格（还原设计稿：上排=身份 + 筹码，下排=手牌 + 下注/待行动）
            VStack(spacing: seatH * 0.12) {
                // 上排：左=身份（庄家D章 / 你 / 名字），右=金色筹码
                HStack(spacing: 3) {
                    identityMark
                    Spacer(minLength: 0)
                    Text(formatChips(player.chips))
                        .font(.system(size: chipFont, weight: .bold, design: .rounded))
                        .foregroundStyle(FlatTheme.badgeText)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .padding(.horizontal, 4).padding(.vertical, 1)
                        .background(Capsule().fill(FlatTheme.chipGold))
                        .id("seat-chip-\(player.chips)")
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                        .animation(.spring(response: 0.30, dampingFraction: 0.8),
                                   value: player.chips)
                }

                // 下排：左=两张手牌（并列微间距，还原设计稿），右=下注 / 待行动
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
                    if isHumanTurn && player.isHuman {
                        // 人类轮到行动：金色描边「待行动」徽标（设计稿）
                        Text("待行动")
                            .font(.system(size: betFont, weight: .bold, design: .rounded))
                            .foregroundStyle(FlatTheme.badgeText)
                            .lineLimit(1).minimumScaleFactor(0.6)
                            .padding(.horizontal, 4).padding(.vertical, 0.5)
                            .background(Capsule().fill(FlatTheme.chipGold))
                            .overlay(Capsule().stroke(FlatTheme.chipGold, lineWidth: 1.5))
                    } else if let bet = betText {
                        Text(bet)
                            .font(.system(size: betFont, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1).minimumScaleFactor(0.6)
                            .padding(.horizontal, 4).padding(.vertical, 0.5)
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

            // 当前行动者金环 + 光晕
            if isCurrent && !player.folded {
                RoundedRectangle(cornerRadius: FlatTheme.seatR + 2, style: .continuous)
                    .stroke(FlatTheme.chipGold, lineWidth: 1.6)
                    .frame(width: seatW + 4, height: seatH + 4)
                    .shadow(color: FlatTheme.chipGold.opacity(0.85), radius: 6, x: 0, y: 0)
                    .position(x: 0, y: 0)
            }

            // 弃牌 / 全押 状态
            if player.folded {
                Text("弃牌")
                    .font(.system(size: betFont, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 4).padding(.vertical, 1)
                    .background(Capsule().fill(FlatTheme.foldText))
                    .position(x: 0, y: 0)
            } else if player.isAllIn {
                Text("ALL IN")
                    .font(.system(size: betFont, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 4).padding(.vertical, 1)
                    .background(Capsule().fill(FlatTheme.foldText))
                    .position(x: 0, y: 0)
            }
        }
        .frame(width: seatW, height: seatH)
        .opacity(player.folded ? 0.45 : 1.0)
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
            Path { p in
                p.move(to: CGPoint(x: 3, y: 3))
                p.addLine(to: CGPoint(x: size.width - 3, y: size.height - 3))
                p.move(to: CGPoint(x: size.width - 3, y: 3))
                p.addLine(to: CGPoint(x: 3, y: size.height - 3))
            }
            .stroke(FlatTheme.cardBackLine,
                    style: StrokeStyle(lineWidth: 0.8, lineCap: .round))
            .padding(2)
            RoundedRectangle(cornerRadius: FlatTheme.cardR * 0.55,
                             style: .continuous)
                .stroke(FlatTheme.cardBackLine, lineWidth: 1)
                .padding(3)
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
    // 牌桌：深绿毡 + 中心径向高光
    static let widgetFelt    = Color(hex: 0x162D25)
    static let feltGreen     = Color(hex: 0x1A4A2C)
    static let feltBorder    = Color(hex: 0x2C613C)
    static let feltHighlight = Color(hex: 0x254A3C)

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

    // 座位
    static let seatBg        = Color(hex: 0x132821)
    static let seatBorder    = Color.white.opacity(0.14)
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
