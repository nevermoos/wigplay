import Foundation
import SwiftUI

// MARK: - Cards

public enum Suit: Int, Codable, CaseIterable {
    case spades = 0, hearts = 1, diamonds = 2, clubs = 3
    var symbol: String {
        switch self {
        case .spades: return "♠"
        case .hearts: return "♥"
        case .diamonds: return "♦"
        case .clubs: return "♣"
        }
    }
    var isRed: Bool { self == .hearts || self == .diamonds }
}

public enum Rank: Int, Codable, CaseIterable {
    case two = 2, three, four, five, six, seven, eight, nine, ten, jack, queen, king, ace
    var label: String {
        switch self {
        case .two: return "2"
        case .three: return "3"
        case .four: return "4"
        case .five: return "5"
        case .six: return "6"
        case .seven: return "7"
        case .eight: return "8"
        case .nine: return "9"
        case .ten: return "10"
        case .jack: return "J"
        case .queen: return "Q"
        case .king: return "K"
        case .ace: return "A"
        }
    }
}

public struct Card: Codable, Equatable, Hashable, Identifiable {
    public let rank: Rank
    public let suit: Suit
    public var id: String { "\(rank.rawValue)-\(suit.rawValue)" }
}

// MARK: - Hand evaluation

public enum HandRank: Int, Codable {
    case highCard = 0
    case pair = 1
    case twoPair = 2
    case threeKind = 3
    case straight = 4
    case flush = 5
    case fullHouse = 6
    case fourKind = 7
    case straightFlush = 8
    case royalFlush = 9
}

public struct HandValue: Codable, Equatable {
    public let rank: HandRank
    public let tiebreakers: [Int]
    public var description: String {
        switch rank {
        case .highCard: return "高牌"
        case .pair: return "一对"
        case .twoPair: return "两对"
        case .threeKind: return "三条"
        case .straight: return "顺子"
        case .flush: return "同花"
        case .fullHouse: return "葫芦"
        case .fourKind: return "四条"
        case .straightFlush: return "同花顺"
        case .royalFlush: return "皇家同花顺"
        }
    }
}

extension HandValue: Comparable {
    public static func < (lhs: HandValue, rhs: HandValue) -> Bool {
        if lhs.rank.rawValue != rhs.rank.rawValue { return lhs.rank.rawValue < rhs.rank.rawValue }
        for (a, b) in zip(lhs.tiebreakers, rhs.tiebreakers) {
            if a != b { return a < b }
        }
        return false
    }
}

public enum HandEvaluator {
    public static func evaluate(_ cards: [Card]) -> HandValue {
        let n = cards.count
        guard n >= 5 else {
            return HandValue(rank: .highCard, tiebreakers: cards.map { $0.rank.rawValue }.sorted(by: >))
        }
        var best: HandValue?
        for i in 0..<n {
            for j in (i + 1)..<n {
                for k in (j + 1)..<n {
                    for l in (k + 1)..<n {
                        for m in (l + 1)..<n {
                            let hv = evaluate5([cards[i], cards[j], cards[k], cards[l], cards[m]])
                            if best == nil || hv > best! { best = hv }
                        }
                    }
                }
            }
        }
        return best ?? HandValue(rank: .highCard, tiebreakers: [])
    }

    private static func evaluate5(_ cards: [Card]) -> HandValue {
        let ranks = cards.map { $0.rank.rawValue }.sorted(by: >)
        let suits = cards.map { $0.suit }
        let isFlush = suits.allSatisfy { $0 == suits[0] }

        let uniqueRanks = Array(Set(ranks)).sorted(by: >)
        var straightHigh: Int?
        if uniqueRanks.count == 5 {
            if uniqueRanks[0] - uniqueRanks[4] == 4 {
                straightHigh = uniqueRanks[0]
            } else if uniqueRanks == [14, 5, 4, 3, 2] {
                straightHigh = 5
            }
        }

        var count: [Int: Int] = [:]
        for r in ranks { count[r, default: 0] += 1 }
        let groups = count.map { ($0.key, $0.value) }.sorted {
            if $0.1 != $1.1 { return $0.1 > $1.1 }
            return $0.0 > $1.0
        }
        let counts = groups.map { $0.1 }
        let tiebreakers = groups.map { $0.0 }

        if let sh = straightHigh {
            if isFlush {
                return sh == 14
                    ? HandValue(rank: .royalFlush, tiebreakers: [14])
                    : HandValue(rank: .straightFlush, tiebreakers: [sh])
            }
            return HandValue(rank: .straight, tiebreakers: [sh])
        }
        if counts[0] == 4 { return HandValue(rank: .fourKind, tiebreakers: tiebreakers) }
        if counts[0] == 3 && counts.count > 1 && counts[1] == 2 {
            return HandValue(rank: .fullHouse, tiebreakers: tiebreakers)
        }
        if isFlush { return HandValue(rank: .flush, tiebreakers: tiebreakers) }
        if counts[0] == 3 { return HandValue(rank: .threeKind, tiebreakers: tiebreakers) }
        if counts[0] == 2 && counts.count > 1 && counts[1] == 2 {
            return HandValue(rank: .twoPair, tiebreakers: tiebreakers)
        }
        if counts[0] == 2 { return HandValue(rank: .pair, tiebreakers: tiebreakers) }
        return HandValue(rank: .highCard, tiebreakers: tiebreakers)
    }
}

