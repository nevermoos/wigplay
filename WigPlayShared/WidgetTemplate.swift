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

    func initialState() -> State
    func applyTap(_ state: inout State, at position: GridPosition) -> TapResult
    /// Reverts the last move. Defaults to a no-op (`.rejected`).
    func undo(_ state: inout State) -> TapResult
    @ViewBuilder func cellView(state: State, position: GridPosition) -> CellView
}

extension WidgetGameTemplate {
    public var supportsUndo: Bool { false }
    public var showsBoardGrid: Bool { false }
    public func undo(_ state: inout State) -> TapResult { .rejected }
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

    private let _initial: () -> Data
    private let _apply: (inout Data, GridPosition) -> TapResult
    private let _undo: (inout Data) -> TapResult
    private let _cell: (Data, GridPosition) -> AnyView
    private let _load: (AppGroupStore) -> Data
    private let _save: (Data, AppGroupStore) -> Void

    public init<T: WidgetGameTemplate>(_ base: T) {
        self.kind = base.kind
        self.displayName = base.displayName
        self.description = base.description
        self.rows = base.rows
        self.cols = base.cols
        self.accentColor = base.accentColor
        self.supportsUndo = base.supportsUndo
        self.showsBoardGrid = base.showsBoardGrid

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
    }

    public func initialStateData() -> Data { _initial() }
    public func applyTap(_ data: inout Data, at position: GridPosition) -> TapResult { _apply(&data, position) }
    public func undo(_ data: inout Data) -> TapResult { _undo(&data) }
    public func cellView(_ data: Data, _ position: GridPosition) -> AnyView { _cell(data, position) }
    public func loadState(_ store: AppGroupStore) -> Data { _load(store) }
    public func saveState(_ data: Data, _ store: AppGroupStore) { _save(data, store) }

    /// Builds the full interactive board (title + tappable grid + action bar).
    /// Reused by both the widget and the host app, so the on-screen experience
    /// is identical in both places.
    @ViewBuilder public func boardView(stateData: Data) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text(displayName)
                    .font(.headline)
                    .foregroundStyle(accentColor)
                Spacer()
            }
            .padding(.horizontal, 6)

            gridView(stateData: stateData)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            if supportsUndo {
                HStack(spacing: 12) {
                    Spacer()
                    Button(intent: WidgetTapIntent(kind: kind, action: .undo)) {
                        Label("悔棋", systemImage: "arrow.uturn.backward")
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color(.secondarySystemBackground))
                            .foregroundStyle(accentColor)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button(intent: WidgetTapIntent(kind: kind, action: .reset)) {
                        Label("重来", systemImage: "arrow.clockwise")
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color(.secondarySystemBackground))
                            .foregroundStyle(.secondary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }

    @ViewBuilder private func gridView(stateData: Data) -> some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            ZStack {
                if showsBoardGrid {
                    // White board surface so black/red stones always contrast.
                    Color.white
                        .frame(width: side, height: side)
                    // Crisp grid lines at the cell-intersection centers.
                    BoardGridShape(rows: rows, cols: cols)
                        .stroke(Color.gray.opacity(0.55), lineWidth: 1)
                        .frame(width: side, height: side)
                }
                Grid(
                    horizontalSpacing: showsBoardGrid ? 0 : 2,
                    verticalSpacing: showsBoardGrid ? 0 : 2
                ) {
                    ForEach(0..<rows, id: \.self) { r in
                        GridRow {
                            ForEach(0..<cols, id: \.self) { c in
                                Button(intent: WidgetTapIntent(kind: kind, row: r, col: c)) {
                                    cellView(stateData, GridPosition(r, c))
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                }
                                .buttonStyle(.plain)
                                .aspectRatio(1, contentMode: .fit)
                            }
                        }
                    }
                }
                .frame(width: side, height: side)
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .center)
        }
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
