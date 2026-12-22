/// A place on the floor, in meters. The back corner of the room is 0, 0.
/// On screen, x runs down to the right and y runs down to the left.
public struct Position: Equatable, Sendable {
    public var x: Double
    public var y: Double

    var cell: Cell { Cell(column: Int((x / Cell.size).rounded()), row: Int((y / Cell.size).rounded())) }

    func distance(to other: Position) -> Double {
        let across = other.x - x, down = other.y - y
        return (across * across + down * down).squareRoot()
    }

    func moved(toward target: Position, by distance: Double) -> Position {
        let remaining = self.distance(to: target)
        guard remaining > distance else { return target }
        let share = distance / remaining
        return Position(x: x + (target.x - x) * share, y: y + (target.y - y) * share)
    }
}

/// The floor divided into small squares, for finding a way around.
struct Cell: Hashable, Sendable {
    static let size = 0.2

    var column: Int
    var row: Int

    var center: Position { Position(x: Double(column) * Self.size, y: Double(row) * Self.size) }
}

public struct Area: Equatable, Sendable {
    public let x: ClosedRange<Double>
    public let y: ClosedRange<Double>

    var center: Position { Position(x: (x.lowerBound + x.upperBound) / 2, y: (y.lowerBound + y.upperBound) / 2) }

    func contains(_ position: Position) -> Bool { x.contains(position.x) && y.contains(position.y) }

    func widened(by margin: Double) -> Area {
        Area(x: (x.lowerBound - margin)...(x.upperBound + margin), y: (y.lowerBound - margin)...(y.upperBound + margin))
    }
}

/// Where something faces, as seen on screen. South looks straight at the viewer.
public enum Direction: String, CaseIterable, Sendable {
    case south, southEast, east, northEast, north, northWest, west, southWest

    /// The closest direction for a step across the floor.
    init(from start: Position, to end: Position) {
        let right = (end.x - start.x) - (end.y - start.y)
        let down = (end.x - start.x) + (end.y - start.y)
        let isMostlyDiagonal = min(abs(right), abs(down)) > 0.41 * max(abs(right), abs(down))
        switch (right > 0, down > 0) {
        case (true, true) where isMostlyDiagonal: self = .southEast
        case (true, false) where isMostlyDiagonal: self = .northEast
        case (false, true) where isMostlyDiagonal: self = .southWest
        case (false, false) where isMostlyDiagonal: self = .northWest
        case (let isRight, _) where abs(right) >= abs(down): self = isRight ? .east : .west
        case (_, let isDown): self = isDown ? .south : .north
        }
    }
}
