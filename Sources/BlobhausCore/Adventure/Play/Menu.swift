/// A list to pick from, with the keys or the mouse.
struct Menu<Choice: Equatable & Sendable>: Sendable {
    struct Row: Sendable {
        let name: String
        /// On the right side, such as a price.
        var detail = ""
        /// Explains the row while the cursor is on it.
        var hint = ""
        var isReady = true
        let choice: Choice
    }

    var rows: [Row]
    /// Of the first row, in cells of the screen.
    var left: Double
    var top: Double
    var columnWidth: Double
    var columns = 1
    private(set) var cursor = 0

    static var rowHeight: Double { 2 }

    var current: Row? { rows.indices.contains(cursor) ? rows[cursor] : nil }

    /// The left end and the middle line of a row.
    func spot(of index: Int) -> Position {
        Position(x: left + Double(index % columns) * columnWidth, y: top + Double(index / columns) * Self.rowHeight)
    }

    func row(under pointer: Position) -> Int? {
        rows.indices.first { index in
            let spot = spot(of: index)
            return (spot.x..<(spot.x + columnWidth)).contains(pointer.x) && abs(pointer.y - spot.y) <= Self.rowHeight / 2
        }
    }

    mutating func put(cursor: Int) { self.cursor = max(0, min(rows.count - 1, cursor)) }

    mutating func point(at pointer: Position) {
        if let row = row(under: pointer) { cursor = row }
    }

    /// Returns what was picked. Rows that aren't ready can't be.
    mutating func hear(_ press: Press) -> Choice? {
        switch press {
        case .up: move(by: -columns)
        case .down: move(by: columns)
        case .left where columns > 1: move(by: -1)
        case .right where columns > 1: move(by: 1)
        case .confirm: return pick()
        case .click(let pointer):
            guard let row = row(under: pointer) else { return nil }
            cursor = row
            return pick()
        default: break
        }
        return nil
    }

    private func pick() -> Choice? { current.flatMap { $0.isReady ? $0.choice : nil } }

    private mutating func move(by steps: Int) {
        guard !rows.isEmpty else { return }
        cursor = (cursor + steps + rows.count) % rows.count
    }
}
