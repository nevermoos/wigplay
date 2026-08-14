import SwiftUI

public struct PokerTemplate: WidgetGameTemplate {
    public let kind = "poker"
    public let displayName = "德州扑克"
    public let description = "1 人 vs 5 AI 人机对战"
    public let rows = 1
    public let cols = 1
    public let accentColor = Color(hex: 0x6DEEB6)
    public static let widgetBackground = Color(hex: 0xF2F3F5)

    public func initialState() -> PokerGame { PokerGame() }

    public func applyTap(_ state: inout PokerGame, at position: GridPosition) -> TapResult {
        return .rejected
    }

    public func applyIntentAction(_ state: inout PokerGame, action: WidgetAction) -> TapResult {
        switch action {
        case .fold:
            state.applyHumanMove(.fold)
        case .check:
            state.applyHumanMove(.check)
        case .call:
            state.applyHumanMove(.call)
        case .raise:
            state.applyHumanMove(.raise)
        case .allIn:
            state.applyHumanMove(.allIn)
        case .deal:
            state.startNextHand()
        default:
            return .rejected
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
                let pad: CGFloat = 6

                // 底部保留一条独立操作区；其余区域为牌桌区（始终相对真实画布居中）。
                let controlH = min(max(H * 0.15, 30), 58)
                let fieldTop = pad
                let fieldBottom = H - controlH - pad
                let fieldW = max(W - 2 * pad, 1)
                let fieldH = max(fieldBottom - fieldTop, 1)
                let cx = W / 2
                let cy = fieldTop + fieldH / 2

                let u = min(W, H)
                let nameFont = u * 0.040
                let chipFont = u * 0.034
                let betFont  = u * 0.030
                let potFont  = u * 0.046
                let btnFont  = u * 0.038

                let cardW = min(u * 0.060, 26)
                let cardH = cardW * 1.42
                let commCardW = min(u * 0.072, 24)
                let commCardH = commCardW * 1.42

                // 座位框内容 = 两张底牌 + 名字 + 筹码（下注状态改为座位外侧药丸，不占竖向空间）。
                let cardsW = 2 * cardW + cardW * 0.12
                // 座位信息行（名字 + 筹码）始终单行展示，避免竖向挤压与重叠。
                let infoLineH = max(nameFont, chipFont) * 1.15
                let seatContentH = cardH + 2 + infoLineH + 6
                // 不重叠约束：竖向相邻需 ry >= seatH；对角相邻需 rx*0.86 >= seatW。
                // 用 1.6 的系数留出呼吸间距。
                let maxSeatH = max((fieldH / 2 - pad) / 1.6, seatContentH)
                let maxSeatW = max((fieldW / 2 - pad) / 1.6, 40)
                let seatH = min(seatContentH, maxSeatH)
                let seatW = min(max(cardsW + 10, 46), maxSeatW)

                // 座位环半径：让座位恰好落在桌面之外，并满足不重叠约束。
                let rx = max((fieldW / 2 - pad - seatW / 2) / 0.86, seatW * 0.6)
                let ry = max(fieldH / 2 - pad - seatH / 2, seatH * 0.6)

                // 桌面椭圆明显小于座位环（gap 留白），座位不会压到桌面。
                let gap = min(u * 0.02, 10)
                let tableRX = max(rx - seatW / 2 - gap, commCardW * 2.6)
                let tableRY = max(ry - seatH / 2 - gap, commCardH * 1.1)

                // 6 个座位中心（与模型座位索引一致：0 你 / 1 红 / 2 蓝 / 3 绿 / 4 橙 / 5 紫）。
                let dx = rx * 0.86
                let dy = ry * 0.5
                let c0 = CGPoint(x: cx,      y: cy + ry)        // 你（底）
                let c1 = CGPoint(x: cx - dx, y: cy + dy)        // 红（左下）
                let c2 = CGPoint(x: cx - dx, y: cy - dy)        // 蓝（左上）
                let c3 = CGPoint(x: cx,      y: cy - ry)        // 绿（顶）
                let c4 = CGPoint(x: cx + dx, y: cy - dy)        // 橙（右上）
                let c5 = CGPoint(x: cx + dx, y: cy + dy)        // 紫（右下）

                ZStack {
                    FlatTheme.widgetFelt

                    // 桌面（椭圆毛毡 + 描边）。
                    Ellipse()
                        .fill(FlatTheme.feltGreen)
                        .frame(width: tableRX * 2, height: tableRY * 2)
                        .position(x: cx, y: cy)
                    Ellipse()
                        .stroke(FlatTheme.feltBorder, lineWidth: 3)
                        .frame(width: tableRX * 2, height: tableRY * 2)
                        .position(x: cx, y: cy)

                    // 公共牌（桌心偏上）。
                    CommunityView(cards: game.community,
                                  cardSize: CGSize(width: commCardW, height: commCardH))
                        .position(x: cx, y: cy - commCardH * 0.10)

                    // 阶段徽标 + 底池（桌心偏下）。
                    let stageText: String = {
                        switch game.stage {
                        case .preflop:  return "翻牌前"
                        case .flop:     return "翻牌 FLOP"
                        case .turn:     return "转牌 TURN"
                        case .river:    return "河牌 RIVER"
                        case .showdown: return "SHOWDOWN"
                        case .handover: return "摊牌"
                        @unknown default: return ""
                        }
                    }()
                    VStack(spacing: 3) {
                        if !stageText.isEmpty {
                            Text(stageText)
                                .font(.system(size: potFont * 0.40,
                                              weight: .bold,
                                              design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7).padding(.vertical, 1.5)
                                .background(Capsule().fill(Color.black.opacity(0.45)))
                                .overlay(Capsule().stroke(
                                    FlatTheme.activeRing.opacity(0.5),
                                    lineWidth: 0.8))
                        }
                        if game.pot > 0 {
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(FlatTheme.activeRing)
                                    .frame(width: potFont * 0.34,
                                           height: potFont * 0.34)
                                Text("底池 \(game.pot)")
                                    .font(.system(size: potFont,
                                                  weight: .bold,
                                                  design: .rounded))
                                    .foregroundStyle(FlatTheme.raiseAmber)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                            // 下注变化时的轻量过渡（WidgetKit 于刷新帧呈现）
                            .animation(.spring(response: 0.3, dampingFraction: 0.8),
                                       value: game.pot)
                            .padding(.horizontal, 9).padding(.vertical, 3.5)
                            .background(Capsule().fill(Color.black.opacity(0.45)))
                            .overlay(Capsule().stroke(
                                FlatTheme.activeRing.opacity(0.35),
                                lineWidth: 0.8))
                        }
                    }
                    .position(x: cx, y: cy + commCardH * 0.95)

                    // 座位（reveal 仅摊牌时翻开 AI 底牌）。
                    SeatNode(player: game.players[0], index: 0,
                             isCurrent: game.currentPlayerIndex == 0,
                             reveal: true, center: c0,
                             seatW: seatW, seatH: seatH,
                             cardSize: CGSize(width: cardW, height: cardH),
                             nameFont: nameFont, chipFont: chipFont, betFont: betFont,
                             isBottom: true, badge: badge(for: 0, in: game))
                    SeatNode(player: game.players[3], index: 3,
                             isCurrent: game.currentPlayerIndex == 3,
                             reveal: game.stage == .handover, center: c3,
                             seatW: seatW, seatH: seatH,
                             cardSize: CGSize(width: cardW, height: cardH),
                             nameFont: nameFont, chipFont: chipFont, betFont: betFont,
                             isBottom: false, badge: badge(for: 3, in: game))
                    SeatNode(player: game.players[2], index: 2,
                             isCurrent: game.currentPlayerIndex == 2,
                             reveal: game.stage == .handover, center: c2,
                             seatW: seatW, seatH: seatH,
                             cardSize: CGSize(width: cardW, height: cardH),
                             nameFont: nameFont, chipFont: chipFont, betFont: betFont,
                             isBottom: false, badge: badge(for: 2, in: game))
                    SeatNode(player: game.players[1], index: 1,
                             isCurrent: game.currentPlayerIndex == 1,
                             reveal: game.stage == .handover, center: c1,
                             seatW: seatW, seatH: seatH,
                             cardSize: CGSize(width: cardW, height: cardH),
                             nameFont: nameFont, chipFont: chipFont, betFont: betFont,
                             isBottom: false, badge: badge(for: 1, in: game))
                    SeatNode(player: game.players[4], index: 4,
                             isCurrent: game.currentPlayerIndex == 4,
                             reveal: game.stage == .handover, center: c4,
                             seatW: seatW, seatH: seatH,
                             cardSize: CGSize(width: cardW, height: cardH),
                             nameFont: nameFont, chipFont: chipFont, betFont: betFont,
                             isBottom: false, badge: badge(for: 4, in: game))
                    SeatNode(player: game.players[5], index: 5,
                             isCurrent: game.currentPlayerIndex == 5,
                             reveal: game.stage == .handover, center: c5,
                             seatW: seatW, seatH: seatH,
                             cardSize: CGSize(width: cardW, height: cardH),
                             nameFont: nameFont, chipFont: chipFont, betFont: betFont,
                             isBottom: false, badge: badge(for: 5, in: game))

                    // 底部独立操作条（自带 frame，坐标系与画布对齐，不遮挡座位）。
                    ControlBar(game: game, kind: kind, canvasW: W, canvasH: H,
                               controlH: controlH, pad: pad, btnFont: btnFont,
                               nameFont: nameFont)
                }
                .frame(width: W, height: H)
                .clipped()
            }
        )
    }

