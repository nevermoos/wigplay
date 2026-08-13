import Foundation
import SwiftUI
import os

/// Desktop calculator widget template.
///
/// Mirrors the Poker template's flat, light aesthetic so the three widgets read
/// as one family: a light-gray canvas (`0xF2F3F5`), white rounded-rect keys
/// with hairline `0xDDDDDD` borders, ink text (`0x333333`), teal operators
/// (`0x14B8A6`) and a green "=" action (`0x32C76B`) — the exact palette Poker
/// uses. Typography is `.rounded`, matching the rest of the app.
///
/// A **three-line** readout shows the scrollable history (each past
/// `"expr = result"`) plus the live expression / result on the bottom line. The
/// `▲` / `▼` keys page that tape up and down. The keypad is a scientific
/// layout: digits, the four operators, parentheses, and the unary functions
/// `√` (sqrt), `x²` (square) and `1/x` (reciprocal).
public struct CalculatorTemplate: WidgetGameTemplate {
    public typealias State = CalcState
    public typealias CellView = EmptyView

    public let kind = "calculator"
    public let displayName = "计算器"
    public let description = "科学计算器：支持括号与 √ 平方 1/x 等函数，顶部三行显示历史，可用 ▲▼ 滚屏。"
    public let rows = 1
    public let cols = 1
    public let accentColor: Color
    public let supportsUndo = false
    public let showsBoardGrid = false
    public let supportsAI = false

    public init() {
        // Teal accent, same as Poker — keeps the picker list visually coherent.
        self.accentColor = Color(hex: 0x14B8A6)
    }

    public func initialState() -> CalcState { CalcState() }

    public func applyTap(_ s: inout CalcState, at p: GridPosition) -> TapResult { .rejected }

    public func cellView(state: CalcState, position: GridPosition) -> EmptyView { EmptyView() }

    public func applyCalculatorKey(_ s: inout CalcState, key: String) -> TapResult {
        s.applyKey(key)
        return .accepted
    }

    /// Home-screen tap handler. The widget passes the pressed key's grid
    /// position (row, col) — the same reliable mechanism Gomoku uses — instead
    /// of a `String?` `key` parameter that `Button(intent:)` does not
    /// round-trip, which previously made the calculator unresponsive.
    public func applyCalculatorCell(_ s: inout CalcState, row: Int, col: Int) -> TapResult {
        s.applyKey(Self.keyAt(row: row, col: col))
        return .accepted
    }

    private static func keyAt(row: Int, col: Int) -> String {
        guard calculatorLayout.indices.contains(row),
              calculatorLayout[row].indices.contains(col) else { return "" }
        return calculatorLayout[row][col].key
    }

    public func boardView(stateData: Data) -> AnyView {
        let state = (try? JSONDecoder().decode(CalcState.self, from: stateData)) ?? CalcState()
        tapLogger.info("calc-boardView bytes=\(stateData.count) top='\(state.displayTop)' bottom='\(state.displayBottom)'")
        return AnyView(CalculatorBoard(state: state))
    }
}

// MARK: - Theme (flat, light — mirrors Poker's FlatTheme palette)

private struct CalculatorTheme {
    static let bg          = Color(hex: 0xF2F3F5)
    static let exprColor   = Color(hex: 0x8A8A8E)
    static let resultColor = Color(hex: 0x1C1C1E)
    static let errorColor  = Color(hex: 0xE5484D)

    static let digitBg     = Color(hex: 0xFFFFFF)
    static let digitFg     = Color(hex: 0x333333)
    static let digitBorder = Color(hex: 0xDDDDDD)

    static let funcBg      = Color(hex: 0xE6E8EB)
    static let funcFg      = Color(hex: 0x333333)

    static let opBg        = Color(hex: 0x14B8A6)
    static let opFg        = Color.white

    static let equalBg     = Color(hex: 0x32C76B)
    static let equalFg     = Color.white

