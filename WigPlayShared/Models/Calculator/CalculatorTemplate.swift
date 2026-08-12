import Foundation
import SwiftUI

/// Desktop calculator widget template.
///
/// Like the poker table it overrides `boardView` with a bespoke layout (no
/// grid of stones). The two-line readout keeps the *entire* typed expression —
/// every `+ − × ÷` included — on the top line (wrapping across lines as it
/// grows) while the large bottom line shows the active operand or the result.
public struct CalculatorTemplate: WidgetGameTemplate {
    public typealias State = CalcState
    public typealias CellView = EmptyView

    public let kind = "calculator"
    public let displayName = "计算器"
    public let description = "桌面多行显示的科学计算器：完整保留加减乘除输入过程。"
    public let rows = 1
    public let cols = 1
    public let accentColor: Color
    public let supportsUndo = false
    public let showsBoardGrid = false
    public let supportsAI = false

    public init() {
        self.accentColor = Color(hex: 0xFF9F0A)
    }

    public func initialState() -> CalcState { CalcState() }

    public func applyTap(_ s: inout CalcState, at p: GridPosition) -> TapResult { .rejected }

    public func cellView(state: CalcState, position: GridPosition) -> EmptyView { EmptyView() }

    public func applyCalculatorKey(_ s: inout CalcState, key: String) -> TapResult {
        s.applyKey(key)
        return .accepted
    }

    public func boardView(stateData: Data) -> AnyView {
        let state = (try? JSONDecoder().decode(CalcState.self, from: stateData)) ?? CalcState()
        return AnyView(CalculatorBoard(state: state))
    }
}

// MARK: - Theme

private struct CalculatorTheme {
    static let bg          = Color(hex: 0x1C1C1E)
    static let screen      = Color(hex: 0x1C1C1E)
    static let digitBg     = Color(hex: 0x333336)
    static let digitFg     = Color.white
    static let funcBg      = Color(hex: 0xA5A5A5)
    static let funcFg      = Color.black
    static let opBg        = Color(hex: 0xFF9F0A)
    static let opFg        = Color.white
    static let exprColor   = Color(hex: 0x9A9A9E)
    static let resultColor = Color.white
}

private enum CalcButtonStyle {
    case digit, `func`, op
    var bg: Color {
        switch self {
        case .digit: return CalculatorTheme.digitBg
        case .func:  return CalculatorTheme.funcBg
        case .op:    return CalculatorTheme.opBg
        }
    }
    var fg: Color {
        switch self {
        case .digit: return CalculatorTheme.digitFg
        case .func:  return CalculatorTheme.funcFg
        case .op:    return CalculatorTheme.opFg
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

private struct CalculatorBoard: View {
    let state: CalcState

    var body: some View {
        GeometryReader { geo in
            let W = geo.size.width
            let H = geo.size.height
            let pad: CGFloat = 10
            let gap: CGFloat = 8
            let buttonSize = (W - pad * 2 - gap * 3) / 4
            let fontSize = buttonSize * 0.40
            let displayH = max(H * 0.30, buttonSize * 1.15)
            let gridH = H - displayH - pad * 2

            let layout: [[CalcKey]] = [
                [ CalcKey("AC", key: "C", .func),  CalcKey("⌫", key: "⌫", .func), CalcKey("%", key: "%", .func), CalcKey("÷", key: "÷", .op) ],
                [ CalcKey("7", key: "7"),          CalcKey("8", key: "8"),       CalcKey("9", key: "9"),       CalcKey("×", key: "×", .op) ],
                [ CalcKey("4", key: "4"),          CalcKey("5", key: "5"),       CalcKey("6", key: "6"),       CalcKey("−", key: "−", .op) ],
                [ CalcKey("1", key: "1"),          CalcKey("2", key: "2"),       CalcKey("3", key: "3"),       CalcKey("+", key: "+", .op) ],
                [ CalcKey("±", key: "±", .func),   CalcKey("0", key: "0"),       CalcKey(".", key: ".", .func), CalcKey("=", key: "=", .op) ],
            ]

            VStack(spacing: pad) {
                // Two-line readout (top: full expression w/ operators; bottom: result).
                VStack(alignment: .trailing, spacing: 2) {
                    Text(state.displayTop)
                        .font(.system(size: fontSize * 0.50, design: .monospaced))
                        .foregroundStyle(CalculatorTheme.exprColor)
                        .lineLimit(nil)
                        .minimumScaleFactor(0.35)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .multilineTextAlignment(.trailing)
                    Text(state.displayBottom)
                        .font(.system(size: fontSize * 0.92, weight: .light, design: .rounded))
                        .foregroundStyle(state.error != nil ? Color.red : CalculatorTheme.resultColor)
                        .minimumScaleFactor(0.40)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .multilineTextAlignment(.trailing)
                }
                .padding(.horizontal, pad)
                .frame(height: displayH, alignment: .bottom)

                // 4 × 5 button grid.
                VStack(spacing: gap) {
                    ForEach(layout.indices, id: \.self) { r in
                        HStack(spacing: gap) {
                            ForEach(layout[r]) { k in
                                CalcButton(key: k, kind: "calculator",
                                           size: buttonSize, fontSize: fontSize)
                            }
                        }
                    }
                }
                .frame(height: gridH)
            }
            .padding(pad)
            .frame(width: W, height: H, alignment: .top)
            .background(CalculatorTheme.bg)
        }
    }
}

private struct CalcButton: View {
    let key: CalcKey
    let kind: String
    let size: CGFloat
    let fontSize: CGFloat

    var body: some View {
        Button(intent: WidgetTapIntent(kind: kind, key: key.key)) {
            Text(key.label)
                .font(.system(size: fontSize, weight: .medium, design: .rounded))
                .foregroundStyle(key.style.fg)
                .frame(width: size, height: size)
                .background(Circle().fill(key.style.bg))
        }
        .buttonStyle(.plain)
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
