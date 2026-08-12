import Foundation
import SwiftUI

// MARK: - Widget template

public struct PokerTemplate: WidgetGameTemplate {
    public typealias State = PokerGame
    public typealias CellView = EmptyView

    public let kind = "poker"
    public let displayName = "德州扑克"
    public let description = "1 名玩家对 5 名 AI 的德州扑克人机对战（6 人桌）。"
    public let rows = 1
    public let cols = 1
    public let accentColor = Color(hex: 0x14B8A6)
    public let supportsUndo = false
    public let showsBoardGrid = false
    public let supportsAI = false

    /// 组件画布底色（浅灰白扁平风格）。
    public static var widgetBackground: some View {
        Color(hex: 0xF2F3F5)
    }

    public func initialState() -> PokerGame { PokerGame() }

    public func applyTap(_ s: inout PokerGame, at p: GridPosition) -> TapResult { .rejected }

    public func cellView(state: PokerGame, position: GridPosition) -> EmptyView { EmptyView() }

    public func applyIntentAction(_ s: inout PokerGame, action: WidgetAction) -> TapResult {
        // 兼容旧版存档：人数/字段不符时重置为全新的 6 人局，避免越界或字段缺失。
        if s.players.count != PokerGame().players.count {
            s = PokerGame()
        }
        switch action {
        case .deal:
            s.startNextHand()
            return .accepted
        case .fold:
            s.applyHumanMove(.fold)
            return .accepted
        case .check:
            s.applyHumanMove(.check)
            return .accepted
        case .call:
            s.applyHumanMove(.call)
            return .accepted
        case .raise:
            s.applyHumanMove(.raise)
            return .accepted
        case .allIn:
            s.applyHumanMove(.allIn)
            return .accepted
        default:
            return .rejected
        }
    }

