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
/// The two-line readout keeps the *entire* typed expression — every
/// `+ − × ÷` included — on the top line (wrapping as it grows) while the large
/// bottom line shows the active operand or the result.
public struct CalculatorTemplate: WidgetGameTemplate {
    public typealias State = CalcState
    public typealias CellView = EmptyView

    public let kind = "calculator"
    public let displayName = "计算器"
    public let description = "桌面多行显示计算器：完整保留加减乘除输入过程。"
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

    static let keyRadiusF: CGFloat = 0.22
    static let keyShadowOpacity: CGFloat = 0.05
}

private enum CalcButtonStyle {
    case digit, `func`, op, equal
    var bg: Color {
        switch self {
        case .digit: return CalculatorTheme.digitBg
        case .func:  return CalculatorTheme.funcBg
        case .op:    return CalculatorTheme.opBg
        case .equal: return CalculatorTheme.equalBg
        }
    }
    var fg: Color {
        switch self {
        case .digit: return CalculatorTheme.digitFg
        case .func:  return CalculatorTheme.funcFg
        case .op:    return CalculatorTheme.opFg
        case .equal: return CalculatorTheme.equalFg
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
fileprivate let calculatorLayout: [[CalcKey]] = [
    [ CalcKey("AC", key: "C", .func), CalcKey("⌫", key: "⌫", .func), CalcKey("%", key: "%", .func), CalcKey("÷", key: "÷", .op) ],
    [ CalcKey("7", key: "7"),       CalcKey("8", key: "8"),       CalcKey("9", key: "9"),       CalcKey("×", key: "×", .op) ],
    [ CalcKey("4", key: "4"),       CalcKey("5", key: "5"),       CalcKey("6", key: "6"),       CalcKey("−", key: "−", .op) ],
    [ CalcKey("1", key: "1"),       CalcKey("2", key: "2"),       CalcKey("3", key: "3"),       CalcKey("+", key: "+", .op) ],
    [ CalcKey("±", key: "±", .func),CalcKey("0", key: "0"),       CalcKey(".", key: ".", .func),CalcKey("=", key: "=", .equal) ],
]

private struct CalculatorBoard: View {
    let state: CalcState

    var body: some View {
        GeometryReader { geo in
            let W = geo.size.width
            let H = geo.size.height

            // Compact padding / gap so the whole keypad fits the widget bounds.
            let pad: CGFloat = 7
            let gap: CGFloat = 5
            let displayH = H * 0.18
            let gridAreaH = H - displayH - pad * 3
            let gridAreaW = W - pad * 2

            // Size keys by the *tighter* of the two constraints — 4 columns
            // across the width, 5 rows down the height — so the 4×5 grid can
            // never overflow or truncate inside the small widget boundary.
            let bw = (gridAreaW - gap * 3) / 4
            let bh = (gridAreaH - gap * 4) / 5
            let buttonSize = min(bw, bh)
            let fontSize = buttonSize * 0.38
            let exprFont = buttonSize * 0.30
            let resultFont = buttonSize * 0.62
            let radius = buttonSize * CalculatorTheme.keyRadiusF

            let layout = calculatorLayout

            // 键盘几何：沿用现有变量计算绝对坐标（原点左上，宽 W 高 H）。
            let keyTop = displayH + 2 * pad
            let kw = 4 * buttonSize + 3 * gap
            let startX = pad + (gridAreaW - kw) / 2
            let cy: (Int) -> CGFloat = { r in
                keyTop + (buttonSize + gap) * CGFloat(r) + buttonSize / 2
            }

            ZStack(alignment: .top) {
                // 背景（按键绘制在背景之上）。
                CalculatorTheme.bg
                    .frame(width: W, height: H)

                // 4×5 键盘：照搬五子棋/德州已验证可交互的写法（内联 Button + .position()），
                // 此处与原代码完全一致，请勿改动。
                ForEach(layout.indices, id: \.self) { r in
                    ForEach(0..<layout[r].count, id: \.self) { c in
                        let k = layout[r][c]
                        Button(intent: WidgetTapIntent(kind: "calculator", row: r, col: c)) {
                            Text(k.label)
                                .font(.system(size: fontSize, weight: .medium, design: .rounded))
                                .foregroundStyle(k.style.fg)
                                .frame(width: buttonSize, height: buttonSize)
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
                        .position(x: startX + (buttonSize + gap) * CGFloat(c) + buttonSize / 2,
                                  y: cy(r))
                    }
                }

                // 顶部显示屏：改用自然布局（不依赖 .position()），保证稳定可见，
                // 不再可能像之前那样因绝对定位/裁剪而整块不显示。
                VStack(alignment: .trailing, spacing: 2) {
                    Text(state.displayTop)
                        .font(.system(size: exprFont, design: .rounded))
                        .foregroundStyle(CalculatorTheme.exprColor)
                        .lineLimit(nil)
                        .minimumScaleFactor(0.4)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .multilineTextAlignment(.trailing)
                    Text(state.displayBottom)
                        .font(.system(size: resultFont, weight: .semibold, design: .rounded))
                        .foregroundStyle(state.error != nil ? CalculatorTheme.errorColor : CalculatorTheme.resultColor)
                        .minimumScaleFactor(0.45)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .multilineTextAlignment(.trailing)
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
