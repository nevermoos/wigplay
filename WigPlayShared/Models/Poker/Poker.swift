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
            PokerPlayer(name: "你", isHuman: true, chips: Self.startingChips),
            PokerPlayer(name: "AI·左", isHuman: false, chips: Self.startingChips),
            PokerPlayer(name: "AI·右", isHuman: false, chips: Self.startingChips),
            PokerPlayer(name: "AI·对", isHuman: false, chips: Self.startingChips),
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
    public let description = "1 名玩家对 3 名 AI 的德州扑克人机对战。"
    public let rows = 1
    public let cols = 1
    public let accentColor = Color.green
    public let supportsUndo = false
    public let showsBoardGrid = false
    public let supportsAI = false

    /// 组件画布底色（与牌桌一致的绿色渐变）。同时作为 WidgetKit 的
    /// `containerBackground`，确保组件整体（含圆角边缘）不再透出白色。
    public static var widgetBackground: some View {
        LinearGradient(colors: [PokerTheme.feltTop, PokerTheme.feltEdge],
                       startPoint: .top, endPoint: .bottom)
    }

    public func initialState() -> PokerGame { PokerGame() }

    public func applyTap(_ s: inout PokerGame, at p: GridPosition) -> TapResult { .rejected }

    public func cellView(state: PokerGame, position: GridPosition) -> EmptyView { EmptyView() }

    public func applyIntentAction(_ s: inout PokerGame, action: WidgetAction) -> TapResult {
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
        let game = (try? JSONDecoder().decode(PokerGame.self, from: stateData)) ?? PokerGame()
        return AnyView(
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height

                // 确定性尺寸预算：所有区域高度 / 卡牌尺寸都只由「固定的组件尺寸」
                // 推导，绝不依赖游戏状态。这样内容永远不溢出、也不会随状态回流缩放。
                let outerPad: CGFloat = 8
                let gap: CGFloat = 6
                let innerPad: CGFloat = 6
                let headerH = min(max(h * 0.07, 20), 26)
                let actionH = min(max(h * 0.105, 36), 46)

                let humanCardW = min(max(w * 0.11, 32), 44)
                let humanCardH = humanCardW / 0.7
                let humanH = humanCardH + 16

                let tableH = max(80.0, h - outerPad * 2 - headerH - actionH - humanH - gap * 3)
                let tableInnerH = tableH - innerPad * 2

                // 公共牌与对手手牌的高度受台面可用高度约束，保证整桌不溢出。
                let commCardW = min(max(w * 0.115, 28), 48)
                let commCardH = min(commCardW / 0.7, tableInnerH * 0.42)
                let aiCardW = min(max(w * 0.08, 23), 26)
                let aiCardH = min(aiCardW / 0.7, tableInnerH * 0.42)

                VStack(spacing: gap) {
                    // Header: 标题 + 阶段徽章 + 手数
                    HStack(spacing: 6) {
                        Image(systemName: "suit.spade.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                        Text("德州扑克")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Spacer(minLength: 0)
                        StageBadge(stage: game.stage)
                        Text("第 \(game.handNumber) 手")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .frame(height: headerH)
                    .padding(.horizontal, 4)

                    // 牌桌台面
                    ZStack {
                        RoundedRectangle(cornerRadius: PokerTheme.tableRadius, style: .continuous)
                            .fill(LinearGradient(colors: [PokerTheme.feltTop, PokerTheme.feltBottom],
                                                 startPoint: .top, endPoint: .bottom))
                            .overlay(RoundedRectangle(cornerRadius: PokerTheme.tableRadius, style: .continuous)
                                .stroke(PokerTheme.rail, lineWidth: 4))
                        VStack(spacing: gap) {
                            // 三位对手环绕台面顶部（紧凑横向席位）
                            HStack(spacing: 6) {
                                SeatView(player: game.players[1], isCurrent: game.currentPlayerIndex == 1, reveal: game.stage == .handover, cardW: aiCardW, cardH: aiCardH)
                                SeatView(player: game.players[2], isCurrent: game.currentPlayerIndex == 2, reveal: game.stage == .handover, cardW: aiCardW, cardH: aiCardH)
                                SeatView(player: game.players[3], isCurrent: game.currentPlayerIndex == 3, reveal: game.stage == .handover, cardW: aiCardW, cardH: aiCardH)
                            }
                            // 公共牌 + 底池
                            VStack(spacing: 4) {
                                CommunityView(cards: game.community, cardW: commCardW, cardH: commCardH)
                                HStack(spacing: 4) {
                                    Image(systemName: "banknote.fill")
                                        .font(.system(size: 11))
                                        .foregroundStyle(PokerTheme.potGold)
                                    Text("底池 \(game.pot)")
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundStyle(PokerTheme.potGold)
                                    Spacer(minLength: 0)
                                    if game.currentPlayerIndex == 0 && game.stage != .handover {
                                        let tc = game.toCall(for: 0)
                                        Text(tc == 0 ? "该你过牌" : "需跟 \(tc)")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(tc == 0 ? Color.white.opacity(0.85) : PokerTheme.turnGold)
                                    }
                                }
                                .padding(.horizontal, 6)
                            }
                        }
                        .padding(innerPad)
                    }
                    .frame(maxWidth: .infinity, minHeight: tableH, maxHeight: tableH)

                    // 玩家座位（放大突出）
                    SeatView(player: game.players[0], isCurrent: game.currentPlayerIndex == 0, reveal: true, isHuman: true, cardW: humanCardW, cardH: humanCardH)

                    // 操作区 / 状态
                    actionArea(game: game)
                        .frame(maxWidth: .infinity, minHeight: actionH, maxHeight: actionH)
                }
                .padding(outerPad)
                .frame(width: w, height: h)
                .background(PokerTemplate.widgetBackground)
            }
        )
    }

    /// 底部操作 / 状态条。轮到人类时用既有的 `PokerActionBar`；否则显示「下一手」或状态文案。
    private func actionArea(game: PokerGame) -> some View {
        Group {
            if game.stage == .handover {
                Button(intent: WidgetTapIntent(kind: kind, action: .deal)) {
                    Label("下一手", systemImage: "play.circle.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, 22).padding(.vertical, 8)
                        .background(PokerTheme.raiseGreen.opacity(0.25))
                        .foregroundStyle(PokerTheme.raiseGreen)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
            } else if game.currentPlayerIndex == 0 && !game.players[0].folded {
                PokerActionBar(game: game, kind: kind)
            } else {
                Text(game.winnerInfo ?? "等待其他玩家行动…")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.8))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 6)
            }
        }
    }
}