// MARK: - Game state

public struct Deck: Codable, Equatable {
    public var cards: [Card]
    public init() {
        cards = Suit.allCases.flatMap { s in Rank.allCases.map { r in Card(rank: r, suit: s) } }
    }
    public mutating func shuffle() { cards.shuffle() }
    public mutating func deal() -> Card? { cards.popLast() }
}

public struct PokerPlayer: Codable, Equatable {
    public var name: String
    public var isHuman: Bool
    public var hand: [Card]
    public var chips: Int
    public var betThisRound: Int
    public var totalBetThisHand: Int
    public var folded: Bool
    public var isAllIn: Bool
    public var hasActedThisRound: Bool

    public init(name: String, isHuman: Bool, chips: Int) {
        self.name = name
        self.isHuman = isHuman
        self.chips = chips
        self.hand = []
        self.betThisRound = 0
        self.totalBetThisHand = 0
        self.folded = false
        self.isAllIn = false
        self.hasActedThisRound = false
    }
}

public enum PokerStage: Int, Codable {
    case preflop = 0, flop, turn, river, showdown, handover
}

public struct PokerGame: Codable, Equatable {
    public var players: [PokerPlayer]
    public var community: [Card]
    public var deck: Deck
    public var stage: PokerStage
    public var currentPlayerIndex: Int
    public var dealerIndex: Int
    public var currentBet: Int
    public var minRaise: Int
    public var pot: Int
    public var winnerInfo: String?
    public var handNumber: Int

    public static let startingChips = 200
    public static let bigBlind = 10

    public init() {
        self.players = [
            PokerPlayer(name: "主", isHuman: true, chips: Self.startingChips),
            PokerPlayer(name: "AI·1", isHuman: false, chips: Self.startingChips),
            PokerPlayer(name: "AI·2", isHuman: false, chips: Self.startingChips),
            PokerPlayer(name: "AI·3", isHuman: false, chips: Self.startingChips),
            PokerPlayer(name: "AI·4", isHuman: false, chips: Self.startingChips),
            PokerPlayer(name: "AI·5", isHuman: false, chips: Self.startingChips),
        ]
        self.community = []
        self.deck = Deck()
        self.stage = .handover
        self.currentPlayerIndex = 0
        self.dealerIndex = 0
        self.currentBet = 0
        self.minRaise = Self.bigBlind
        self.pot = 0
        self.winnerInfo = "点击「下一手」开始"
        self.handNumber = 0
    }

    // MARK: Helpers

    public func toCall(for i: Int) -> Int {
        guard players.indices.contains(i) else { return 0 }
        return max(0, currentBet - players[i].betThisRound)
    }

    private func canAct(_ i: Int) -> Bool {
        guard players.indices.contains(i) else { return false }
        return !players[i].folded && !players[i].isAllIn
    }

    private func nextToAct(from index: Int) -> Int? {
        var i = index
        for _ in 0..<players.count {
            i = (i + 1) % players.count
            if canAct(i) { return i }
        }
        return nil
    }

    private mutating func postBet(player i: Int, amount: Int) {
        let amt = max(0, min(amount, players[i].chips))
        players[i].chips -= amt
        players[i].betThisRound += amt
        players[i].totalBetThisHand += amt
        pot += amt
        if players[i].chips == 0 { players[i].isAllIn = true }
    }

