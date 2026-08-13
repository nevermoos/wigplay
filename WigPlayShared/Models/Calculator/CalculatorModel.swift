import Foundation

// MARK: - Operators

/// The four binary arithmetic operators the calculator supports. Symbols use
/// the typographically correct glyphs (minus/times/division signs) so the
/// multi-line display reads naturally.
public enum CalcOp: String, Codable, Equatable {
    case add, sub, mul, div

    var symbol: String {
        switch self {
        case .add: return "+"
        case .sub: return "−"   // minus sign U+2212
        case .mul: return "×"   // U+00D7
        case .div: return "÷"   // U+00F7
        }
    }

    /// Accepts both the pretty glyphs and ASCII fallbacks (handy for tests).
    static func fromSymbol(_ s: String) -> CalcOp? {
        switch s {
        case "+":          return .add
        case "−", "-":     return .sub
        case "×", "*":     return .mul
        case "÷", "/":     return .div
        default:           return nil
        }
    }
}

// MARK: - Unary functions

/// Unary scientific functions. `sqrt`/`neg` are *prefix* functions (they apply
/// to the operand that follows, e.g. `√(9)` or `−5`); `square`/`reciprocal`
/// are *postfix* functions (they apply to the operand just entered, e.g. `9 x²`
/// or `4 1/x`). The evaluator handles both kinds via the Shunting-yard pass.
public enum CalcFunc: String, Codable, Equatable {
    case sqrt       // √  (prefix)
    case square     // x² (postfix)
    case reciprocal // 1/x (postfix)
    case neg        // −  (prefix, unary minus)

    /// Prefix functions bind to the operand that *follows* them.
    var isPrefix: Bool { self == .sqrt || self == .neg }

    var symbol: String {
        switch self {
        case .sqrt:       return "√"
        case .square:     return "x²"
        case .reciprocal: return "1/x"
        case .neg:        return "−"
        }
    }
}

// MARK: - Tokens

/// A single element of the typed expression:
/// - a numeric literal (kept as the exact typed string so we preserve "0.", "12", "3.14")
/// - a binary operator (`+ − × ÷`)
/// - an open / close parenthesis
/// - a unary function (`√`, `x²`, `1/x`, `−`)
public enum CalcToken: Equatable {
    case number(String)
    case op(CalcOp)
    case lparen
    case rparen
    case `func`(CalcFunc)

    private enum CodingKeys: String, CodingKey { case type, value }
}

extension CalcToken: Codable {
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .number(let s):
            try c.encode("number", forKey: .type)
            try c.encode(s, forKey: .value)
        case .op(let o):
            try c.encode("op", forKey: .type)
            try c.encode(o.rawValue, forKey: .value)
        case .lparen:
            try c.encode("lparen", forKey: .type)
        case .rparen:
            try c.encode("rparen", forKey: .type)
        case .func(let f):
            try c.encode("func", forKey: .type)
            try c.encode(f.rawValue, forKey: .value)
        }
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let t = try c.decode(String.self, forKey: .type)
        switch t {
        case "number":
            self = .number(try c.decode(String.self, forKey: .value))
        case "op":
            let raw = try c.decode(String.self, forKey: .value)
            self = .op(CalcOp(rawValue: raw) ?? .add)
        case "lparen":
            self = .lparen
        case "rparen":
            self = .rparen
        case "func":
            let raw = try c.decode(String.self, forKey: .value)
            self = .func(CalcFunc(rawValue: raw) ?? .sqrt)
        default:
            self = .number("0")
        }
    }
}

// MARK: - Calculator state

/// The complete, `Codable` state of the desktop calculator.
///
/// The expression is stored as a list of committed `CalcToken`s plus the
/// `current` operand being typed. `records` keeps a scrollable history of past
/// equations (each `"expr = result"`), and `scroll` is the home-screen scroll
/// offset so the three-line display can page through that history with ▲/▼.
public struct CalcState: Codable, Equatable {
    public var tokens: [CalcToken]
    public var current: String
    public var evaluated: Bool
    public var error: String?
    public var records: [String]
    public var scroll: Int

    public init() {
        self.tokens = []
        self.current = ""
        self.evaluated = false
        self.error = nil
        self.records = []
        self.scroll = 0
    }

    // MARK: - Derived display strings

    /// The committed expression (tokens only). Used for the history record and
    /// the "= result" readout after evaluation — must NOT include `current`
    /// (which becomes the result and would otherwise be shown twice).
    public var expressionText: String {
        tokens.map { tokenText($0) }.joined(separator: " ")
    }

