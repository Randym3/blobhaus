import Foundation

/// Where the player looks from. It always looks away from the viewer, and more or less down.
struct Eye: Equatable, Sendable {
    /// The screen, in cells of the floor plan. A cell is twice as tall as it is wide.
    static let columns = 150.0, rows = 46.0
    private static let tallness = Float(rows * 2 / columns)

    var place: Vector
    /// Half the width of what you see at a distance of 1.
    let spread: Float
    let ahead: Vector
    let above: Vector

    /// `down` is an angle. 0 looks at the horizon.
    init(at place: Vector, lookingDown down: Double, spread: Double) {
        self.place = place
        self.spread = Float(spread)
        ahead = Vector(0, -Float(sin(down)), -Float(cos(down)))
        above = Vector(0, Float(cos(down)), -Float(sin(down)))
    }

    /// The way from the eye through a spot on the screen. Both run from -1 to 1. It is as long as it has to be to get 1 further away.
    func ray(across: Float, upward: Float) -> Vector {
        ahead + above * (upward * spread * Self.tallness) + Vector(across * spread, 0, 0)
    }

    /// Where something shows up on screen, in cells, and how far away it is. Nil for what is behind you.
    func onScreen(_ spot: Vector) -> (place: Position, distance: Double)? {
        let way = spot - place, distance = way.dot(ahead)
        guard distance > 1 else { return nil }
        let across = way.x / distance / spread, upward = way.dot(above) / distance / (spread * Self.tallness)
        return (Position(x: Double(across + 1) / 2 * Self.columns, y: Double(1 - upward) / 2 * Self.rows), Double(distance))
    }

    /// How many cells one column takes up at this distance.
    func scale(at distance: Double) -> Double { Self.columns / 2 / (Double(spread) * distance) }

    /// The spot in the world under a spot on screen, at some height above the ground. Far away when you point at the sky.
    func ground(under screen: Position, height: Double) -> Position {
        let way = ray(across: Float(screen.x / Self.columns * 2 - 1), upward: Float(1 - screen.y / Self.rows * 2))
        let fall = min(-0.02, way.y), reach = (Float(height) - place.y) / fall
        let spot = place + way * reach
        return Position(x: Double(spot.x), y: Double(spot.z) / 2)
    }
}
