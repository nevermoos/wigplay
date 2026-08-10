import Foundation

/// A board stone. Raw-value `Int` keeps it trivially `Codable`.
public enum Stone: Int, Codable, Equatable {
    case none = 0
    case black = 1
    case white = 2
}

/// Complete, `Codable` state of a Gomoku match.
public struct GomokuGame: Codable, Equatable {
    public var size: Int
    public var board: [[Stone]]
    public var current: Stone
    public var winner: Stone?
    public var lastMove: GridPosition?

    public init(size: Int = 15) {
        self.size = size
        self.board = (0..<size).map { _ in Array(repeating: .none, count: size) }
        self.current = .black
        self.winner = nil
        self.lastMove = nil
    }
}