// MARK: - Poker UI pieces

// MARK: - Design tokens

fileprivate extension Color {
    /// Builds a `Color` from an `0xRRGGBB` integer literal.
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }
}

/// Central design language for the poker table widget. Keeping every color,
/// radius and card dimension in one place makes the board read as a single
/// coherent "table" instead of a pile of ad-hoc stacks.
private enum PokerTheme {
    // Felt (牌桌台面)
    static let feltTop = Color(hex: 0x12794F)
    static let feltBottom = Color(hex: 0x0B5436)
    static let feltEdge = Color(hex: 0x063A25)
    static let rail = Color(hex: 0x07291B)           // 桌沿外圈

    // Cards (卡牌)
    static let cardFace = Color(hex: 0xFAFAFC)
    static let cardBack = Color(hex: 0x16284D)
    static let cardBackAccent = Color(hex: 0x2E4A86)
    static let cardBorder = Color(hex: 0xD5D8E0)
    static let inkRed = Color(hex: 0xE5484D)
    static let inkBlack = Color(hex: 0x1C1C1E)

    // Accents (强调)
    static let turnGold = Color(hex: 0xF4C430)        // 当前行动者
    static let danger = Color(hex: 0xE5484D)          // 弃牌 / 全下
    static let callBlue = Color(hex: 0x3B82F6)
    static let raiseGreen = Color(hex: 0x32C76B)
    static let potGold = Color(hex: 0xF4C430)