    static let scrollBg    = Color(hex: 0xD2D6DB)
    static let scrollFg    = Color(hex: 0x333333)

    static let keyRadiusF: CGFloat = 0.22
    static let keyShadowOpacity: CGFloat = 0.05
}

private enum CalcButtonStyle {
    case digit, `func`, op, equal, scroll
    var bg: Color {
        switch self {
        case .digit: return CalculatorTheme.digitBg
        case .func:  return CalculatorTheme.funcBg
        case .op:    return CalculatorTheme.opBg
        case .equal: return CalculatorTheme.equalBg
        case .scroll:return CalculatorTheme.scrollBg
        }
    }
    var fg: Color {
        switch self {
        case .digit: return CalculatorTheme.digitFg
        case .func:  return CalculatorTheme.funcFg
        case .op:    return CalculatorTheme.opFg
        case .equal: return CalculatorTheme.equalFg
        case .scroll:return CalculatorTheme.scrollFg
        }
    }
    /// Only digit keys get a hairline border (matches Poker's bordered cards).
    var borderWidth: CGFloat {
        switch self {
        case .digit: return 1
        default:     return 0
        }
    }
}

private struct CalcKey: Identifiable {
    let label: String
    let key: String
    var style: CalcButtonStyle
    var id: String { key }
    init(_ label: String, key: String, _ style: CalcButtonStyle = .digit) {
        self.label = label
        self.key = key
        self.style = style
    }
}

// MARK: - Board

// Shared keypad layout. Used both by `CalculatorBoard` (rendering) and by the
// intent tap handler (`applyCalculatorCell`) so a tap's (row, col) maps to the
// exact same key the user sees on screen. The calculator routes home-screen
// taps through (row, col) — the same reliable mechanism Gomoku uses — instead
// of a `String?` `key` parameter that WidgetKit's `Button(intent:)` does not
// round-trip, which previously left the calculator completely unresponsive.
//
// 7 rows × 4 columns:
//   AC  ⌫  (  )
//   x²  √  1/x  %
//   7  8  9  ÷
//   4  5  6  ×
//   1  2  3  −
//   ±  0  .  +
//   ▲  =  ▼  CE
// The `▲` / `▼` keys scroll the three-line history tape (see CalcState).
fileprivate let calculatorLayout: [[CalcKey]] = [
    [ CalcKey("AC", key: "C", .func),   CalcKey("⌫", key: "⌫", .func), CalcKey("(", key: "(", .func),   CalcKey(")", key: ")", .func) ],
    [ CalcKey("x²", key: "x²", .func),  CalcKey("√", key: "√", .func),  CalcKey("1/x", key: "1/x", .func), CalcKey("%", key: "%", .func) ],
    [ CalcKey("7", key: "7"),           CalcKey("8", key: "8"),         CalcKey("9", key: "9"),            CalcKey("÷", key: "÷", .op) ],
    [ CalcKey("4", key: "4"),           CalcKey("5", key: "5"),         CalcKey("6", key: "6"),            CalcKey("×", key: "×", .op) ],
    [ CalcKey("1", key: "1"),           CalcKey("2", key: "2"),         CalcKey("3", key: "3"),            CalcKey("−", key: "−", .op) ],
    [ CalcKey("±", key: "±", .func),    CalcKey("0", key: "0"),         CalcKey(".", key: ".", .func),     CalcKey("+", key: "+", .op) ],
    [ CalcKey("▲", key: "▲", .scroll),  CalcKey("=", key: "=", .equal), CalcKey("▼", key: "▼", .scroll),   CalcKey("CE", key: "CE", .func) ],
]

private struct CalculatorBoard: View {
    let state: CalcState