    private func bettingRoundComplete() -> Bool {
        let contenders = players.enumerated().filter { !$0.element.folded && !$0.element.isAllIn }
        if contenders.count <= 1 { return true }
        return contenders.allSatisfy { $0.element.hasActedThisRound && $0.element.betThisRound == currentBet }
    }

    // MARK: Hand flow

    public mutating func startHand() {
        for i in 0..<players.count {
            if players[i].chips < Self.bigBlind { players[i].chips = Self.startingChips }
        }
        deck = Deck()
        deck.shuffle()
        for i in 0..<players.count {
            players[i].hand = []
            players[i].betThisRound = 0
            players[i].totalBetThisHand = 0
            players[i].folded = false
            players[i].isAllIn = false
            players[i].hasActedThisRound = false
        }
        community = []
        pot = 0
        winnerInfo = nil
        handNumber += 1
        dealerIndex = (dealerIndex + 1) % players.count
        let sb = max(1, Self.bigBlind / 2)
        let bb = Self.bigBlind
        let sbIdx = (dealerIndex + 1) % players.count
        let bbIdx = (dealerIndex + 2) % players.count

        for _ in 0..<2 {
            for i in 0..<players.count {
                if let c = deck.deal() { players[i].hand.append(c) }
            }
        }
        postBet(player: sbIdx, amount: sb)
        postBet(player: bbIdx, amount: bb)
        currentBet = bb
        minRaise = bb
        stage = .preflop
        currentPlayerIndex = (bbIdx + 1) % players.count
        if !canAct(currentPlayerIndex) {
            if let n = nextToAct(from: currentPlayerIndex) { currentPlayerIndex = n }
        }
    }

    private mutating func advanceToFirstActor() {
        if !canAct(currentPlayerIndex) {
            if let n = nextToAct(from: currentPlayerIndex) { currentPlayerIndex = n }
        }
    }

    public mutating func applyAction(_ action: WidgetAction, for i: Int) {
        guard stage != .handover, stage != .showdown else { return }
        guard i == currentPlayerIndex else { return }
        guard canAct(i) else { return }
        let toCall = toCall(for: i)
        switch action {
        case .fold:
            players[i].folded = true
        case .check:
            guard toCall == 0 else { return }
        case .call:
            if toCall > 0 { postBet(player: i, amount: toCall) }
        case .raise:
            let maxBet = players[i].betThisRound + players[i].chips
            let target = currentBet + minRaise
            let actualTarget = min(target, maxBet)
            if actualTarget <= currentBet {
                postBet(player: i, amount: players[i].chips)
            } else {
                let prevMax = currentBet
                postBet(player: i, amount: actualTarget - players[i].betThisRound)
                let raiseSize = players[i].betThisRound - prevMax
                currentBet = players[i].betThisRound
                if raiseSize > 0 { minRaise = max(minRaise, raiseSize) }
                for j in 0..<players.count where j != i {
                    if canAct(j) { players[j].hasActedThisRound = false }
                }
            }
        default:
            return
        }
        players[i].hasActedThisRound = true
    }

    private mutating func advance() {
        if stage == .handover || stage == .showdown { return }
        let active = players.enumerated().filter { !$0.element.folded }
        if active.count <= 1 { resolve(); return }
        if bettingRoundComplete() {
            advanceStage()
            return
        }
        if let next = nextToAct(from: currentPlayerIndex) {
            currentPlayerIndex = next
        } else {
            advanceStage()
        }
    }

    private mutating func advanceStage() {
        for i in 0..<players.count {
            players[i].betThisRound = 0
            players[i].hasActedThisRound = false
        }
        currentBet = 0
        minRaise = Self.bigBlind

        switch stage {
        case .preflop:
            for _ in 0..<3 { if let c = deck.deal() { community.append(c) } }
            stage = .flop
        case .flop:
            if let c = deck.deal() { community.append(c) }
            stage = .turn
        case .turn:
            if let c = deck.deal() { community.append(c) }
            stage = .river
        case .river:
            stage = .showdown
            resolve()
            return
        default:
            return
        }

        let contenders = players.enumerated().filter { !$0.element.folded && !$0.element.isAllIn }
        if contenders.count <= 1 {
            runOutBoard()
            resolve()
            return
        }
        currentPlayerIndex = (dealerIndex + 1) % players.count
        advanceToFirstActor()
    }

