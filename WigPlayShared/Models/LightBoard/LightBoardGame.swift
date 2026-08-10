import Foundation

/// Minimal demo state proving the registry can host many templates:
/// an 8×8 grid of on/off cells.
public struct LightBoardGame: Codable, Equatable {
    public var size: Int
    public var cells: [Bool]

    public init(size: Int = 8) {
        self.size = size
        self.cells = Array(repeating: false, count: size * size)
    }

    public subscript(row: Int, col: Int) -> Bool {
        get { cells[row * size + col] }
        set { cells[row * size + col] = newValue }
    }
}