    /// 座位身份徽标：庄家 D / 小盲 小 / 大盲 大（仅对已押盲注的座位显示）。
    private func badge(for i: Int, in game: PokerGame) -> String? {
        if i == game.dealerIndex { return "D" }
        if i == game.smallBlindIndex, game.players[i].chips > 0 { return "小" }
        if i == game.bigBlindIndex, game.players[i].chips > 0 { return "大" }
        return nil
    }
}

// MARK: - 底部操作条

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
            // 操作条底色（仅底部一条，不铺满画布，避免遮挡座位点击）。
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
                            .foregroundStyle(Color(hex: 0x333333))
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .frame(maxWidth: canvasW - pad * 2)
                    }
                    Button(intent: WidgetTapIntent(kind: kind, action: .deal)) {
                        Label("下一手", systemImage: "play.fill")
                            .font(.system(size: btnFont * 1.1, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, canvasW * 0.06)
                            .padding(.vertical, controlH * 0.18)
                            .background(Capsule().fill(Color(hex: 0x32C76B)))
                    }
                    .buttonStyle(.plain)
                }
                .position(x: canvasW / 2, y: cyBar)
            } else if game.currentPlayerIndex == 0 && !game.players[0].folded && !game.players[0].isAllIn {
                let toCall = game.toCall(for: 0)
                let spacing = min(canvasW * 0.02, 8)
                let btnW = (canvasW - 2 * pad - 3 * spacing) / 4
                let btnH = controlH * 0.62
                HStack(spacing: spacing) {
                    actionButton(label: "弃牌", color: FlatTheme.dangerRed, textColor: .white,
                                 border: FlatTheme.dangerRed, action: .fold,
                                 btnW: btnW, btnH: btnH, btnFont: btnFont)
                    actionButton(label: toCall > 0 ? "跟注 \(toCall)" : "过牌",
                                 color: toCall > 0 ? FlatTheme.callBlue : FlatTheme.actionGreen,
                                 textColor: .white,
                                 border: toCall > 0 ? FlatTheme.callBlue : FlatTheme.actionGreen,
                                 action: toCall > 0 ? .call : .check,
                                 btnW: btnW, btnH: btnH, btnFont: btnFont)
                    actionButton(label: "加注", color: FlatTheme.raiseAmber, textColor: .white,
                                 border: FlatTheme.raiseAmber, action: .raise,
                                 btnW: btnW, btnH: btnH, btnFont: btnFont)
                    actionButton(label: "全押", color: FlatTheme.dangerRed, textColor: .white,
                                 border: FlatTheme.dangerRed, action: .allIn,
                                 btnW: btnW, btnH: btnH, btnFont: btnFont)
                }
                .position(x: canvasW / 2, y: cyBar)
            } else {
                Text("等待其他玩家…")
                    .font(.system(size: btnFont * 0.95))
                    .foregroundStyle(Color(hex: 0x999999))
                    .position(x: canvasW / 2, y: cyBar)
            }
        }
        // 关键：让 ControlBar 的内部坐标与画布一致（左上角为原点），
        // 否则内部 .position() 会相对自身中心偏移，导致操作条上移压住座位。
        .frame(width: canvasW, height: canvasH)
    }

    private func actionButton(label: String, color: Color, textColor: Color, border: Color,
                              action: WidgetAction, btnW: CGFloat, btnH: CGFloat,
                              btnFont: CGFloat) -> some View {
        Button(intent: WidgetTapIntent(kind: kind, action: action)) {
            Text(label)
                .font(.system(size: btnFont, weight: .bold, design: .rounded))
                .foregroundStyle(textColor)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: btnW, height: btnH)
                .background(
                    Capsule()
                        .fill(color)
                        .overlay(Capsule().stroke(border, lineWidth: 1))
                        .shadow(color: .black.opacity(0.28), radius: 2.5, y: 1.5)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 扁平化 UI 组件

/// 统一的单座位卡：框内只放「底牌 + 名字 + 筹码」三块，高度恒定、不挤压；
/// 下注/弃牌/ALL IN 状态与庄家徽标改为座位外侧（药丸 / 角落圆点），彻底消除
/// 内联状态行导致的文字溢出与相邻重叠。
fileprivate struct SeatNode: View {
    let player: PokerPlayer
    let index: Int
    let isCurrent: Bool
    let reveal: Bool
    let center: CGPoint
    let seatW: CGFloat
    let seatH: CGFloat
    let cardSize: CGSize
    let nameFont: CGFloat
    let chipFont: CGFloat
    let betFont: CGFloat
    let isBottom: Bool
    let badge: String?

    private var identity: Color { Color(hex: UInt32(player.seatHex)) }

    private var betText: String? {
        if player.folded { return "弃牌" }
        if player.betThisRound > 0 { return "\(player.betThisRound)" }
        if player.isAllIn { return "ALL IN" }
        return nil
    }
    private var betColor: Color {
        if player.folded || player.isAllIn { return FlatTheme.dangerRed }
        return FlatTheme.actionGreen
    }
    private var betPillH: CGFloat { betFont * 1.2 + 3 }

    var body: some View {
        ZStack {
            // 座位框
            VStack(spacing: 2) {
                HStack(spacing: cardSize.width * 0.08) {
                    ForEach(0..<2, id: \.self) { idx in
                        if (reveal || player.isHuman), idx < player.hand.count {
                            PokerCardView(card: player.hand[idx], size: cardSize)
                        } else {
                            PokerCardBack(size: cardSize)
                        }
                    }
                    .transition(.scale(scale: 0.85).combined(with: .opacity))
                }
                .animation(.spring(response: 0.32, dampingFraction: 0.85),
                           value: reveal)
                HStack(spacing: 3) {
                    Text(player.name)
                        .font(.system(size: nameFont, weight: .bold))
                        .foregroundStyle(FlatTheme.btnText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    HStack(spacing: 1.5) {
                        Image(systemName: "circle.fill")
                            .font(.system(size: chipFont * 0.7))
                            .foregroundStyle(identity)
                        Text("\(player.chips)")
                            .font(.system(size: chipFont, weight: .semibold, design: .rounded))
                            .foregroundStyle(FlatTheme.chipGreen)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
            }
            .padding(.horizontal, 5).padding(.vertical, 3)
            .frame(width: seatW, height: seatH)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: FlatTheme.seatR, style: .continuous)
                        .fill(FlatTheme.seatBg)
                    RoundedRectangle(cornerRadius: FlatTheme.seatR, style: .continuous)
                        .stroke(isCurrent ? FlatTheme.activeRing : FlatTheme.seatBorder,
                                lineWidth: isCurrent ? 2.8 : 1.0)
                    // 顶部身份色细条：保留「哪个玩家是谁」的可识别性
                    VStack {
                        Rectangle()
                            .fill(identity)
                            .frame(height: isCurrent ? 2.0 : 1.2)
                            .clipShape(
                                RoundedRectangle(cornerRadius: FlatTheme.seatR,
                                                 style: .continuous)
                            )
                        Spacer(minLength: 0)
                    }
                }
            )
            .opacity(player.folded ? 0.45 : 1)

            // 庄家 / 盲注徽标：座位左上角小圆点，不占竖向空间。
            if let badge {
                Text(badge)
                    .font(.system(size: min(nameFont * 0.9, 10), weight: .bold))
                    .foregroundStyle(.white)
                    .padding(3)
                    .background(Circle().fill(identity))
                    .position(x: -seatW / 2 + 9, y: -seatH / 2 + 9)
            }

            // 下注 / 状态药丸：座位外侧（朝向桌心方向），避免挤占座位内部。
            if let txt = betText {
                Text(txt)
                    .font(.system(size: betFont, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 5).padding(.vertical, 1.5)
                    .background(Capsule().fill(betColor))
                    .position(x: 0,
                              y: isBottom ? -(seatH / 2 + betPillH / 2 + 1)
                                          : (seatH / 2 + betPillH / 2 + 1))
            }
        }
        .position(center)
    }
}

fileprivate extension Color {
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }

    /// 向白色混合 t 比例，得到该色的浅色（用于座位底色垫底）。
    func lightened(by t: CGFloat) -> Color {
        let ui = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        let mix: (CGFloat) -> CGFloat = { $0 + (1 - $0) * t }
        return Color(UIColor(red: mix(r), green: mix(g), blue: mix(b), alpha: a))
    }
}

/// 设计令牌对齐 Figma 设计稿（iOS-Poker-Game-Widget）。
/// 深色牌桌底 + 行动者金环 + 四色操作按钮胶囊。
private enum FlatTheme {
    // 牌桌：整张画布深绿毡 + 桌面椭圆稍亮 + 内圈高光
    static let widgetFelt    = Color(hex: 0x0F3F1E)
    static let feltGreen     = Color(hex: 0x1A5526)
    static let feltBorder    = Color(hex: 0x2C613C)
    static let feltHighlight = Color(hex: 0x2C6B45)

    // 牌面
    static let cardFace      = Color(hex: 0xFFFFFF)
    static let cardBorder    = Color(hex: 0xE2E8F0)
    static let inkRed        = Color(hex: 0xD32F2F)
    static let inkBlack      = Color(hex: 0x1C1C1E)
    static let cardBackFill  = Color(hex: 0x52659C)
    static let cardBackLine  = Color(hex: 0x6B7FA8)

    // 状态 / 行动者
    static let activeRing    = Color(hex: 0xF2C943)   // 当前行动者金环（设计稿精确值）

    // 座位卡（深色底 + 微亮边框，对齐 Figma 深色座位）
    static let seatBg        = Color(hex: 0x0A2818)
    static let seatBorder    = Color.white.opacity(0.14)
    static let chipGreen     = Color(hex: 0x18A046)    // 筹码数字绿（设计稿）

    // 操作按钮（Figma 设计稿：四色胶囊）
    static let btnText       = Color(hex: 0xFFFFFF)
    static let dangerRed     = Color(hex: 0xBA2724)   // 弃牌 / 全押
    static let actionGreen   = Color(hex: 0x2BB673)   // 过牌
    static let callBlue      = Color(hex: 0x1A66BF)   // 跟注
    static let raiseAmber    = Color(hex: 0xCC9109)   // 加注 / 底池强调色

    static let cardR: CGFloat = 6
    static let seatR: CGFloat = 12
}

private struct PokerCardView: View {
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
                            .font(.system(size: size.height * 0.28, weight: .bold, design: .rounded))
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
        .frame(width: size.width, height: size.height)
    }
}

private struct PokerCardBack: View {
    var size: CGSize = CGSize(width: 28, height: 40)
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: FlatTheme.cardR, style: .continuous)
                .fill(FlatTheme.cardBackFill)
            // 对角交叉纹路（Figma 牌背风格）
            Path { p in
                p.move(to: CGPoint(x: 3, y: 3))
                p.addLine(to: CGPoint(x: size.width - 3, y: size.height - 3))
                p.move(to: CGPoint(x: size.width - 3, y: 3))
                p.addLine(to: CGPoint(x: 3, y: size.height - 3))
            }
            .stroke(FlatTheme.cardBackLine,
                    style: StrokeStyle(lineWidth: 0.8, lineCap: .round))
            .padding(2)
            RoundedRectangle(cornerRadius: FlatTheme.cardR * 0.55, style: .continuous)
                .stroke(FlatTheme.cardBackLine, lineWidth: 1)
                .padding(3)
        }
        .frame(width: size.width, height: size.height)
    }
}

private struct CommunityView: View {
    let cards: [Card]
    let cardSize: CGSize
    var body: some View {
        HStack(spacing: cardSize.width * 0.08) {
            ForEach(0..<5, id: \.self) { i in
                Group {
                    if i < cards.count {
                        PokerCardView(card: cards[i], size: cardSize)
                    } else {
                        RoundedRectangle(cornerRadius: FlatTheme.cardR, style: .continuous)
                            .stroke(Color.white.opacity(0.40), lineWidth: 1)
                            .frame(width: cardSize.width, height: cardSize.height)
                    }
                }
                // 发牌入场过渡：WidgetKit 静态渲染下于刷新帧呈现轻微缩放淡入
                .transition(.scale(scale: 0.85).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.32, dampingFraction: 0.85),
                   value: cards.count)
    }
}