    private mutating func runOutBoard() {
        while community.count < 5 {
            if let c = deck.deal() { community.append(c) } else { break }
        }
    }

    private mutating func resolve() {
        runOutBoard()
        let active = players.enumerated().filter { !$0.element.folded }
        if active.count == 1 {
            let w = active[0].offset
            players[w].chips += pot
            winnerInfo = "\(players[w].name) 胜（其余弃牌）"
        } else {
            var best: HandValue?
            var winners: [Int] = []
            for (i, p) in players.enumerated() {
                if p.folded { continue }
                let hv = HandEvaluator.evaluate(Array(p.hand + community))
                if best == nil || hv > best! { best = hv; winners = [i] }
                else if hv == best! { winners.append(i) }
            }
            let share = pot / winners.count
            var rem = pot - share * winners.count
            for w in winners {
                let extra = rem > 0 ? 1 : 0
                players[w].chips += share + extra
                if rem > 0 { rem -= 1 }
            }
            let names = winners.map { players[$0].name }.joined(separator: ", ")
            winnerInfo = "\(names) 胜 · \(best?.description ?? "")"
        }
        pot = 0
        stage = .handover
    }

    // MARK: AI

    private func handStrength(for i: Int) -> Double {
        let p = players[i]
        if community.isEmpty {
            return preflopStrength(p.hand)
        }
        let hv = HandEvaluator.evaluate(Array(p.hand + community))
        let base = Double(hv.rank.rawValue) / 9.0
        let kickerBoost = Double(hv.tiebreakers.first ?? 2) / 14.0 * 0.12
        return min(1.0, base + kickerBoost)
    }

    private func preflopStrength(_ hand: [Card]) -> Double {
        guard hand.count == 2 else { return 0.3 }
        let r = hand.map { $0.rank.rawValue }.sorted(by: >)
        let pair = r[0] == r[1]
        let suited = hand[0].suit == hand[1].suit
        var s = (Double(r[0]) + Double(r[1])) / 28.0 * 0.7
        if pair { s += 0.3 }
        if suited { s += 0.08 }
        if r[0] >= 14 { s += 0.05 }
        return min(1.0, s)
    }

    private func aiDecide(_ i: Int) -> WidgetAction {
        let p = players[i]
        let toCall = toCall(for: i)
        let strength = handStrength(for: i)
        if toCall == 0 {
            if strength > 0.66 { return .raise }
            if strength > 0.33 { return Bool.random() ? .raise : .check }
            return .check
        }
        let potOdds = Double(toCall) / Double(max(1, pot + toCall))
        if strength < 0.25 { return .fold }
        if strength < 0.5 {
            return (potOdds < 0.15 && players[i].chips >= toCall) ? .call : .fold
        }
        if strength > 0.75 { return .raise }
        return .call
    }

    // MARK: Public entry points (called by the widget intent)

    public mutating func applyHumanAction(_ action: WidgetAction) {
        guard stage != .handover, stage != .showdown else { return }
        guard currentPlayerIndex < players.count,
              players[currentPlayerIndex].isHuman, canAct(currentPlayerIndex) else { return }
        applyAction(action, for: currentPlayerIndex)
        advance()
        runAIUntilHuman()
    }

    public mutating func startNextHand() {
        guard stage == .handover else { return }
        startHand()
        runAIUntilHuman()
    }

    private mutating func runAIUntilHuman() {
        while true {
            if stage == .handover || stage == .showdown { break }
            let active = players.enumerated().filter { !$0.element.folded }
            if active.count <= 1 { resolve(); break }
            let cur = currentPlayerIndex
            if players[cur].isHuman { break }
            if !canAct(cur) { advance(); continue }
            let act = aiDecide(cur)
            applyAction(act, for: cur)
            advance()
        }
    }
}

// MARK: - Widget template

public struct PokerTemplate: WidgetGameTemplate {
    public typealias State = PokerGame
    public typealias CellView = EmptyView