    // Radii (圆角)
    static let cardRadius: CGFloat = 5
    static let seatRadius: CGFloat = 12
    static let tableRadius: CGFloat = 24
}

private struct PokerCardView: View {
    let card: Card
    var size: CGSize = CGSize(width: 34, height: 48)

    private var ink: Color {
        card.suit.isRed ? PokerTheme.inkRed : PokerTheme.inkBlack
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: PokerTheme.cardRadius, style: .continuous)
                .fill(PokerTheme.cardFace)
                .shadow(color: .black.opacity(0.28), radius: 1.5, x: 0, y: 1)
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    VStack(spacing: -1) {
                        Text(card.rank.label)
                            .font(.system(size: size.height * 0.27, weight: .bold, design: .rounded))
                        Text(card.suit.symbol)
                            .font(.system(size: size.height * 0.24))
                    }
                    Spacer(minLength: 0)
                }
                Spacer(minLength: 0)
                Text(card.suit.symbol)
                    .font(.system(size: size.height * 0.46, weight: .semibold))
                Spacer(minLength: 0)
            }
            .padding(EdgeInsets(top: 3, leading: 4, bottom: 3, trailing: 4))
            .foregroundStyle(ink)
        }
        .overlay(RoundedRectangle(cornerRadius: PokerTheme.cardRadius, style: .continuous)
            .stroke(PokerTheme.cardBorder, lineWidth: 0.75))
        .frame(width: size.width, height: size.height)
    }
}

/// Face-down card used for opponents' hole cards before showdown.
private struct PokerCardBack: View {
    var size: CGSize = CGSize(width: 28, height: 40)
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: PokerTheme.cardRadius, style: .continuous)
                .fill(PokerTheme.cardBack)
                .shadow(color: .black.opacity(0.28), radius: 1.5, x: 0, y: 1)
            RoundedRectangle(cornerRadius: PokerTheme.cardRadius * 0.6, style: .continuous)
                .stroke(PokerTheme.cardBackAccent, lineWidth: 1)
                .padding(3)
            Text("♣")
                .font(.system(size: size.height * 0.3, weight: .bold))
                .foregroundStyle(PokerTheme.cardBackAccent)
        }
        .frame(width: size.width, height: size.height)
    }
}

private struct CommunityView: View {
    let cards: [Card]
    let cardW: CGFloat
    let cardH: CGFloat
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<5, id: \.self) { i in
                if i < cards.count {
                    PokerCardView(card: cards[i], size: CGSize(width: cardW, height: cardH))
                } else {
                    RoundedRectangle(cornerRadius: PokerTheme.cardRadius, style: .continuous)
                        .stroke(Color.white.opacity(0.35), lineWidth: 1)
                        .frame(width: cardW, height: cardH)
                }
            }
        }
    }
}

private struct SeatView: View {
    let player: PokerPlayer
    let isCurrent: Bool
    let reveal: Bool
    var isHuman: Bool = false
    let cardW: CGFloat
    let cardH: CGFloat

