import SwiftUI

/// 15×15 Gomoku (Five-in-a-Row) widget template.
public struct GomokuTemplate: WidgetGameTemplate {
    public typealias State = GomokuGame

    public let kind = "gomoku"
    public let displayName = "五子棋"
    public let description = "15×15 五子棋：点击空格落子，五子连珠即胜。"
    public let rows = 15
    public let cols = 15
    public let accentColor = Color.blue

    public func initialState() -> GomokuGame { GomokuGame(size: 15) }

    public func applyTap(_ s: inout GomokuGame, at p: GridPosition) -> TapResult {
        guard s.winner == nil else { return .rejected }
        guard p.row >= 0 && p.row < s.size && p.col >= 0 && p.col < s.size else { return .rejected }
        guard s.board[p.row][p.col] == .none else { return .rejected }

        s.board[p.row][p.col] = s.current
        s.lastMove = p

        if checkWin(s, at: p, stone: s.current) {
            s.winner = s.current
            return .gameOver(winner: s.current == .black ? "黑棋" : "白棋")
        }

        s.current = (s.current == .black) ? .white : .black
        return .accepted
    }

    public func cellView(state s: GomokuGame, position p: GridPosition) -> GomokuCellView {
        GomokuCellView(stone: s.board[p.row][p.col], isLast: s.lastMove == p)
    }
}

/// One board intersection.
public struct GomokuCellView: View {
    let stone: Stone
    let isLast: Bool

    public var body: some View {
        ZStack {
            Color.clear
            if stone != .none {
                Circle()
                    .fill(stone == .black ? Color.black : Color.white)
                    .overlay(Circle().stroke(Color.gray.opacity(0.6), lineWidth: 1))
                    .padding(2)
            }
            if isLast {
                Circle()
                    .stroke(Color.red, lineWidth: 2)
                    .padding(2)
            }
        }
    }
}

/// Win detection: counts consecutive same-color stones in the four axes
/// through `p`; 5 or more means a win.
private func checkWin(_ g: GomokuGame, at p: GridPosition, stone: Stone) -> Bool {
    let directions = [(1, 0), (0, 1), (1, 1), (1, -1)]
    for (dr, dc) in directions {
        var count = 1
        for sign in [1, -1] {
            var r = p.row + dr * sign
            var c = p.col + dc * sign
            while r >= 0 && r < g.size && c >= 0 && c < g.size && g.board[r][c] == stone {
                count += 1
                r += dr * sign
                c += dc * sign
            }
        }
        if count >= 5 { return true }
    }
    return false
}
