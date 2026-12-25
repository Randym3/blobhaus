import Foundation

/// Where the player looks from. It glides after the hero and shakes when something heavy happens.
struct Camera: Sendable {
    private static let height: Float = 32, behind = 94.0
    private static let down = 0.235, spread = 0.78

    /// What it follows, in the place.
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

    func eye(at clock: Double) -> Eye {
        let shake = trauma * trauma
        return Eye(
            at: Vector(Float(middle.x + sin(clock * 71) * shake * 1.3), Self.height + Float(cos(clock * 83) * shake * 0.9), Float(middle.y + Self.behind)),
            lookingDown: Self.down, spread: Self.spread
        )
    }

    /// The feet of whatever the mouse points at. People point at bodies, and those are above the feet.
    func place(under screen: Position, at clock: Double) -> Position { Quest.arena.keepInside(eye(at: 0).ground(under: screen, height: 4.5)) }

    /// Never shows too much of what is past the edge, and only moves a little to the front and back.
    private static func keepInside(_ position: Position) -> Position {
        Position(x: min(105, max(45, position.x)), y: 28 + (position.y - 28) * 0.35)
    }
}
