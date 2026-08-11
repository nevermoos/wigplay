import Foundation

/// A board stone. Raw-value `Int` keeps it trivially `Codable`.
///
/// The raw value `2` is preserved as `red` (formerly `white`) so game state
/// saved by older builds keeps decoding correctly.
public enum Stone: Int, Codable, Equatable {
    case none = 0
    case black = 1
    case red = 2
}

/// Complete, `Codable` state of a Gomoku match.
public struct GomokuGame: Codable, Equatable {
    public var size: Int
    public var board: [[Stone]]
    public var current: Stone
    public var winner: Stone?
    public var lastMove: GridPosition?
    /// Stack of moves in order, enabling undo (悔棋).
    public var history: [GridPosition] = []
    /// The five stones that formed a winning line, when `winner != nil`.
    public var winningLine: [GridPosition]? = nil

    public init(size: Int = 15) {
        self.size = size
        self.board = (0..<size).map { _ in Array(repeating: .none, count: size) }
        self.current = .black
        self.winner = nil
        self.lastMove = nil
        self.history = []
        self.winningLine = nil
    }
}
