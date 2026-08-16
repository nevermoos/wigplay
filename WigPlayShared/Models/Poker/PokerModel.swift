import Foundation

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

/// 玩家本手可执行的下注动作（纯模型内部使用，避免对 AppIntents 的依赖）。
public enum PokerMove: String, Codable {
    case fold, check, call, raise, allIn
}

public struct PokerPlayer: Codable, Equatable {
    public var name: String
    /// 身份色（用于 UI 浅色底色垫底区分，不依赖「AI 一二三四五」式命名）
    public var seatHex: Int
    public var isHuman: Bool
    public var hand: [Card]
    /// 手头总筹码
    public var chips: Int
    /// 本局（本轮）已押筹码
    public var betThisRound: Int
    /// 本手累计已押筹码（边池结算用）
    public var totalBetThisHand: Int
    public var folded: Bool
    public var isAllIn: Bool
    public var hasActedThisRound: Bool

    public init(name: String, seatHex: Int, isHuman: Bool, chips: Int) {
        self.name = name
        self.seatHex = seatHex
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

/// 整场对局（筹码耗尽）的胜负结果。
public enum PokerMatchResult: Codable, Equatable {
    case win      // 你赢下整场
    case lose     // 电脑赢下整场
    case generic  // 平局 / 重置
}

public struct PokerGame: Codable, Equatable {
    public var players: [PokerPlayer]
    public var community: [Card]
    public var deck: Deck
    public var stage: PokerStage
    public var currentPlayerIndex: Int
    public var smallBlindIndex: Int
    public var bigBlindIndex: Int
    public var currentBet: Int
    public var minRaise: Int
    public var pot: Int
    public var winnerInfo: String?
    public var handNumber: Int
    /// 人类玩家通过加注滑杆选中的累计下注值（含已下注部分）。
    public var pendingRaise: Int = 0
    /// 本局结束时获胜玩家下标集合（用于左上角「赢」标签）。
    public var winnerIndices: [Int] = []
    /// 整场对局结束（有人筹码耗尽）后的胜负结果；nil 表示对局仍在进行。
    public var matchResult: PokerMatchResult? = nil
    /// 最近一次行动的玩家下标（用于 UI 逐帧展示「谁做了什么」）。
    public var lastActorIndex: Int? = nil
    /// 最近一次行动的描述文案（如「跟注 40」「加注到 120」「过牌」）。
    public var lastActionText: String? = nil

    public static let startingChips = 1000
    public static let bigBlind = 20
    public static let smallBlind = 10

    /// 屏幕顺时针座位顺序（玩家下标）：A(1)→B(2)→C(3)→你(0)→D(4)→E(5)。
    /// 与 Poker.swift 中 pokerSeatCenters 的固定座位映射一致：你恒居底中，
    /// A/B/C 在右侧自上向下、D/E 在左侧自下向上，整体构成顺时针闭环。
    /// 小盲 / 大盲沿此顺序每局同步顺时针推进一位，且包含人类玩家（不剔除）。
    static let clockwiseSeatOrder: [Int] = [1, 2, 3, 0, 4, 5]

    /// 返回某玩家在顺时针座位顺序上的下一位（到末尾则绕回开头）。
    static func nextClockwise(_ i: Int) -> Int {
        guard let pos = clockwiseSeatOrder.firstIndex(of: i) else {
            return (i + 1) % clockwiseSeatOrder.count
        }
        return clockwiseSeatOrder[(pos + 1) % clockwiseSeatOrder.count]
    }

    /// 座位调色板：人类用「你」+ 青色，其余按颜色命名，UI 以浅色底色垫底区分。
    private static let seatPalette: [(name: String, hex: Int)] = [
        ("你", 0x14B8A6),
        ("红", 0xEF4444),
        ("蓝", 0x3B82F6),
        ("绿", 0x22C55E),
        ("橙", 0xF59E0B),
        ("紫", 0xA855F7),
    ]

    public init() {
        self.players = Self.seatPalette.map {
            PokerPlayer(name: $0.name, seatHex: $0.hex, isHuman: $0.name == "你", chips: Self.startingChips)
        }
        self.community = []
        self.deck = Deck()
        self.stage = .handover
        self.currentPlayerIndex = 0
        self.smallBlindIndex = 0
        self.bigBlindIndex = 0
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

    /// 加注滑杆范围（单位：本轮额外投入的筹码增量）：
    /// min = 最小合法加注增量（跟注额 + 最低加注），max = 当前玩家剩余全部筹码。
    public func raiseAmountBounds() -> (min: Int, max: Int) {
        let i = currentPlayerIndex
        guard players.indices.contains(i), players[i].isHuman else {
            return (Self.bigBlind, Self.startingChips)
        }
        let toCall = max(0, currentBet - players[i].betThisRound)
        let maxInc = players[i].chips
        let minInc = min(toCall + minRaise, maxInc)
        return (minInc, maxInc)
    }

    /// 设定滑杆选中的加注数额（累计下注值），自动夹紧到合法范围。
    public mutating func setPendingRaise(_ amount: Int) {
        let (lo, hi) = raiseAmountBounds()
        pendingRaise = min(max(amount, lo), hi)
    }

    private func canAct(_ i: Int) -> Bool {
        guard players.indices.contains(i) else { return false }
        return !players[i].folded && !players[i].isAllIn
    }

    private func nextToAct(from index: Int) -> Int? {
        var i = index
        for _ in 0..<players.count {
            i = Self.nextClockwise(i)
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
        // 重置判定：用户筹码归零，或 5 个电脑玩家筹码全为 0 → 整局重置为初始 1000。
        let humanBust = players[0].chips <= 0
        let aiBust = players.dropFirst().allSatisfy { $0.chips <= 0 }
        if humanBust || aiBust {
            resetAll()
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
        self.winnerIndices = []
        self.pendingRaise = 0
        lastActorIndex = nil
        lastActionText = nil
        handNumber += 1

        // 盲注轮转：沿屏幕顺时针座位顺序（clockwiseSeatOrder）每局推进一位。
        // 小盲顺时针走到下一位（即上一手大盲的位置），大盲恒为小盲顺时针下一位，
        // 二者同步转动且包含人类玩家。
        smallBlindIndex = Self.nextClockwise(smallBlindIndex)
        bigBlindIndex = Self.nextClockwise(smallBlindIndex)

        // 电脑玩家筹码归零后本手自动弃牌（不发放盲注、不参战）。
        for i in 1..<players.count where players[i].chips <= 0 {
            players[i].folded = true
            players[i].hasActedThisRound = true
        }

        for _ in 0..<2 {
            for i in 0..<players.count {
                if let c = deck.deal() { players[i].hand.append(c) }
            }
        }

        var maxBlind = 0
        if postBlind(smallBlindIndex, amount: Self.smallBlind) { maxBlind = max(maxBlind, Self.smallBlind) }
        if postBlind(bigBlindIndex, amount: Self.bigBlind) { maxBlind = max(maxBlind, Self.bigBlind) }

        currentBet = maxBlind
        minRaise = Self.bigBlind
        stage = .preflop
        currentPlayerIndex = Self.nextClockwise(bigBlindIndex)
        advanceToFirstActor()
    }

    /// 仅对仍有筹码的座位发放盲注（0 筹码的自动弃牌座位跳过）。
    @discardableResult
    private mutating func postBlind(_ i: Int, amount: Int) -> Bool {
        guard !players[i].folded else { return false }
        postBet(player: i, amount: amount)
        return true
    }

    private mutating func resetAll() {
        for i in 0..<players.count {
            players[i].chips = Self.startingChips
        }
        handNumber = 0
        self.winnerIndices = []
        self.pendingRaise = 0
        self.matchResult = nil
    }

    private mutating func advanceToFirstActor() {
        if !canAct(currentPlayerIndex) {
            if let n = nextToAct(from: currentPlayerIndex) { currentPlayerIndex = n }
        }
    }

    public mutating func applyMove(_ move: PokerMove, for i: Int) {
        guard stage != .handover, stage != .showdown else { return }
        guard i == currentPlayerIndex else { return }
        guard canAct(i) else { return }

        let toCallBefore = toCall(for: i)
        switch move {
        case .fold:
            players[i].folded = true
        case .check:
            guard toCall(for: i) == 0 else { return }
        case .call:
            let toCall = toCall(for: i)
            if toCall > 0 { postBet(player: i, amount: toCall) }
        case .raise:
            performRaise(for: i, allIn: false)
        case .allIn:
            performRaise(for: i, allIn: true)
        }
        players[i].hasActedThisRound = true
        lastActorIndex = i
        lastActionText = Self.actionText(move,
                                         toCall: toCallBefore,
                                         betAfter: players[i].betThisRound,
                                         allIn: players[i].isAllIn)
    }

    /// 生成行动徽标文案（如「跟注 40」「加注到 120」「过牌」「全下」）。
    private static func actionText(_ move: PokerMove, toCall: Int, betAfter: Int, allIn: Bool) -> String {
        switch move {
        case .fold:  return "弃牌"
        case .check: return "过牌"
        case .call:  return toCall > 0 ? "跟注 \(toCall)" : "过牌"
        case .raise: return allIn ? "全下 \(betAfter)" : "加注到 \(betAfter)"
        case .allIn: return "全下 \(betAfter)"
        }
    }

    /// 加注 / 全下。全下若不足以构成完整最小加注（short all-in），
    /// 不重新开启其他已行动玩家的下注轮（符合标准规则）。
    private mutating func performRaise(for i: Int, allIn: Bool) {
        let maxBet = players[i].betThisRound + players[i].chips
        let target = allIn ? maxBet : currentBet + minRaise
        if target <= players[i].betThisRound {
            // 连跟注都无力支付 → 直接全下剩余筹码。
            postBet(player: i, amount: players[i].chips)
            return
        }
        let amount = min(target - players[i].betThisRound, players[i].chips)
        let prevMax = currentBet
        postBet(player: i, amount: amount)
        let raiseSize = players[i].betThisRound - prevMax
        if players[i].betThisRound > prevMax {
            currentBet = players[i].betThisRound
        }
        if raiseSize >= minRaise {
            minRaise = max(minRaise, raiseSize)
            for j in 0..<players.count where j != i {
                if canAct(j) { players[j].hasActedThisRound = false }
            }
        }
    }

    /// 人类玩家使用滑杆选中的增量加注。
    private mutating func performHumanRaise() {
        let i = currentPlayerIndex
        let (lo, hi) = raiseAmountBounds()
        let inc = (pendingRaise >= lo && pendingRaise <= hi) ? pendingRaise : lo
        let amount = min(inc, players[i].chips)
        guard amount > 0 else { return }
        let prevMax = currentBet
        postBet(player: i, amount: amount)
        let raiseSize = players[i].betThisRound - prevMax
        if players[i].betThisRound > prevMax {
            currentBet = players[i].betThisRound
        }
        if raiseSize >= minRaise {
            minRaise = max(minRaise, raiseSize)
            for j in 0..<players.count where j != i {
                if canAct(j) { players[j].hasActedThisRound = false }
            }
        }
        players[i].hasActedThisRound = true
        pendingRaise = 0
        lastActorIndex = i
        lastActionText = players[i].isAllIn
            ? "全下 \(players[i].betThisRound)"
            : "加注到 \(players[i].betThisRound)"
    }

    /// 整场对局（筹码耗尽）结束后判定胜负。
    private mutating func finalizeMatchIfNeeded() {
        guard stage == .handover else { return }
        let humanBust = players[0].chips <= 0
        let aiBust = players.dropFirst().allSatisfy { $0.chips <= 0 }
        guard humanBust || aiBust else { return }
        let humanChips = players[0].chips
        if humanChips > 0 {
            self.matchResult = .win
        } else if players.dropFirst().contains(where: { $0.chips > 0 }) {
            self.matchResult = .lose
        } else {
            self.matchResult = .generic
        }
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
        // 进入新的一条街（翻牌/转牌/河牌），清掉上一街的行动徽标。
        lastActorIndex = nil
        lastActionText = nil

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
        currentPlayerIndex = smallBlindIndex
        advanceToFirstActor()
    }

    private mutating func runOutBoard() {
        while community.count < 5 {
            if let c = deck.deal() { community.append(c) } else { break }
        }
    }

    // MARK: - 结算（含边池）

    internal mutating func resolve() {
        runOutBoard()
        let active = players.enumerated().filter { !$0.element.folded }
        if active.count == 1 {
            let w = active[0].offset
            players[w].chips += pot
            winnerInfo = "\(players[w].name) 胜 · 其余弃牌"
            pot = 0
            stage = .handover
            self.winnerIndices = [w]
            finalizeMatchIfNeeded()
            return
        }
        settle()

        let winners = bestWinners(among: active.map { $0.offset })
        let names = winners.map { players[$0].name }.joined(separator: "、")
        let desc = winners.first
            .map { HandEvaluator.evaluate(Array(players[$0].hand + community)).description } ?? ""
        winnerInfo = "\(names) 胜 · \(desc)"
        pot = 0
        stage = .handover
        self.winnerIndices = winners
        finalizeMatchIfNeeded()
    }

    /// 按各玩家本手累计下注（totalBetThisHand）构建分层边池并分配给最优牌型者。
    private mutating func settle() {
        let contributions = players.map { $0.totalBetThisHand }
        let levels = Array(Set(contributions.filter { $0 > 0 })).sorted()
        var prev = 0
        for level in levels {
            let layer = level - prev
            guard layer > 0 else { prev = level; continue }
            let inLayer = players.enumerated().filter { $0.element.totalBetThisHand >= level }
            let potAmount = layer * inLayer.count
            let eligible = inLayer.filter { !$0.element.folded }
            let claimers = eligible.isEmpty
                ? bestWinners(among: players.enumerated().filter { !$0.element.folded }.map { $0.offset })
                : bestWinners(among: eligible.map { $0.offset })
            award(potAmount, to: claimers)
            prev = level
        }
    }

    private func bestWinners(among indices: [Int]) -> [Int] {
        var best: HandValue?
        var winners: [Int] = []
        for i in indices {
            let hv = HandEvaluator.evaluate(Array(players[i].hand + community))
            if best == nil || hv > best! { best = hv; winners = [i] }
            else if hv == best! { winners.append(i) }
        }
        return winners
    }

    private mutating func award(_ amount: Int, to winners: [Int]) {
        guard !winners.isEmpty, amount > 0 else { return }
        let share = amount / winners.count
        var rem = amount - share * winners.count
        for w in winners {
            let extra = rem > 0 ? 1 : 0
            players[w].chips += share + extra
            if rem > 0 { rem -= 1 }
        }
    }

    // MARK: - AI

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

    private func aiMove(for i: Int) -> PokerMove {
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
            return (potOdds < 0.15 && p.chips >= toCall) ? .call : .fold
        }
        if strength > 0.75 { return .raise }
        return .call
    }

    // MARK: - Public entry points (called by the widget intent)

    /// 人类行动后只做结算推进，**不**立刻跑完所有电脑玩家——
    /// 电脑的后续行动由 `aiStep()` 逐个执行，供逐帧动画播放。
    public mutating func applyHumanMove(_ move: PokerMove) {
        guard stage != .handover, stage != .showdown else { return }
        guard currentPlayerIndex < players.count,
              players[currentPlayerIndex].isHuman, canAct(currentPlayerIndex) else { return }
        if move == .raise {
            performHumanRaise()
        } else {
            applyMove(move, for: currentPlayerIndex)
        }
        advance()
    }

    /// 开启下一手：发牌 + 盲注。第一个行动者若是电脑，
    /// 也交给 `aiStep()` 逐步执行（不在一次调用里跑完）。
    public mutating func startNextHand() {
        guard stage == .handover else { return }
        startHand()
    }

    /// 让当前轮到的电脑玩家行动一步（供逐帧动画调用）。
    /// 返回 true 表示牌局状态发生了推进（可继续调用以播放下一帧）；
    /// 返回 false 表示轮到人类玩家，或本手已经结束。
    @discardableResult
    public mutating func aiStep() -> Bool {
        if stage == .handover || stage == .showdown { return false }
        let active = players.enumerated().filter { !$0.element.folded }
        if active.count <= 1 { resolve(); return true }
        guard players.indices.contains(currentPlayerIndex) else { return false }
        let cur = currentPlayerIndex
        // 轮到人类（且人类还能行动）→ 停下来等人类操作。
        if players[cur].isHuman && canAct(cur) { return false }
        // 当前玩家已全下/弃牌等无法行动 → 跳过他（也作为一帧，让轮转可见）。
        if !canAct(cur) { advance(); return true }
        let move = aiMove(for: cur)
        applyMove(move, for: cur)
        advance()
        return true
    }
}