    public func boardView(stateData: Data) -> AnyView {
        let decoded = try? JSONDecoder().decode(PokerGame.self, from: stateData)
        let expectedCount = PokerGame().players.count
        let game = (decoded?.players.count == expectedCount) ? decoded! : PokerGame()
        return AnyView(
            GeometryReader { geo in
                let W = geo.size.width
                let H = geo.size.height
                let S = min(W, H)
                let pad: CGFloat = 6

                let tableF: CGFloat = 0.80
                let tableS = S * tableF
                let tOx = (S - tableS) / 2
                let tOy = (S - tableS) / 2

                let commCardW = S * 0.100
                let commCardH = commCardW * 1.42
                let mainCardW = S * 0.115
                let mainCardH = mainCardW * 1.42
                let aiCardW  = S * 0.090
                let aiCardH  = aiCardW * 1.42

                let nameFont = S * 0.034
                let chipFont = S * 0.030
                let betFont  = S * 0.028
                let potFont  = S * 0.042
                let btnFont  = S * 0.038

                let mainSeatW = max(2 * mainCardW + mainCardW * 0.10, S * 0.30)
                let mainSeatH = mainCardH + nameFont * 3.4 + chipFont * 3.4 + 18
                let aiVSeatW  = max(2 * aiCardW + aiCardW * 0.10, S * 0.26)
                let aiVSeatH  = aiCardH + nameFont * 3.4 + chipFont * 3.4 + 18
                let aiHSeatW  = aiCardW + aiCardH * 0.64 + 14
                let aiHSeatH  = 2 * aiCardH + 10 + 14

                ZStack {
                    Color(hex: 0xF2F3F5)

                    RoundedRectangle(cornerRadius: tableS * FlatTheme.tableRF, style: .continuous)
                        .fill(FlatTheme.feltGreen)
                        .frame(width: tableS, height: tableS)
                        .position(x: S / 2, y: S / 2)
                        .overlay(
                            RoundedRectangle(cornerRadius: tableS * FlatTheme.tableRF, style: .continuous)
                                .stroke(FlatTheme.feltBorder, lineWidth: 3)
                        )

                    let dealZoneS = tableS * 0.58
                    RoundedRectangle(cornerRadius: dealZoneS * 0.10, style: .continuous)
                        .fill(FlatTheme.dealZone.opacity(0.40))
                        .frame(width: dealZoneS, height: dealZoneS * 0.62)
                        .position(x: S / 2, y: S / 2 - commCardH * 0.10)

                    CommunityView(cards: game.community, cardSize: CGSize(width: commCardW, height: commCardH))
                        .position(x: S / 2, y: S / 2 - commCardH * 0.10)

                    if game.pot > 0 {
                        Text("💰 \(game.pot)")
                            .font(.system(size: potFont, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 9).padding(.vertical, 3.5)
                            .background(Capsule().fill(Color.black.opacity(0.30)))
                            .position(x: S / 2, y: S / 2 + commCardH * 0.66)
                    }

                    // 6 个座位：0=你(底中) 1=红(左下) 2=蓝(左上) 3=绿(顶中) 4=橙(右上) 5=紫(右下)
                    TableSeat(player: game.players[0], isCurrent: game.currentPlayerIndex == 0,
                              reveal: true, isHuman: true,
                              cardSize: CGSize(width: mainCardW, height: mainCardH),
                              orientation: .bottom, badge: badge(for: 0, in: game),
                              nameFont: nameFont, chipFont: chipFont, betFont: betFont)
                        .position(seatCenter(x: S / 2, y: tOy + tableS + mainCardH * 0.30,
                                             halfW: mainSeatW / 2, halfH: mainSeatH / 2, pad: pad, S: S))

                    TableSeat(player: game.players[3], isCurrent: game.currentPlayerIndex == 3,
                              reveal: game.stage == .handover,
                              cardSize: CGSize(width: aiCardW, height: aiCardH),
                              orientation: .top, badge: badge(for: 3, in: game),
                              nameFont: nameFont, chipFont: chipFont, betFont: betFont)
                        .position(seatCenter(x: S / 2, y: tOy - aiCardH * 0.30,
                                             halfW: aiVSeatW / 2, halfH: aiVSeatH / 2, pad: pad, S: S))

                    TableSeat(player: game.players[2], isCurrent: game.currentPlayerIndex == 2,
                              reveal: game.stage == .handover,
                              cardSize: CGSize(width: aiCardW, height: aiCardH),
                              orientation: .left, badge: badge(for: 2, in: game),
                              nameFont: nameFont, chipFont: chipFont, betFont: betFont)
                        .position(seatCenter(x: tOx - aiHSeatW * 0.28, y: S / 2 - tableS * 0.17,
                                             halfW: aiHSeatW / 2, halfH: aiHSeatH / 2, pad: pad, S: S))

                    TableSeat(player: game.players[1], isCurrent: game.currentPlayerIndex == 1,
                              reveal: game.stage == .handover,
                              cardSize: CGSize(width: aiCardW, height: aiCardH),
                              orientation: .left, badge: badge(for: 1, in: game),
                              nameFont: nameFont, chipFont: chipFont, betFont: betFont)
                        .position(seatCenter(x: tOx - aiHSeatW * 0.28, y: S / 2 + tableS * 0.17,
                                             halfW: aiHSeatW / 2, halfH: aiHSeatH / 2, pad: pad, S: S))

                    TableSeat(player: game.players[4], isCurrent: game.currentPlayerIndex == 4,
                              reveal: game.stage == .handover,
                              cardSize: CGSize(width: aiCardW, height: aiCardH),
                              orientation: .right, badge: badge(for: 4, in: game),
                              nameFont: nameFont, chipFont: chipFont, betFont: betFont)
                        .position(seatCenter(x: tOx + tableS + aiHSeatW * 0.28, y: S / 2 - tableS * 0.17,
                                             halfW: aiHSeatW / 2, halfH: aiHSeatH / 2, pad: pad, S: S))

                    TableSeat(player: game.players[5], isCurrent: game.currentPlayerIndex == 5,
                              reveal: game.stage == .handover,
                              cardSize: CGSize(width: aiCardW, height: aiCardH),
                              orientation: .right, badge: badge(for: 5, in: game),
                              nameFont: nameFont, chipFont: chipFont, betFont: betFont)
                        .position(seatCenter(x: tOx + tableS + aiHSeatW * 0.28, y: S / 2 + tableS * 0.17,
                                             halfW: aiHSeatW / 2, halfH: aiHSeatH / 2, pad: pad, S: S))

                    cornerControls(game: game, canvasS: S, pad: pad, btnFont: btnFont, nameFont: nameFont)
                }
                .frame(width: W, height: H)
            }
        )
    }

    private func seatCenter(x: CGFloat, y: CGFloat, halfW: CGFloat, halfH: CGFloat, pad: CGFloat, S: CGFloat) -> CGPoint {
        CGPoint(x: min(max(x, pad + halfW), S - pad - halfW),
                y: min(max(y, pad + halfH), S - pad - halfH))
    }

    /// 座位身份徽标：庄家 D / 小盲 小 / 大盲 大（仅对已押盲注的座位显示）。
    private func badge(for i: Int, in game: PokerGame) -> String? {
        if i == game.dealerIndex { return "D" }
        if i == game.smallBlindIndex, game.players[i].chips > 0 { return "小" }
        if i == game.bigBlindIndex, game.players[i].chips > 0 { return "大" }
        return nil
    }

    // MARK: - 操作区（下一手 / 人类决策按钮 / 等待）

    @ViewBuilder
    private func cornerControls(game: PokerGame, canvasS: CGFloat, pad: CGFloat, btnFont: CGFloat, nameFont: CGFloat) -> some View {
        let btnW = canvasS * 0.19
        let btnH = canvasS * 0.078
        let margin = pad + canvasS * 0.015

        if game.stage == .handover {
            // 结算信息 + 中央大按钮「下一手」
            if let info = game.winnerInfo {
                Text(info)
                    .font(.system(size: nameFont * 1.05, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x333333))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, canvasS * 0.04)
                    .position(x: canvasS / 2, y: canvasS - margin - btnH * 2.0)
            }
            Button(intent: WidgetTapIntent(kind: kind, action: .deal)) {
                Label("下一手", systemImage: "play.fill")
                    .font(.system(size: btnFont * 1.15, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, canvasS * 0.06).padding(.vertical, btnH * 0.45)
                    .background(Capsule().fill(Color(hex: 0x32C76B)))
            }
            .buttonStyle(.plain)
            .position(x: canvasS / 2, y: canvasS - margin - btnH * 0.6)
        } else if game.currentPlayerIndex == 0 && !game.players[0].folded && !game.players[0].isAllIn {
            let toCall = game.toCall(for: 0)

            Button(intent: WidgetTapIntent(kind: kind, action: .fold)) {
                Text("弃牌")
                    .font(.system(size: btnFont, weight: .bold))
                    .foregroundStyle(Color(hex: 0x333333))
                    .frame(width: btnW, height: btnH)
                    .background(Capsule().fill(Color.white))
                    .overlay(Capsule().stroke(Color(hex: 0xDDDDDD), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .position(x: margin + btnW / 2, y: margin + btnH / 2)

            Button(intent: WidgetTapIntent(kind: kind, action: toCall > 0 ? .call : .check)) {
                Text(toCall > 0 ? "跟注" : "过牌")
                    .font(.system(size: btnFont, weight: .bold))
                    .foregroundStyle(Color(hex: 0x333333))
                    .frame(width: btnW, height: btnH)
                    .background(Capsule().fill(Color.white))
                    .overlay(Capsule().stroke(Color(hex: 0xDDDDDD), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .position(x: canvasS - margin - btnW / 2, y: margin + btnH / 2)

            Button(intent: WidgetTapIntent(kind: kind, action: .raise)) {
                Text("加注")
                    .font(.system(size: btnFont, weight: .bold))
                    .foregroundStyle(Color(hex: 0x333333))
                    .frame(width: btnW, height: btnH)
                    .background(Capsule().fill(Color.white))
                    .overlay(Capsule().stroke(Color(hex: 0xDDDDDD), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .position(x: margin + btnW / 2, y: canvasS - margin - btnH / 2)

            Button(intent: WidgetTapIntent(kind: kind, action: .allIn)) {
                Text("全押")
                    .font(.system(size: btnFont, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(width: btnW, height: btnH)
                    .background(Capsule().fill(Color(hex: 0xE5484D)))
            }
            .buttonStyle(.plain)
            .position(x: canvasS - margin - btnW / 2, y: canvasS - margin - btnH / 2)
        } else {
            Text("等待其他玩家…")
                .font(.system(size: btnFont * 0.9))
                .foregroundStyle(Color(hex: 0x999999))
                .position(x: canvasS / 2, y: canvasS - margin - btnH * 0.3)
        }
    }
}

// MARK: - 扁平化 UI 组件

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

private enum FlatTheme {
    static let feltGreen = Color(hex: 0x6DEEB6)
    static let feltBorder = Color(hex: 0x4AD392)
    static let dealZone = Color(hex: 0x5BDAA3)
    static let bgGray = Color(hex: 0xF2F3F5)

    static let cardFace = Color(hex: 0xFFFFFF)
    static let cardBorder = Color(hex: 0xDDDDDD)
    static let inkRed = Color(hex: 0xE5484D)
    static let inkBlack = Color(hex: 0x1C1C1E)
    static let cardBackFill = Color(hex: 0x2C3E50)
    static let cardBackLine = Color(hex: 0x4A6278)

    static let activeRing = Color(hex: 0xF4C430)

    static let btnText = Color(hex: 0x333333)
    static let btnBg = Color.white
    static let btnBorder = Color(hex: 0xDDDDDD)
    static let dangerRed = Color(hex: 0xE5484D)
    static let actionGreen = Color(hex: 0x32C76B)

    static let cardR: CGFloat = 6
    static let tableRF: CGFloat = 0.14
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
                            .font(.system(size: size.height * 0.26, weight: .bold, design: .rounded))
                        Text(card.suit.symbol)
                            .font(.system(size: size.height * 0.22))
                    }
                    .foregroundStyle(ink)
                    Spacer(minLength: 0)
                }
                Spacer(minLength: 0)
                Text(card.suit.symbol)
                    .font(.system(size: size.height * 0.44, weight: .semibold))
                    .foregroundStyle(ink)
                Spacer(minLength: 0)
            }
            .padding(EdgeInsets(top: 3, leading: 4, bottom: 2, trailing: 4))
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
                if i < cards.count {
                    PokerCardView(card: cards[i], size: cardSize)
                } else {
                    RoundedRectangle(cornerRadius: FlatTheme.cardR, style: .continuous)
                        .stroke(Color.white.opacity(0.40), lineWidth: 1)
                        .frame(width: cardSize.width, height: cardSize.height)
                }
            }
        }
    }
}

private enum SeatOrientation { case top, bottom, left, right }

/// 座位身份色徽标（庄家 D / 小盲 小 / 大盲 大）。
private struct SeatBadge: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 4).padding(.vertical, 1)
            .background(Capsule().fill(color))
    }
}

private struct TableSeat: View {
    let player: PokerPlayer
    let isCurrent: Bool
    let reveal: Bool
    var isHuman: Bool = false
    let cardSize: CGSize
    let orientation: SeatOrientation
    let badge: String?
    let nameFont: CGFloat
    let chipFont: CGFloat
    let betFont: CGFloat

    private var identity: Color { Color(hex: UInt32(player.seatHex)) }

    var body: some View {
        let isVert = orientation == .top || orientation == .bottom
        return Group {
            if isVert { verticalSeat } else { horizontalSeat }
        }
    }

    private var cardsRow: some View {
        HStack(spacing: cardSize.width * 0.06) {
            ForEach(0..<2, id: \.self) { idx in
                if (reveal || isHuman), idx < player.hand.count {
                    PokerCardView(card: player.hand[idx], size: cardSize)
                } else {
                    PokerCardBack(size: cardSize)
                }
            }
        }
    }

    private var infoBlock: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 3) {
                if let badge {
                    SeatBadge(text: badge, color: identity)
                }
                Text(player.name)
                    .font(.system(size: nameFont, weight: .bold))
                    .foregroundStyle(FlatTheme.btnText)
                    .lineLimit(1)
            }
            // 手头总筹码
            HStack(spacing: 2) {
                Image(systemName: "circle.fill")
                    .font(.system(size: chipFont * 0.7))
                    .foregroundStyle(identity)
                Text("\(player.chips)")
                    .font(.system(size: chipFont, weight: .semibold, design: .rounded))
                    .foregroundStyle(FlatTheme.btnText)
            }
            // 本局已押筹码 / 状态
            if player.betThisRound > 0 {
                Text("本局 \(player.betThisRound)")
                    .font(.system(size: betFont, weight: .semibold, design: .rounded))
                    .foregroundStyle(FlatTheme.actionGreen)
            } else if player.folded {
                Text("弃牌")
                    .font(.system(size: betFont, weight: .bold))
                    .foregroundStyle(FlatTheme.dangerRed)
            } else if player.isAllIn {
                Text("ALL IN")
                    .font(.system(size: betFont * 0.9, weight: .heavy))
                    .foregroundStyle(FlatTheme.dangerRed)
            }
        }
    }