    var body: some View {
        HStack(spacing: 5) {
            // 手牌（对手在摊牌前显示牌背）
            HStack(spacing: 3) {
                ForEach(0..<2, id: \.self) { idx in
                    if (reveal || player.isHuman), idx < player.hand.count {
                        PokerCardView(card: player.hand[idx], size: CGSize(width: cardW, height: cardH))
                    } else {
                        PokerCardBack(size: CGSize(width: cardW, height: cardH))
                    }
                }
            }
            // 信息列：昵称 + 筹码 + 下注 / 状态
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 2) {
                    if isCurrent {
                        Image(systemName: "hand.point.up.fill")
                            .font(.system(size: isHuman ? 11 : 9))
                            .foregroundStyle(PokerTheme.turnGold)
                    }
                    Text(player.name)
                        .font(.system(size: isHuman ? 12 : 10, weight: .semibold))
                        .lineLimit(1)
                        .foregroundStyle(.white)
                }
                HStack(spacing: 2) {
                    Image(systemName: "circle.grid.3x3.fill")
                        .font(.system(size: isHuman ? 9 : 8))
                    Text("\(player.chips)")
                        .font(.system(size: isHuman ? 11 : 9, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.white.opacity(0.92))
                if player.folded {
                    Text("弃牌")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(PokerTheme.danger.opacity(0.9))
                } else if player.isAllIn {
                    Text("全下")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(PokerTheme.danger)
                } else if player.betThisRound > 0 {
                    // 对手用更紧凑的「注 X」以适配狭窄席位；人类席位空间充足用完整文案。
                    let betLabel = isHuman ? "下注 \(player.betThisRound)" : "注 \(player.betThisRound)"
                    Text(betLabel)
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .padding(.horizontal, 5).padding(.vertical, 1)
                        .background(PokerTheme.turnGold.opacity(0.22))
                        .foregroundStyle(PokerTheme.turnGold)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: PokerTheme.seatRadius, style: .continuous)
                .fill(isCurrent ? PokerTheme.turnGold.opacity(0.18) : Color.white.opacity(0.08))
                .overlay(RoundedRectangle(cornerRadius: PokerTheme.seatRadius, style: .continuous)
                    .stroke(isCurrent ? PokerTheme.turnGold : Color.white.opacity(0.12), lineWidth: isCurrent ? 2 : 1))
        )
    }
}

/// 阶段进度徽章：翻前 / 翻牌圈 / 转牌圈 / 河牌圈 / 摊牌 / 本手结束。
private struct StageBadge: View {
    let stage: PokerStage

    private var label: String {
        switch stage {
        case .preflop: return "翻前"
        case .flop: return "翻牌圈"
        case .turn: return "转牌圈"
        case .river: return "河牌圈"
        case .showdown: return "摊牌"
        case .handover: return "本手结束"
        }
    }

    var body: some View {
        Text(label)
            .font(.system(size: 10, weight: .semibold))
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background(Capsule().fill(PokerTheme.turnGold.opacity(0.2)))
            .foregroundStyle(PokerTheme.turnGold)
    }
}

private struct PokerActionBar: View {
    let game: PokerGame
    let kind: String
    var body: some View {
        let toCall = game.toCall(for: 0)
        HStack(spacing: 8) {
            Spacer()
            Button(intent: WidgetTapIntent(kind: kind, action: .fold)) {
                Label("弃牌", systemImage: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .padding(.horizontal, 14).padding(.vertical, 7)
                    .background(PokerTheme.danger.opacity(0.22))
                    .foregroundStyle(PokerTheme.danger)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            if toCall == 0 {
                Button(intent: WidgetTapIntent(kind: kind, action: .check)) {
                    Label("过牌", systemImage: "checkmark")
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.horizontal, 14).padding(.vertical, 7)
                        .background(Color.white.opacity(0.16))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            } else {
                Button(intent: WidgetTapIntent(kind: kind, action: .call)) {
                    Label("跟注 \(toCall)", systemImage: "hand.raised")
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.horizontal, 14).padding(.vertical, 7)
                        .background(PokerTheme.callBlue.opacity(0.30))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            Button(intent: WidgetTapIntent(kind: kind, action: .raise)) {
                Label("加注", systemImage: "arrow.up")
                    .font(.system(size: 13, weight: .semibold))
                    .padding(.horizontal, 14).padding(.vertical, 7)
                    .background(PokerTheme.raiseGreen.opacity(0.34))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            Spacer()
        }
    }
}
