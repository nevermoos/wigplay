import SwiftUI

/// A tiny second template used to demonstrate the multi-template registry.
/// Tapping a cell flips it on/off — no win condition, just state toggling.
public struct LightBoardTemplate: WidgetGameTemplate {
    public typealias State = LightBoardGame

    public let kind = "lightboard"
    public let displayName = "灯光板"
    public let description = "点击格子切换亮灭，演示注册机制可承载多种模板。"
    public let rows = 8
    public let cols = 8
    public let accentColor = Color.orange

    public func initialState() -> LightBoardGame { LightBoardGame(size: 8) }

    public func applyTap(_ s: inout LightBoardGame, at p: GridPosition) -> TapResult {
        guard p.row >= 0 && p.row < s.size && p.col >= 0 && p.col < s.size else { return .rejected }
        s[p.row, p.col] = !s[p.row, p.col]
        return .accepted
    }

    public func cellView(state s: LightBoardGame, position p: GridPosition) -> LightBoardCellView {
        LightBoardCellView(on: s[p.row, p.col])
    }
}

public struct LightBoardCellView: View {
    let on: Bool

    public var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(on ? Color.orange : Color.black.opacity(0.18))
    }
}
