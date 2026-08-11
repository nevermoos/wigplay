import SwiftUI

/// 15×15 Gomoku (Five-in-a-Row) widget template.
public struct GomokuTemplate: WidgetGameTemplate {
    public typealias State = GomokuGame

    public let kind = "gomoku"
    public let displayName = "五子棋"
    public let description = "15×15 五子棋：点击交叉点落子，五子连珠即胜。"
    public let rows = 15
    public let cols = 15
    public let accentColor = Color.blue

    /// Gomoku supports undo and draws a real board grid.
    public let supportsUndo = true
    public let showsBoardGrid = true

    public func initialState() -> GomokuGame { GomokuGame(size: 15) }

    public func applyTap(_ s: inout GomokuGame, at p: GridPosition) -> TapResult {
        guard s.winner == nil else { return .rejected }
        guard p.row >= 0 && p.row < s.size && p.col >= 0 && p.col < s.size else { return .rejected }
        guard s.board[p.row][p.col] == .none else { return .rejected }

        s.board[p.row][p.col] = s.current
        s.history.append(p)
        s.lastMove = p

        if let line = winningLine(s, at: p, stone: s.current) {
            s.winner = s.current
            s.winningLine = line
            return .gameOver(winner: s.current == .black ? "黑棋" : "红棋")
        }

        s.current = (s.current == .black) ? .red : .black
        return .accepted
    }

    /// Removes the most recent move and restores the turn to its owner.
    /// No-op (returns `.rejected`) when there are no moves to undo.
    public func undo(_ s: inout GomokuGame) -> TapResult {
        guard let last = s.history.popLast() else { return .rejected }
        let removed = s.board[last.row][last.col]
        s.board[last.row][last.col] = .none
        s.lastMove = s.history.last
        s.winner = nil
        s.winningLine = nil
        if removed != .none {
            // The player who made the removed move should move again.
            s.current = removed
        }
        return .accepted
    }

    public func cellView(state s: GomokuGame, position p: GridPosition) -> GomokuCellView {
        let isWinning = s.winningLine?.contains(p) ?? false
        return GomokuCellView(
            stone: s.board[p.row][p.col],
            isLast: s.lastMove == p,
            isWinning: isWinning
        )
    }
}

/// One board intersection.
public struct GomokuCellView: View {
    let stone: Stone
    let isLast: Bool
    let isWinning: Bool

    public var body: some View {
        ZStack {
            Color.clear
            if stone != .none {
                Circle()
                    .fill(stone == .black ? Color.black : Color.red)
                    // Light gray rim keeps the red stone distinct from the white board.
                    .overlay(Circle().stroke(Color.gray.opacity(0.4), lineWidth: 1))
                    .padding(2)
                if isWinning {
                    // Gold ring marks the five winning stones.
                    Circle()
                        .stroke(Color.yellow, lineWidth: 3)
                        .padding(1)
                }
            }
            if isLast && !isWinning {
                // Blue ring marks the most recent move (distinct from red stones).
                Circle()
                    .stroke(Color.blue, lineWidth: 2)
                    .padding(2)
            }
        }
    }
}

/// Win detection: counts consecutive same-color stones in the four axes
/// through `p`; 5 or more means a win and the winning line is returned.
private func winningLine(_ g: GomokuGame, at p: GridPosition, stone: Stone) -> [GridPosition]? {
    let directions = [(1, 0), (0, 1), (1, 1), (1, -1)]
    for (dr, dc) in directions {
        var line = [p]
        for sign in [1, -1] {
            var r = p.row + dr * sign
            var c = p.col + dc * sign
            while r >= 0 && r < g.size && c >= 0 && c < g.size && g.board[r][c] == stone {
                line.append(GridPosition(r, c))
                r += dr * sign
                c += dc * sign
            }
        }
        if line.count >= 5 { return line }
    }
    return nil
}