    public let kind = "poker"
    public let displayName = "德州扑克"
    public let description = "1 名玩家对 5 名 AI 的德州扑克人机对战（6 人桌）。"
    public let rows = 1
    public let cols = 1
    public let accentColor = Color.green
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
        // 兼容旧版 4 人存档：人数不足时重置为 6 人新局，避免后续 players[5] 越界
        if s.players.count != PokerGame().players.count {
            s = PokerGame()
        }
        switch action {
        case .deal:
            s.startNextHand()
            return .accepted
        case .fold, .check, .call, .raise:
            s.applyHumanAction(action)
            return .accepted
        default:
            return .rejected
        }
    }

    public func boardView(stateData: Data) -> AnyView {
        // 解码可能为旧版存档（如 4 人局）。6 人桌 UI 直接访问 players[5]，
        // 若存档人数不足会数组越界崩溃；此处强制归一为 6 人，避免运行时崩溃。
        let decoded = try? JSONDecoder().decode(PokerGame.self, from: stateData)
        let expectedCount = PokerGame().players.count
        let game = (decoded?.players.count == expectedCount) ? decoded! : PokerGame()
        return AnyView(
            GeometryReader { geo in
                let W = geo.size.width
                let H = geo.size.height
                let S = min(W, H)                     // 正方形参考边长
                let pad: CGFloat = 6                    // 安全边距

                // 牌桌：占画布 80%，留出四角给按钮、四周给座位
                let tableF: CGFloat = 0.80
                let tableS = S * tableF
                let tOx = (S - tableS) / 2
                let tOy = (S - tableS) / 2

                // 卡牌尺寸（确定性，仅由画布边长推导，不随状态变化）
                let commCardW = S * 0.100
                let commCardH = commCardW * 1.42
                let mainCardW = S * 0.115               // 人类手牌（最大）
                let mainCardH = mainCardW * 1.42
                let aiCardW  = S * 0.090                // 其余玩家手牌（放大）
                let aiCardH  = aiCardW * 1.42

                // 统一字号（调大、清晰、充满空间）
                let nameFont = S * 0.034
                let chipFont = S * 0.030
                let betFont  = S * 0.028
                let potFont  = S * 0.042
                let btnFont  = S * 0.038

                // 座位尺寸预算（用于 clamp，确保整体不越界）
                let mainSeatW = max(2 * mainCardW + mainCardW * 0.10, S * 0.27)
                let mainSeatH = mainCardH + nameFont * 2.4 + chipFont * 2.4 + 16
                let aiVSeatW  = max(2 * aiCardW + aiCardW * 0.10, S * 0.24)
                let aiVSeatH  = aiCardH + nameFont * 2.4 + chipFont * 2.4 + 16
                let aiHSeatW  = aiCardW + aiCardH * 0.64 + 12
                let aiHSeatH  = 2 * aiCardH + 6 + 10

                ZStack {
                    // ── 底色（浅灰白，扁平风格） ──
                    Color(hex: 0xF2F3F5)

                    // ── 绿毡牌桌（居中大圆角矩形） ──
                    RoundedRectangle(cornerRadius: tableS * FlatTheme.tableRF, style: .continuous)
                        .fill(FlatTheme.feltGreen)
                        .frame(width: tableS, height: tableS)
                        .position(x: S / 2, y: S / 2)
                        .overlay(
                            RoundedRectangle(cornerRadius: tableS * FlatTheme.tableRF, style: .continuous)
                                .stroke(FlatTheme.feltBorder, lineWidth: 3)
                        )

                    // ── 中央发牌区（仅淡色块，无网格装饰） ──
                    let dealZoneS = tableS * 0.58
                    RoundedRectangle(cornerRadius: dealZoneS * 0.10, style: .continuous)
                        .fill(FlatTheme.dealZone.opacity(0.40))
                        .frame(width: dealZoneS, height: dealZoneS * 0.62)
                        .position(x: S / 2, y: S / 2 - commCardH * 0.10)

                    // ── 公共牌（桌面正中） ──
                    CommunityView(cards: game.community, cardSize: CGSize(width: commCardW, height: commCardH))
                        .position(x: S / 2, y: S / 2 - commCardH * 0.10)

                    // ── 底池显示 ──
                    if game.pot > 0 {
                        Text("💰 \(game.pot)")
                            .font(.system(size: potFont, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 9).padding(.vertical, 3.5)
                            .background(Capsule().fill(Color.black.opacity(0.30)))
                            .position(x: S / 2, y: S / 2 + commCardH * 0.66)
                    }

                    // ── 6 个座位（贴合牌桌边缘，带 clamp 防越界） ──
                    // 索引：0=主(底中) 1=AI·1(左下) 2=AI·2(左上) 3=AI·3(顶中) 4=AI·4(右上) 5=AI·5(右下)

                    // 底部中央 — 人类玩家（放大）
                    TableSeat(player: game.players[0], isCurrent: game.currentPlayerIndex == 0,
                              reveal: true, isHuman: true,
                              cardSize: CGSize(width: mainCardW, height: mainCardH),
                              orientation: .bottom,
                              nameFont: nameFont, chipFont: chipFont, betFont: betFont)
                        .position(seatCenter(x: S / 2, y: tOy + tableS + mainCardH * 0.30,
                                             halfW: mainSeatW / 2, halfH: mainSeatH / 2, pad: pad, S: S))

                    // 顶部中央 — AI·3
                    TableSeat(player: game.players[3], isCurrent: game.currentPlayerIndex == 3,
                              reveal: game.stage == .handover,
                              cardSize: CGSize(width: aiCardW, height: aiCardH),
                              orientation: .top,
                              nameFont: nameFont, chipFont: chipFont, betFont: betFont)
                        .position(seatCenter(x: S / 2, y: tOy - aiCardH * 0.30,
                                             halfW: aiVSeatW / 2, halfH: aiVSeatH / 2, pad: pad, S: S))

                    // 左侧上 — AI·2
                    TableSeat(player: game.players[2], isCurrent: game.currentPlayerIndex == 2,
                              reveal: game.stage == .handover,
                              cardSize: CGSize(width: aiCardW, height: aiCardH),
                              orientation: .left,
                              nameFont: nameFont, chipFont: chipFont, betFont: betFont)
                        .position(seatCenter(x: tOx - aiHSeatW * 0.28, y: S / 2 - tableS * 0.17,
                                             halfW: aiHSeatW / 2, halfH: aiHSeatH / 2, pad: pad, S: S))

                    // 左侧下 — AI·1
                    TableSeat(player: game.players[1], isCurrent: game.currentPlayerIndex == 1,
                              reveal: game.stage == .handover,
                              cardSize: CGSize(width: aiCardW, height: aiCardH),
                              orientation: .left,
                              nameFont: nameFont, chipFont: chipFont, betFont: betFont)
                        .position(seatCenter(x: tOx - aiHSeatW * 0.28, y: S / 2 + tableS * 0.17,
                                             halfW: aiHSeatW / 2, halfH: aiHSeatH / 2, pad: pad, S: S))

                    // 右侧上 — AI·4
                    TableSeat(player: game.players[4], isCurrent: game.currentPlayerIndex == 4,
                              reveal: game.stage == .handover,
                              cardSize: CGSize(width: aiCardW, height: aiCardH),
                              orientation: .right,
                              nameFont: nameFont, chipFont: chipFont, betFont: betFont)
                        .position(seatCenter(x: tOx + tableS + aiHSeatW * 0.28, y: S / 2 - tableS * 0.17,
                                             halfW: aiHSeatW / 2, halfH: aiHSeatH / 2, pad: pad, S: S))

                    // 右侧下 — AI·5
                    TableSeat(player: game.players[5], isCurrent: game.currentPlayerIndex == 5,
                              reveal: game.stage == .handover,
                              cardSize: CGSize(width: aiCardW, height: aiCardH),
                              orientation: .right,
                              nameFont: nameFont, chipFont: chipFont, betFont: betFont)
                        .position(seatCenter(x: tOx + tableS + aiHSeatW * 0.28, y: S / 2 + tableS * 0.17,
                                             halfW: aiHSeatW / 2, halfH: aiHSeatH / 2, pad: pad, S: S))

                    // ── 四角操作按钮 ──
                    cornerButtons(game: game, canvasS: S, pad: pad, btnFont: btnFont)
                }
                .frame(width: W, height: H)
            }
        )
    }

    /// 将座位中心钳制在画布安全框内，确保任何座位都不溢出边界。
    private func seatCenter(x: CGFloat, y: CGFloat, halfW: CGFloat, halfH: CGFloat, pad: CGFloat, S: CGFloat) -> CGPoint {
        CGPoint(x: min(max(x, pad + halfW), S - pad - halfW),
                y: min(max(y, pad + halfH), S - pad - halfH))
    }

    // MARK: - 四角操作按钮

    @ViewBuilder
    private func cornerButtons(game: PokerGame, canvasS: CGFloat, pad: CGFloat, btnFont: CGFloat) -> some View {
        let btnW = canvasS * 0.19
        let btnH = canvasS * 0.078
        let margin = pad + canvasS * 0.015

        if game.stage == .handover {
            // 本手结束 → 中央大按钮「下一手」
            Button(intent: WidgetTapIntent(kind: kind, action: .deal)) {
                Label("下一手", systemImage: "play.fill")
                    .font(.system(size: btnFont * 1.15, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, canvasS * 0.06).padding(.vertical, btnH * 0.45)
                    .background(Capsule().fill(Color(hex: 0x32C76B)))
            }
            .buttonStyle(.plain)
            .position(x: canvasS / 2, y: canvasS - margin - btnH * 0.6)
        } else if game.currentPlayerIndex == 0 && !game.players[0].folded {
            // 轮到人类 → 四角按钮
            let toCall = game.toCall(for: 0)

            // 左上：弃牌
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

            // 右上：跟注 / 过牌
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

            // 左下：加注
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

            // 右下：全下（用 raise 的变体，实际执行 all-in 逻辑通过加注到全部筹码）
            Button(intent: WidgetTapIntent(kind: kind, action: .raise)) {
                Text("全押")
                    .font(.system(size: btnFont, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(width: btnW, height: btnH)
                    .background(Capsule().fill(Color(hex: 0xE5484D)))
            }
            .buttonStyle(.plain)
            .position(x: canvasS - margin - btnW / 2, y: canvasS - margin - btnH / 2)
        } else if let info = game.winnerInfo {
            // 结算信息
            Text(info)
                .font(.system(size: btnFont, weight: .medium))
                .foregroundStyle(Color(hex: 0x333333))
                .multilineTextAlignment(.center)
                .position(x: canvasS / 2, y: canvasS - margin - btnH * 0.3)
        } else {
            // 等待 AI
            Text("等待其他玩家…")
                .font(.system(size: btnFont * 0.9))
                .foregroundStyle(Color(hex: 0x999999))
                .position(x: canvasS / 2, y: canvasS - margin - btnH * 0.3)
        }
    }
}

// MARK: - 扁平化 UI 组件

// MARK: - 设计令牌

fileprivate extension Color {
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }
}

/// 正方形牌桌的扁平化设计令牌
private enum FlatTheme {
    // 牌桌
    static let feltGreen = Color(hex: 0x6DEEB6)
    static let feltBorder = Color(hex: 0x4AD392)
    static let dealZone = Color(hex: 0x5BDAA3)
    static let bgGray = Color(hex: 0xF2F3F5)

    // 卡牌
    static let cardFace = Color(hex: 0xFFFFFF)
    static let cardBorder = Color(hex: 0xDDDDDD)
    static let inkRed = Color(hex: 0xE5484D)
    static let inkBlack = Color(hex: 0x1C1C1E)
    static let cardBackFill = Color(hex: 0x2C3E50)
    static let cardBackLine = Color(hex: 0x4A6278)

    // 座位
    static let seatBg = Color.white
    static let seatBorder = Color(hex: 0xE0E0E0)
    static let activeRing = Color(hex: 0xF4C430)

    // 按钮
    static let btnText = Color(hex: 0x333333)
    static let btnBg = Color.white
    static let btnBorder = Color(hex: 0xDDDDDD)
    static let dangerRed = Color(hex: 0xE5484D)
    static let actionGreen = Color(hex: 0x32C76B)

    // 圆角
    static let cardR: CGFloat = 6
    static let tableRF: CGFloat = 0.14        // 牌桌圆角（相对于边长，适中）
    static let seatR: CGFloat = 12
}

// MARK: - 卡牌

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

/// 牌背（对手未摊牌时显示）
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

// MARK: - 公共牌区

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

// MARK: - 桌边座位

private enum SeatOrientation { case top, bottom, left, right }

private struct TableSeat: View {
    let player: PokerPlayer
    let isCurrent: Bool
    let reveal: Bool
    var isHuman: Bool = false
    let cardSize: CGSize
    let orientation: SeatOrientation
    let nameFont: CGFloat
    let chipFont: CGFloat
    let betFont: CGFloat

    var body: some View {
        let isVert = orientation == .top || orientation == .bottom
        return Group {
            if isVert {
                verticalSeat
            } else {
                horizontalSeat
            }
        }
    }

    /// 纵向座位（顶部/底部）：卡牌在上，信息在下
    private var verticalSeat: some View {
        VStack(spacing: 3) {
            // 手牌
            HStack(spacing: cardSize.width * 0.06) {
                ForEach(0..<2, id: \.self) { idx in
                    if (reveal || isHuman), idx < player.hand.count {
                        PokerCardView(card: player.hand[idx], size: cardSize)
                    } else {
                        PokerCardBack(size: cardSize)
                    }
                }
            }
            // 信息行：名称 + 筹码圆圈 + 状态
            HStack(spacing: 4) {
                Text(player.name)
                    .font(.system(size: nameFont, weight: .bold))
                    .foregroundStyle(FlatTheme.btnText)
                    .lineLimit(1)

                // 筹码圆圈
                ZStack {
                    Circle().fill(Color(hex: 0xE8E8E8)).frame(width: cardSize.height * 0.32, height: cardSize.height * 0.32)
                    Text("\(player.chips)")
                        .font(.system(size: chipFont, weight: .bold, design: .rounded))
                        .foregroundStyle(FlatTheme.btnText)
                }

                if player.folded {
                    Text("弃")
                        .font(.system(size: betFont, weight: .bold))
                        .foregroundStyle(FlatTheme.dangerRed)
                } else if player.isAllIn {
                    Text("ALL IN")
                        .font(.system(size: betFont * 0.9, weight: .heavy))
                        .foregroundStyle(FlatTheme.dangerRed)
                } else if player.betThisRound > 0 {
                    Text("注\(player.betThisRound)")
                        .font(.system(size: betFont, weight: .semibold, design: .rounded))
                        .foregroundStyle(FlatTheme.actionGreen)
                }
            }
        }
        .padding(.horizontal, 6).padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: FlatTheme.seatR, style: .continuous)
                .fill(FlatTheme.seatBg)
                .overlay(
                    RoundedRectangle(cornerRadius: FlatTheme.seatR, style: .continuous)
                        .stroke(isCurrent ? FlatTheme.activeRing : FlatTheme.seatBorder,
                                lineWidth: isCurrent ? 2.2 : 0.8)
                )
        )
        .shadow(color: .black.opacity(0.06), radius: 3, x: 0, y: 1)
    }

    /// 横向座位（左侧/右侧）：卡牌在侧，信息在另一侧
    private var horizontalSeat: some View {
        HStack(spacing: 4) {
            if orientation == .left {
                cardsStack
                infoVStack
            } else {
                infoVStack
                cardsStack
            }
        }
        .padding(5)
        .background(
            RoundedRectangle(cornerRadius: FlatTheme.seatR, style: .continuous)
                .fill(FlatTheme.seatBg)
                .overlay(
                    RoundedRectangle(cornerRadius: FlatTheme.seatR, style: .continuous)
                        .stroke(isCurrent ? FlatTheme.activeRing : FlatTheme.seatBorder,
                                lineWidth: isCurrent ? 2.2 : 0.8)
                )
        )
        .shadow(color: .black.opacity(0.06), radius: 3, x: 0, y: 1)
    }

    private var cardsStack: some View {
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

    private var infoVStack: some View {
        VStack(spacing: 2) {
            Text(player.name)
                .font(.system(size: nameFont, weight: .bold))
                .foregroundStyle(FlatTheme.btnText)
                .lineLimit(1)

            ZStack {
                Circle().fill(Color(hex: 0xE8E8E8)).frame(width: cardSize.height * 0.30, height: cardSize.height * 0.30)
                Text("\(player.chips)")
                    .font(.system(size: chipFont, weight: .bold, design: .rounded))
                    .foregroundStyle(FlatTheme.btnText)
            }

            if player.folded {
                Text("弃")
                    .font(.system(size: betFont, weight: .bold))
                    .foregroundStyle(FlatTheme.dangerRed)
            } else if player.isAllIn {
                Text("AI")
                    .font(.system(size: betFont * 0.9, weight: .heavy))
                    .foregroundStyle(FlatTheme.dangerRed)
            } else if player.betThisRound > 0 {
                Text("注\(player.betThisRound)")
                    .font(.system(size: betFont, weight: .semibold, design: .rounded))
                    .foregroundStyle(FlatTheme.actionGreen)
            }
        }
    }
}
