/// A character cell in the room. Column 0, row 0 is the top left.
struct Cell: Hashable, Sendable {
    var column: Int
    var row: Int
}

struct Area: Sendable {
    let columns: ClosedRange<Int>
    let rows: ClosedRange<Int>

    func contains(_ cell: Cell) -> Bool {
        columns.contains(cell.column) && rows.contains(cell.row)
    }
}

public struct Position: Equatable, Sendable {
    public var x: Double
    public var y: Double

    init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    init(_ cell: Cell) {
        self.init(x: Double(cell.column), y: Double(cell.row))
    }

    var cell: Cell { Cell(column: Int(x.rounded()), row: Int(y.rounded())) }

    /// A character cell is about twice as tall as it is wide.
    private static let cellHeightInWidths = 2.0

    func distance(to other: Position) -> Double {
        let across = other.x - x
        let down = (other.y - y) * Self.cellHeightInWidths
        return (across * across + down * down).squareRoot()
    }

    func moved(toward target: Position, by distance: Double) -> Position {
        let remaining = self.distance(to: target)
        guard remaining > distance else { return target }
        let share = distance / remaining
        return Position(x: x + (target.x - x) * share, y: y + (target.y - y) * share)
    }
}
