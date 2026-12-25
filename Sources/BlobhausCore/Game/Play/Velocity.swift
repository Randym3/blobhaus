import Foundation

/// Speed with a direction, in columns per second. Everything that moves speeds up and slows down through this.
struct Velocity: Equatable, Sendable {
    var x: Double
    var y: Double

    static let still = Velocity(.still, speed: 0)

    init(_ heading: Heading, speed: Double) {
        x = heading.x * speed
        y = heading.y * speed
    }

    var speed: Double { (x * x + y * y).squareRoot() }
    var heading: Heading { speed > 0.5 ? Heading(x, y) : .still }

    /// Closes in on `goal`. A higher `grip` gets there sooner, and the frame rate doesn't matter.
    mutating func approach(_ goal: Velocity, grip: Double, seconds: Double) {
        let share = 1 - exp(-grip * seconds)
        x += (goal.x - x) * share
        y += (goal.y - y) * share
    }

    mutating func kick(_ heading: Heading, by speed: Double) {
        x += heading.x * speed
        y += heading.y * speed
    }
}

extension Position {
    func moved(_ velocity: Velocity, for seconds: Double) -> Position {
        Position(x: x + velocity.x * seconds, y: y + velocity.y * seconds / 2)
    }
}