    /// The live, in-progress expression incl. the operand currently being typed.
    public var liveExpressionText: String {
        var parts = tokens.map { tokenText($0) }
        if !current.isEmpty { parts.append(current) }
        return parts.joined(separator: " ")
    }

    /// Top line: the equation incl. "=" right after evaluation, else the live input.
    public var displayTop: String {
        if evaluated {
            return expressionText + " ="
        }
        return liveExpressionText
    }

    /// Bottom line: the result after "=", else the current operand (or "0").
    public var displayBottom: String {
        if evaluated { return current }
        return current.isEmpty ? "0" : current
    }

    /// The "live" line currently being typed / just evaluated. When an equation
    /// was just computed, this is the result (`= 25`); otherwise it's the in-
    /// progress expression. Kept separate from `records` so the tape never
    /// duplicates the active line.
    public var currentLine: String {
        if evaluated {
            return "= " + (error ?? current)
        }
        return liveExpressionText
    }

    /// The full scrollable tape: history records followed by the live line.
    public var allLines: [String] {
        var lines = records
        if !currentLine.isEmpty { lines.append(currentLine) }
        return lines
    }

    /// The up-to-three lines the widget should show, honoring the scroll offset.
    public func visibleLines() -> [String] {
        let lines = allLines
        let total = lines.count
        guard total > 0 else { return [] }
        let visibleCount = min(3, total)
        let maxScroll = max(0, total - 3)
        let clamped = min(max(scroll, 0), maxScroll)
        let end = total - clamped
        let start = max(0, end - visibleCount)
        return Array(lines[start..<end])
    }

    private func tokenText(_ t: CalcToken) -> String {
        switch t {
        case .number(let s): return s
        case .op(let o):     return o.symbol
        case .lparen:        return "("
        case .rparen:        return ")"
        case .func(let f):   return f.symbol
        }
    }

    // MARK: - Key handling (single entry point)

    public mutating func applyKey(_ key: String) {
        // Single decimal digits only. A String *range* like `"0"..."9"` matches
        // every string that is lexicographically between them — including the
        // multi-character key `"1/x"` — which would corrupt the operand
        // (`"4"` + `"1/x"` → `"41/x"`). Guard on exactly one numeric character.
        if key.count == 1, let ch = key.first, ch.isNumber {
            pressDigit(String(ch))
            return
        }
        switch key {
        case ".":                pressDot()
        case "+", "−", "-", "×", "*", "÷", "/": pressOperator(key)
        case "=":                pressEquals()
        case "C", "AC":          reset()
        case "CE":               clearEntry()
        case "⌫", "←":           backspace()
        case "%":                applyPercent()
        case "±", "+/-":         toggleSign()
        case "(":                pressParen(true)
        case ")":                pressParen(false)
        case "√":                pressFunc(.sqrt)
        case "x²", "x^2":        pressFunc(.square)
        case "1/x":              pressFunc(.reciprocal)
        case "▲", "scrollUp":    scrollUp()
        case "▼", "scrollDown":  scrollDown()
        default:                 break
        }
    }

    // MARK: - Individual keys

    private mutating func pressDigit(_ d: String) {
        scroll = 0
        if error != nil { reset() }
        if evaluated {
            tokens = []
            current = ""
            evaluated = false
        }
        if current == "0" {
            current = d
        } else {
            current += d
        }
    }

    private mutating func pressDot() {
        scroll = 0
        if error != nil { reset() }
        if evaluated {
            tokens = []
            current = "0"
            evaluated = false
        }
        if current.isEmpty {
            current = "0."
        } else if !current.contains(".") {
            current += "."
        }
    }

    private mutating func pressOperator(_ symbol: String) {
        guard let op = CalcOp.fromSymbol(symbol) else { return }
        scroll = 0
        if error != nil { reset(); return }
        if evaluated {
            // Continue calculating from the result.
            tokens = [.number(current)]
            current = ""
            evaluated = false
            error = nil
        }
        if !current.isEmpty {
            tokens.append(.number(current))
            current = ""
        }
        // Are we at a point that demands a fresh operand? (start of expression,
        // or right after another operator / an open paren). A "−" here is a
        // *unary* minus; any other binary op in this position is illegal.
        let operandStart = tokens.isEmpty ||
            (tokens.last.map { isOperatorOrParenStart($0) } ?? true)
        if op == .sub && operandStart {
            tokens.append(.func(.neg))
            return
        }
        if operandStart {
            return // ignore a leading "+×÷" or "( ×" etc.
        }
        if let last = tokens.last, case .op = last {
            tokens[tokens.count - 1] = .op(op)   // collapse consecutive binary ops
        } else {
            tokens.append(.op(op))
        }
    }

