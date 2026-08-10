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

    func initialState() -> State
    func applyTap(_ state: inout State, at position: GridPosition) -> TapResult
    @ViewBuilder func cellView(state: State, position: GridPosition) -> CellView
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

    private let _initial: () -> Data
    private let _apply: (inout Data, GridPosition) -> TapResult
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

        self._initial = {
            (try? JSONEncoder().encode(base.initialState())) ?? Data()
        }
        self._apply = { data, pos in
            var state = (try? JSONDecoder().decode(T.State.self, from: data)) ?? base.initialState()
            let result = base.applyTap(&state, at: pos)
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
    public func cellView(_ data: Data, _ position: GridPosition) -> AnyView { _cell(data, position) }
    public func loadState(_ store: AppGroupStore) -> Data { _load(store) }
    public func saveState(_ data: Data, _ store: AppGroupStore) { _save(data, store) }

    /// Builds the full interactive board (title + tappable grid). Reused by
    /// both the widget and the host app, so the on-screen experience is
    /// identical in both places.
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
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }

    @ViewBuilder private func gridView(stateData: Data) -> some View {
        Grid(horizontalSpacing: 2, verticalSpacing: 2) {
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
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