    private var verticalSeat: some View {
        VStack(spacing: 3) {
            cardsRow
            infoBlock
        }
        .padding(.horizontal, 6).padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: FlatTheme.seatR, style: .continuous)
                .fill(identity.lightened(by: 0.82))
                .overlay(
                    RoundedRectangle(cornerRadius: FlatTheme.seatR, style: .continuous)
                        .stroke(isCurrent ? FlatTheme.activeRing : identity, lineWidth: isCurrent ? 2.2 : 1.0)
                )
        )
        .shadow(color: .black.opacity(0.06), radius: 3, x: 0, y: 1)
    }

    private var horizontalSeat: some View {
        HStack(spacing: 5) {
            if orientation == .left { cardsColumn }
            infoBlock
            if orientation == .right { cardsColumn }
        }
        .padding(5)
        .background(
            RoundedRectangle(cornerRadius: FlatTheme.seatR, style: .continuous)
                .fill(identity.lightened(by: 0.82))
                .overlay(
                    RoundedRectangle(cornerRadius: FlatTheme.seatR, style: .continuous)
                        .stroke(isCurrent ? FlatTheme.activeRing : identity, lineWidth: isCurrent ? 2.2 : 1.0)
                )
        )
        .shadow(color: .black.opacity(0.06), radius: 3, x: 0, y: 1)
    }

    private var cardsColumn: some View {
        VStack(spacing: 2) {
            ForEach(0..<2, id: \.self) { idx in
                if (reveal || isHuman), idx < player.hand.count {
                    PokerCardView(card: player.hand[idx], size: cardSize)
                } else {
                    PokerCardBack(size: cardSize)
                }
            }
        }
    }
}