    var body: some View {
        GeometryReader { geo in
            let W = geo.size.width
            let H = geo.size.height

            // Compact padding / gap so the whole keypad fits the widget bounds.
            let pad: CGFloat = 6
            let gap: CGFloat = 4
            let displayH = H * 0.26
            let gridAreaH = H - displayH - pad * 3
            let gridAreaW = W - pad * 2

            // Size keys by the *tighter* of the two constraints, derived from the
            // actual layout (7 rows × 4 cols) so the grid can never overflow or
            // truncate inside the small widget boundary — regardless of size.
            let cols = calculatorLayout[0].count
            let rows = calculatorLayout.count
            let bw = (gridAreaW - gap * CGFloat(cols - 1)) / CGFloat(cols)
            let bh = (gridAreaH - gap * CGFloat(rows - 1)) / CGFloat(rows)
            let keySize = min(bw, bh)
            let fontSize = keySize * 0.42
            // Readout fonts are based on the overall height so the three-line
            // display stays legible even in a tight medium widget.
            let exprFont = max(H * 0.072, 9)
            let resultFont = max(H * 0.125, 14)
            let radius = keySize * CalculatorTheme.keyRadiusF

            let layout = calculatorLayout
            let cellW = bw + gap
            let cellH = bh + gap
            let keyTop = displayH + 2 * pad
            let startX = pad + bw / 2
            let startY = keyTop + bh / 2

            ZStack(alignment: .top) {
                // Background (keys drawn on top of it).
                CalculatorTheme.bg
                    .frame(width: W, height: H)

                // 4×7 keypad: same inline `Button` + `.position()` approach that
                // Gomoku / Poker already proved interactive on the home screen.
                ForEach(layout.indices, id: \.self) { r in
                    ForEach(0..<layout[r].count, id: \.self) { c in
                        let k = layout[r][c]
                        Button(intent: WidgetTapIntent(kind: "calculator", row: r, col: c)) {
                            Text(k.label)
                                .font(.system(size: fontSize, weight: .medium, design: .rounded))
                                .foregroundStyle(k.style.fg)
                                .minimumScaleFactor(0.5)
                                .lineLimit(1)
                                .frame(width: bw, height: bh)
                                .background(
                                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                                        .fill(k.style.bg)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: radius, style: .continuous)
                                                .stroke(CalculatorTheme.digitBorder, lineWidth: k.style.borderWidth)
                                        )
                                        .shadow(color: .black.opacity(CalculatorTheme.keyShadowOpacity), radius: 2.5, x: 0, y: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .position(x: startX + cellW * CGFloat(c),
                                  y: startY + cellH * CGFloat(r))
                    }
                }

                // Three-line readout: the scrollable history tape (oldest on top,
                // newest on the bottom line) plus the live expression / result.
                // The `▲` / `▼` keys page this tape via CalcState.scroll.
                let lines = state.visibleLines()
                VStack(alignment: .trailing, spacing: 3) {
                    if lines.isEmpty {
                        Text("0")
                            .font(.system(size: resultFont, weight: .semibold, design: .rounded))
                            .foregroundStyle(CalculatorTheme.resultColor)
                            .minimumScaleFactor(0.45)
                            .lineLimit(1)
                    } else {
                        ForEach(Array(lines.enumerated()), id: \.offset) { idx, line in
                            let isLast = idx == lines.count - 1
                            Text(line)
                                .font(.system(
                                    size: isLast ? resultFont : exprFont,
                                    weight: isLast ? .semibold : .regular,
                                    design: .rounded
                                ))
                                .foregroundStyle(
                                    isLast && state.error != nil
                                        ? CalculatorTheme.errorColor
                                        : (isLast ? CalculatorTheme.resultColor : CalculatorTheme.exprColor)
                                )
                                .lineLimit(isLast ? 1 : 3)
                                .minimumScaleFactor(0.4)
                                .multilineTextAlignment(.trailing)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                    }
                }
                .padding(.horizontal, pad)
                .frame(width: gridAreaW, height: displayH, alignment: .bottom)
            }
            .frame(width: W, height: H)
        }
    }
}

// MARK: - Local hex color helper (mirrors the one in PokerTemplate)

fileprivate extension Color {
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }
}