    /// True when the previous token means the next one must be an operand
    /// (a binary operator, or an open paren).
    private func isOperatorOrParenStart(_ t: CalcToken) -> Bool {
        switch t {
        case .op, .lparen: return true
        default:           return false
        }
    }

    private mutating func pressFunc(_ f: CalcFunc) {
        scroll = 0
        if error != nil { reset(); return }
        if evaluated {
            // Continue from the previous result as the seed operand.
            tokens = [.number(current)]
            current = ""
            evaluated = false
            error = nil
        }
        if !current.isEmpty {
            tokens.append(.number(current))
            current = ""
        }
        // Both prefix (√, neg) and postfix (x², 1/x) functions are appended as
        // tokens; the evaluator knows which side they bind to.
        tokens.append(.func(f))
    }

    private mutating func pressParen(_ left: Bool) {
        scroll = 0
        if error != nil { reset(); return }
        if evaluated {
            if left {
                tokens = [.lparen]
                evaluated = false
                error = nil
                return
            }
            // A ")" right after "=" seeds the result as an operand first.
            tokens = [.number(current)]
            current = ""
            evaluated = false
            error = nil
        }
        if !current.isEmpty {
            tokens.append(.number(current))
            current = ""
        }
        if left {
            // Implicit multiplication: "3(" means "3×(".
            if let last = tokens.last, case .number = last {
                tokens.append(.op(.mul))
            }
            tokens.append(.lparen)
        } else {
            tokens.append(.rparen)
        }
    }

    private mutating func pressEquals() {
        scroll = 0
        // A second "=" is a no-op so we never re-append the result as a fresh
        // operand (which would corrupt the math, e.g. "2+3=" → 5, then "=").
        if evaluated { return }
        if error != nil { return }
        guard !tokens.isEmpty || !current.isEmpty else { return }

        var finalTokens: [CalcToken]
        if !current.isEmpty {
            finalTokens = tokens + [.number(current)]
        } else {
            finalTokens = tokens
        }
        // Drop a dangling trailing binary operator before evaluating.
        if let last = finalTokens.last, case .op = last {
            finalTokens.removeLast()
        }

        let (value, err) = CalcState.evaluate(finalTokens)
        if let err = err {
            error = err
            evaluated = true
            current = "错误"
            tokens = finalTokens
            return
        }
        guard let value = value else {
            error = "输入错误"
            evaluated = true
            current = "错误"
            tokens = finalTokens
            return
        }
        tokens = finalTokens
        current = CalcState.format(value)
        evaluated = true
        error = nil
        // Append to the scrollable history (cap the tape length).
        let equation = "\(expressionText) = \(current)"
        records.append(equation)
        if records.count > 200 { records.removeFirst() }
    }

    private mutating func reset() {
        tokens = []
        current = ""
        evaluated = false
        error = nil
        scroll = 0
    }

    private mutating func clearEntry() {
        scroll = 0
        if evaluated { reset(); return }
        current = ""
    }

    private mutating func backspace() {
        scroll = 0
        if error != nil || evaluated { reset(); return }
        guard !current.isEmpty else { return }
        current.removeLast()
    }

    private mutating func applyPercent() {
        scroll = 0
        if error != nil || evaluated { reset(); return }
        guard !current.isEmpty, let v = Double(current) else { return }
        current = CalcState.format(v / 100)
    }

    private mutating func toggleSign() {
        scroll = 0
        if error != nil { reset(); return }
        if evaluated {
            if let v = Double(current) { current = CalcState.format(-v) }
            tokens = []
            evaluated = false
            return
        }
        guard !current.isEmpty, current != "0" else { return }
        if current.hasPrefix("-") {
            current.removeFirst()
        } else {
            current = "-" + current
        }
    }

    private mutating func scrollUp() {
        // Move the window toward *older* records.
        let total = allLines.count
        let maxScroll = max(0, total - 3)
        scroll = min(scroll + 1, maxScroll)
    }

    private mutating func scrollDown() {
        // Move the window back toward the newest line.
        scroll = max(scroll - 1, 0)
    }

    // MARK: - Evaluation (Shunting-yard → RPN)

