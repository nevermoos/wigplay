import SwiftUI
import AppIntents

/// Result of applying a tap, so a template can drive UI feedback
/// (e.g. banner "黑棋胜").
public enum TapResult: Equatable {
    case accepted
    case rejected
    case gameOver(winner: String?)
}

/// The core abstraction every widget game template conforms to.
///
/// A template is fully described by:
/// - identity & metadata (`kind`, `displayName`, `description`, `accentColor`)
/// - board geometry (`rows`, `cols`)
/// - a `Codable` `State` model
/// - pure-ish transitions (`initialState`, `applyTap`)
/// - a single-cell renderer (`cellView`)
///
/// The framework (see `AnyWidgetTemplate.boardView`) takes care of laying out
/// the grid, wiring each cell to a tappable `WidgetTapIntent`, and rendering
/// the title bar — so a new game is just one conforming type.
public protocol WidgetGameTemplate {
    associatedtype State: Codable, Equatable
    associatedtype CellView: View

    var kind: String { get }
    var displayName: String { get }
    var description: String { get }
    var rows: Int { get }
    var cols: Int { get }
    var accentColor: Color { get }

    /// Whether this template supports undo (悔棋). Defaults to `false`.
    var supportsUndo: Bool { get }
    /// Whether the board should render a real grid-line surface (a Go/Gomoku
    /// board) instead of bare cells. Defaults to `false`.
    var showsBoardGrid: Bool { get }
    /// Whether, after a human tap, the template should auto-play an AI reply.
    /// Defaults to `false`.
    var supportsAI: Bool { get }

    func initialState() -> State
    func applyTap(_ state: inout State, at position: GridPosition) -> TapResult
    /// Reverts the last move. Defaults to a no-op (`.rejected`).
    func undo(_ state: inout State) -> TapResult
    /// Plays the AI's reply after a human move. Defaults to a no-op (`.rejected`).
    func aiRespond(_ state: inout State) -> TapResult
    /// Drives a non-cell intent action (e.g. poker fold/check/call/raise/deal,
    /// or a generic control). Defaults to a no-op (`.rejected`).
    /// `value` carries an optional payload (e.g. the chosen raise amount for `.raiseTo`).
    func applyIntentAction(_ state: inout State, action: WidgetAction, value: Int?) -> TapResult
    /// Drives a calculator keypress (digit / operator / equals / clear …).
    /// Defaults to a no-op (`.rejected`).
    func applyCalculatorKey(_ state: inout State, key: String) -> TapResult

    /// Drives a calculator keypress identified by its grid position (row, col).
    /// The calculator template routes home-screen taps through the reliable
    /// `row`/`col` intent parameters (the same mechanism Gomoku uses) so it does
    /// not depend on a `String?` `key` parameter, which WidgetKit's
    /// `Button(intent:)` does not reliably round-trip — leaving the calculator
    /// unresponsive. Defaults to a no-op (`.rejected`).
    func applyCalculatorCell(_ state: inout State, row: Int, col: Int) -> TapResult
    /// Optional: after an intent action mutates the state, produce intermediate
    /// state snapshots ("frames") that the timeline provider renders at
    /// staggered dates — e.g. poker's AI players acting one by one — and
    /// finalize `data` to the post-animation state. Defaults to no frames.
    /// 第 0 帧为行动后的当前状态（AI 行动前），随后每帧追加一个 AI 行动。
    func animationFrames(for data: inout Data) -> [Data]
    /// Builds the full interactive board for the widget. Templates that need a
    /// bespoke layout (e.g. card games) override this; the default renders the
    /// standard grid + single restart control used by board games.
    func boardView(stateData: Data) -> AnyView
    @ViewBuilder func cellView(state: State, position: GridPosition) -> CellView
}

extension WidgetGameTemplate {
    public var supportsUndo: Bool { false }
    public var showsBoardGrid: Bool { false }
    public var supportsAI: Bool { false }
    public func undo(_ state: inout State) -> TapResult { .rejected }
    public func aiRespond(_ state: inout State) -> TapResult { .rejected }
    public func applyIntentAction(_ state: inout State, action: WidgetAction, value: Int? = nil) -> TapResult { .rejected }
    public func applyCalculatorKey(_ state: inout State, key: String) -> TapResult { .rejected }

    public func applyCalculatorCell(_ state: inout State, row: Int, col: Int) -> TapResult { .rejected }

