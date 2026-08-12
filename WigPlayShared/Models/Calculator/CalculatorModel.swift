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

// MARK: - Tokens

/// A single element of the typed expression: a numeric literal (kept as the
/// exact typed string so we preserve "0.", "12", "3.14") or an operator.
public enum CalcToken: Equatable {
    case number(String)
    case op(CalcOp)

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
        default:
            self = .number("0")
        }
    }
}

// MARK: - Calculator state

/// The complete, `Codable` state of the desktop calculator.
///
/// The expression is stored as a list of committed `CalcToken`s plus the
/// `current` operand being typed. `displayTop`/`displayBottom` derive the
/// two-line readout the widget renders — the top line preserves the *full*
/// input incl. every `+ − × ÷` operator and wraps across multiple lines.
public struct CalcState: Codable, Equatable {
    public var tokens: [CalcToken]
    public var current: String
    public var evaluated: Bool
    public var error: String?

    public init() {
        self.tokens = []
        self.current = ""
        self.evaluated = false
        self.error = nil
    }

    // MARK: - Derived display strings

    /// The live expression (committed tokens + current operand), space separated.
    public var expressionText: String {
        tokens.map { tokenText($0) }.joined(separator: " ")
    }

    /// Top line: the equation incl. "=" right after evaluation, else the live input.
    public var displayTop: String {
        if evaluated {
            return expressionText + " ="
        }
        return expressionText
    }

    /// Bottom line: the result after "=", else the current operand (or "0").
    public var displayBottom: String {
        if evaluated { return current }
        return current.isEmpty ? "0" : current
    }

    private func tokenText(_ t: CalcToken) -> String {
        switch t {
        case .number(let s): return s
        case .op(let o):     return o.symbol
        }
    }

    // MARK: - Key handling (single entry point)

    public mutating func applyKey(_ key: String) {
        switch key {
        case "0"..."9":          pressDigit(key)
        case ".":                pressDot()
        case "+", "−", "-", "×", "*", "÷", "/": pressOperator(key)
        case "=":                pressEquals()
        case "C", "AC":          reset()
        case "CE":               clearEntry()
        case "⌫", "←":           backspace()
        case "%":                applyPercent()
        case "±", "+/-":         toggleSign()
        default:                 break
        }
    }

    // MARK: - Individual keys

    private mutating func pressDigit(_ d: String) {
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
        if let last = tokens.last, case .op = last {
            tokens[tokens.count - 1] = .op(op)
        } else {
            guard !tokens.isEmpty else { return }   // ignore a leading operator
            tokens.append(.op(op))
        }
    }

    private mutating func pressEquals() {
        // Already showing a result: a second "=" is a no-op so we never
        // re-append the result as a fresh operand (which would corrupt the math,
        // e.g. "2+3=" → 5, then "=" would evaluate "2+3+5").
        if evaluated { return }
        if error != nil { return }
        guard !tokens.isEmpty || !current.isEmpty else { return }

        var finalTokens: [CalcToken]
        if !current.isEmpty {
            finalTokens = tokens + [.number(current)]
        } else {
            finalTokens = tokens
        }
        // Drop a dangling trailing operator before evaluating / displaying.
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
    }

    private mutating func reset() {
        tokens = []
        current = ""
        evaluated = false
        error = nil
    }

    private mutating func clearEntry() {
        if evaluated { reset(); return }
        current = ""
    }

    private mutating func backspace() {
        if error != nil || evaluated { reset(); return }
        guard !current.isEmpty else { return }
        current.removeLast()
    }

    private mutating func applyPercent() {
        if error != nil || evaluated { reset(); return }
        guard !current.isEmpty, let v = Double(current) else { return }
        current = CalcState.format(v / 100)
    }

    private mutating func toggleSign() {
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

    // MARK: - Evaluation & formatting

    /// Evaluates an expression with standard operator precedence
    /// (`× ÷` bind tighter than `+ −`), left-to-right within a level.
    public static func evaluate(_ tokens: [CalcToken]) -> (Double?, String?) {
        guard !tokens.isEmpty else { return (0, nil) }

        var nums: [Double] = []
        var ops: [CalcOp] = []
        for t in tokens {
            switch t {
            case .number(let s):
                guard let v = Double(s) else { return (nil, "输入错误") }
                nums.append(v)
            case .op(let o):
                ops.append(o)
            }
        }
        guard nums.count == ops.count + 1 else { return (nil, "输入错误") }

        // Pass 1: × and ÷.
        var i = 0
        while i < ops.count {
            if ops[i] == .mul || ops[i] == .div {
                let a = nums[i], b = nums[i + 1]
                if ops[i] == .div && b == 0 { return (nil, "除数不能为 0") }
                nums[i] = ops[i] == .mul ? a * b : a / b
                nums.remove(at: i + 1)
                ops.remove(at: i)
            } else {
                i += 1
            }
        }
        // Pass 2: + and −.
        var result = nums[0]
        for k in 0..<ops.count {
            let b = nums[k + 1]
            switch ops[k] {
            case .add: result += b
            case .sub: result -= b
            default:   break
            }
        }
        return (result, nil)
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
