import Foundation

/// A zero-based grid coordinate. Used by every template to describe a tap.
public struct GridPosition: Codable, Equatable, Hashable {
    public let row: Int
    public let col: Int

    public init(_ row: Int, _ col: Int) {
        self.row = row
        self.col = col
    }
}