    /// Evaluates a token expression with full operator precedence, parentheses
    /// and unary functions (`√`, `x²`, `1/x`, unary `−`).
    ///
    /// Algorithm: convert the infix token stream to Reverse Polish Notation via
    /// the Shunting-yard algorithm, then evaluate the RPN stack. Prefix unary
    /// functions (√, −) stay on the operator stack until their operand is seen;
    /// postfix unary functions (x², 1/x) are emitted immediately to the output.
    public static func evaluate(_ tokens: [CalcToken]) -> (Double?, String?) {
        guard !tokens.isEmpty else { return (0, nil) }

        enum RPN { case num(Double), op(CalcOp), `func`(CalcFunc) }
        enum StackItem { case op(CalcOp), `func`(CalcFunc), lparen }

        var output: [RPN] = []
        var opStack: [StackItem] = []

        func precedence(_ o: CalcOp) -> Int {
            switch o { case .mul, .div: return 2; case .add, .sub: return 1 }
        }

        for t in tokens {
            switch t {
            case .number(let s):
                guard let v = Double(s) else { return (nil, "输入错误") }
                output.append(.num(v))
            case .op(let o):
                // Pop higher-or-equal precedence binary ops (left-associative).
                // NOTE: in Swift a bare `break` inside a `switch` only exits the
                // switch, NOT the enclosing `while` — so without the labeled
                // break a `.func`/`.lparen` on top of the stack would loop
                // forever. `break popBinary` escapes the while correctly.
                popBinary: while let top = opStack.last {
                    switch top {
                    case .op(let o2):
                        if precedence(o2) >= precedence(o) {
                            output.append(.op(o2)); opStack.removeLast()
                        } else { break popBinary }
                    case .func, .lparen:
                        break popBinary
                    }
                }
                opStack.append(.op(o))
            case .func(let f):
                if f.isPrefix {
                    opStack.append(.func(f))   // waits for its operand
                } else {
                    output.append(.func(f))    // postfix: acts on the operand just emitted
                }
            case .lparen:
                opStack.append(.lparen)
            case .rparen:
                // Pop until the matching "(" (StackItem carries associated
                // values, so we can't use `!=`; pattern-match instead).
                while true {
                    guard let top = opStack.last else { return (nil, "括号不匹配") }
                    if case .lparen = top { break }
                    switch top {
                    case .op(let o):   output.append(.op(o))
                    case .func(let f): output.append(.func(f))
                    case .lparen:      break
                    }
                    opStack.removeLast()
                }
                opStack.removeLast() // pop the "("
                // A prefix function immediately wrapping the group (e.g. √(…)).
                if let top = opStack.last, case .func(let f) = top, f.isPrefix {
                    output.append(.func(f)); opStack.removeLast()
                }
            }
        }
        while let top = opStack.last {
            switch top {
            case .op(let o):   output.append(.op(o))
            case .func(let f): output.append(.func(f))
            case .lparen:      return (nil, "括号不匹配")
            }
            opStack.removeLast()
        }

        // Evaluate the RPN stack.
        var stack: [Double] = []
        for item in output {
            switch item {
            case .num(let v):
                stack.append(v)
            case .op(let o):
                guard stack.count >= 2 else { return (nil, "输入错误") }
                let b = stack.removeLast()
                let a = stack.removeLast()
                switch o {
                case .add: stack.append(a + b)
                case .sub: stack.append(a - b)
                case .mul: stack.append(a * b)
                case .div:
                    if b == 0 { return (nil, "除数不能为 0") }
                    stack.append(a / b)
                }
            case .func(let f):
                guard let x = stack.popLast() else { return (nil, "输入错误") }
                switch f {
                case .sqrt:
                    guard x >= 0 else { return (nil, "负数不能开方") }
                    stack.append(x.squareRoot())
                case .square:
                    stack.append(x * x)
                case .reciprocal:
                    guard x != 0 else { return (nil, "除数不能为 0") }
                    stack.append(1 / x)
                case .neg:
                    stack.append(-x)
                }
            }
        }
        guard stack.count == 1 else { return (nil, "输入错误") }
        return (stack[0], nil)
    }

    /// Formats a result as a clean decimal string without floating-point noise.
    public static func format(_ value: Double) -> String {
        guard value.isFinite else { return "错误" }
        let rounded = (value * 1e12).rounded() / 1e12
        let intVal = rounded.rounded()
        if abs(rounded - intVal) < 1e-9 {
            if abs(intVal) < 1e15 {
                return String(format: "%.0f", intVal)
            }
        }
        var s = String(format: "%.12f", rounded)
        while s.hasSuffix("0") { s.removeLast() }
        if s.hasSuffix(".") { s.removeLast() }
        return s.isEmpty ? "0" : s
    }
}