    public func animationFrames(for data: inout Data) -> [Data] { [] }

    /// Default board: a maximized tappable `rows × cols` grid with no title and
    /// no extra chrome — only a single "重新开始" (restart) control in the
    /// leftover strip at the bottom. Card-game templates override this.
    public func boardView(stateData: Data) -> AnyView {
        let state: State = (try? JSONDecoder().decode(State.self, from: stateData)) ?? initialState()
        return AnyView(
        VStack(spacing: 0) {
            GeometryReader { geo in
                let side = min(geo.size.width, geo.size.height)
                let cellW = side / CGFloat(cols)
                let cellH = side / CGFloat(rows)
                ZStack {
                    if showsBoardGrid {
                        Color.white
                            .frame(width: side, height: side)
                        BoardGridShape(rows: rows, cols: cols)
                            .stroke(Color.gray.opacity(0.55), lineWidth: 1)
                            .frame(width: side, height: side)
                    }
                    // 关键修复：用 .position() 绝对定位每一个可点格子，照搬德州
                    // (Poker) 已验证可交互的写法。流布局的 Button 在本 Widget
                    // 里收不到点击，绝对定位的能收到。
                    ForEach(0..<rows, id: \.self) { r in
                        ForEach(0..<cols, id: \.self) { c in
                            Button(intent: WidgetTapIntent(kind: kind, row: r, col: c)) {
                                cellView(state: state, position: GridPosition(r, c))
                                    .frame(width: cellW, height: cellH)
                            }
                            .buttonStyle(.plain)
                            .position(x: (CGFloat(c) + 0.5) * cellW,
                                      y: (CGFloat(r) + 0.5) * cellH)
                        }
                    }
                }
                .frame(width: side, height: side)
                .frame(width: geo.size.width, height: geo.size.height, alignment: .center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(spacing: 0) {
                Spacer()
                Button(intent: WidgetTapIntent(kind: kind, action: .reset)) {
                    Label("重新开始", systemImage: "arrow.clockwise")
                        .font(.caption2)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Color(.secondarySystemBackground).opacity(0.9))
                        .foregroundStyle(.secondary)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                Spacer()
            }
            .frame(height: 28)
        }
        .padding(6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(Color(.systemBackground), for: .widget)
        )
    }
}

/// Type-erased wrapper so templates with different `State` types can be stored
/// in a single heterogeneous registry and rendered polymorphically.
public struct AnyWidgetTemplate: Identifiable {
    public var id: String { kind }

    public let kind: String
    public let displayName: String
    public let description: String
    public let rows: Int
    public let cols: Int
    public let accentColor: Color
    public let supportsUndo: Bool
    public let showsBoardGrid: Bool
    public let supportsAI: Bool

    private let _initial: () -> Data
    private let _apply: (inout Data, GridPosition) -> TapResult
    private let _undo: (inout Data) -> TapResult
    private let _aiRespond: (inout Data) -> TapResult
    private let _cell: (Data, GridPosition) -> AnyView
    private let _load: (AppGroupStore) -> Data
    private let _save: (Data, AppGroupStore) -> Void
    private let _board: (Data) -> AnyView
    private let _applyAction: (inout Data, WidgetAction, Int?) -> TapResult
    private let _calcKey: (inout Data, String) -> TapResult
    private let _calcCell: (inout Data, Int, Int) -> TapResult
    private let _frames: (inout Data) -> [Data]

    public init<T: WidgetGameTemplate>(_ base: T) {
        self.kind = base.kind
        self.displayName = base.displayName
        self.description = base.description
        self.rows = base.rows
        self.cols = base.cols
        self.accentColor = base.accentColor
        self.supportsUndo = base.supportsUndo
        self.showsBoardGrid = base.showsBoardGrid
        self.supportsAI = base.supportsAI

        self._initial = {
            (try? JSONEncoder().encode(base.initialState())) ?? Data()
        }
        self._apply = { data, pos in
            var state = (try? JSONDecoder().decode(T.State.self, from: data)) ?? base.initialState()
            let result = base.applyTap(&state, at: pos)
            if let encoded = try? JSONEncoder().encode(state) { data = encoded }
            return result
        }
        self._undo = { data in
            var state = (try? JSONDecoder().decode(T.State.self, from: data)) ?? base.initialState()
            let result = base.undo(&state)
            if let encoded = try? JSONEncoder().encode(state) { data = encoded }
            return result
        }
        self._aiRespond = { data in
            var state = (try? JSONDecoder().decode(T.State.self, from: data)) ?? base.initialState()
            let result = base.aiRespond(&state)
            if let encoded = try? JSONEncoder().encode(state) { data = encoded }
            return result
        }
        self._cell = { data, pos in
            let state = (try? JSONDecoder().decode(T.State.self, from: data)) ?? base.initialState()
            return AnyView(base.cellView(state: state, position: pos))
        }
        self._load = { store in
            store.load(T.State.self, forKey: WidgetConstants.stateKey(for: base.kind))
                .flatMap { try? JSONEncoder().encode($0) }
                ?? (try? JSONEncoder().encode(base.initialState())) ?? Data()
        }
        self._save = { data, store in
            if let state = try? JSONDecoder().decode(T.State.self, from: data) {
                store.save(state, forKey: WidgetConstants.stateKey(for: base.kind))
            }
        }
        self._board = { data in
            AnyView(base.boardView(stateData: data))
        }
        self._applyAction = { data, action, value in
            var state = (try? JSONDecoder().decode(T.State.self, from: data)) ?? base.initialState()
            let result = base.applyIntentAction(&state, action: action, value: value)
            if let encoded = try? JSONEncoder().encode(state) { data = encoded }
            return result
        }
        self._calcKey = { data, key in
            var state = (try? JSONDecoder().decode(T.State.self, from: data)) ?? base.initialState()
            let result = base.applyCalculatorKey(&state, key: key)
            if let encoded = try? JSONEncoder().encode(state) { data = encoded }
            return result
        }

        self._calcCell = { data, row, col in
            var state = (try? JSONDecoder().decode(T.State.self, from: data)) ?? base.initialState()
            let result = base.applyCalculatorCell(&state, row: row, col: col)
            if let encoded = try? JSONEncoder().encode(state) { data = encoded }
            return result
        }
        self._frames = { data in
            base.animationFrames(for: &data)
        }
    }

    public func initialStateData() -> Data { _initial() }
    public func applyTap(_ data: inout Data, at position: GridPosition) -> TapResult { _apply(&data, position) }
    public func undo(_ data: inout Data) -> TapResult { _undo(&data) }
    public func aiRespond(_ data: inout Data) -> TapResult { _aiRespond(&data) }
    public func applyIntentAction(_ data: inout Data, action: WidgetAction, value: Int? = nil) -> TapResult { _applyAction(&data, action, value) }
    public func applyCalculatorKey(_ data: inout Data, key: String) -> TapResult { _calcKey(&data, key) }

    public func applyCalculatorCell(_ data: inout Data, row: Int, col: Int) -> TapResult { _calcCell(&data, row, col) }
    /// 生成逐帧动画快照并把 `data` 推进到动画结束后的最终状态。
    public func animationFrames(_ data: inout Data) -> [Data] { _frames(&data) }
    public func cellView(_ data: Data, _ position: GridPosition) -> AnyView { _cell(data, position) }
    public func loadState(_ store: AppGroupStore) -> Data { _load(store) }
    public func saveState(_ data: Data, _ store: AppGroupStore) { _save(data, store) }

    /// Delegates to the wrapped template's own `boardView`. Templates that need
    /// a custom layout (e.g. a card table) provide their own; the default is the
    /// standard grid + single restart control used by board games.
    public func boardView(stateData: Data) -> AnyView {
        _board(stateData)
    }
}

/// Draws the `cols` vertical and `rows` horizontal lines of a Go/Gomoku board,
/// passing through the center of every cell-intersection so the lines line up
/// exactly with the stones rendered by the grid above it.
private struct BoardGridShape: Shape {
    let rows: Int
    let cols: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cw = rect.width / CGFloat(cols)
        let ch = rect.height / CGFloat(rows)

        for i in 0..<cols {
            let x = (CGFloat(i) + 0.5) * cw
            path.move(to: CGPoint(x: x, y: 0.5 * ch))
            path.addLine(to: CGPoint(x: x, y: rect.height - 0.5 * ch))
        }
        for j in 0..<rows {
            let y = (CGFloat(j) + 0.5) * ch
            path.move(to: CGPoint(x: 0.5 * cw, y: y))
            path.addLine(to: CGPoint(x: rect.width - 0.5 * cw, y: y))
        }
        return path
    }
}
