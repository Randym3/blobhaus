import Foundation

/// The part of a place that is on screen. It glides after the hero and shakes when something heavy happens.
struct Camera: Sendable {
    static let zoom = 1.25
    /// The screen, in cells.
    static let columns = Double(FloorPlan.columns), rows = Double(FloorPlan.rows)

    private(set) var middle: Position
    private var trauma = 0.0

    init(on position: Position) { middle = Self.keepInside(position) }

    mutating func follow(_ target: Position, seconds: Double) {
        let goal = Self.keepInside(target)
        let share = 1 - exp(-4.5 * seconds)
        middle.x += (goal.x - middle.x) * share
        middle.y += (goal.y - middle.y) * share
        trauma = max(0, trauma - 2.4 * seconds)
    }

    mutating func shake(_ strength: Double) { trauma = min(1, trauma + strength) }

    /// Where the top left corner of the place is on screen, in cells.
    func offset(at clock: Double) -> Position {
        let shake = trauma * trauma
        return Position(
            x: Self.columns / 2 - middle.x * Self.zoom + sin(clock * 71) * shake * 1.6,
            y: Self.rows / 2 - middle.y * Self.zoom + cos(clock * 83) * shake * 0.8
        )
    }

    /// The spot in the place under a spot on screen.
    func place(under screen: Position) -> Position {
        Position(
            x: (screen.x - Self.columns / 2) / Self.zoom + middle.x,
            y: (screen.y - Self.rows / 2) / Self.zoom + middle.y
        )
    }

    /// Never shows what is past the edge.
    private static func keepInside(_ position: Position) -> Position {
        let halfWidth = columns / 2 / zoom, halfHeight = rows / 2 / zoom
        return Position(
            x: min(columns - halfWidth, max(halfWidth, position.x)),
            y: min(rows - halfHeight, max(halfHeight, position.y))
        )
    }
}
