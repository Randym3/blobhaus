import Foundation

/// A direction with length 1, or no direction at all. Measured in columns, so a diagonal looks like one on screen.
struct Heading: Equatable, Sendable {
    let x: Double
    let y: Double

    static let still = Heading(0, 0)
    static let right = Heading(1, 0)

    init(_ x: Double, _ y: Double) {
        let length = (x * x + y * y).squareRoot()
        self.x = length > 0 ? x / length : 0
        self.y = length > 0 ? y / length : 0
    }

    init(angle: Double) { self.init(cos(angle), sin(angle)) }

    var angle: Double { atan2(y, x) }
    var reversed: Heading { Heading(-x, -y) }

    func turned(by angle: Double) -> Heading { Heading(angle: self.angle + angle) }

    /// 1 for the same direction, 0 for a right angle, -1 for the opposite.
    func agreement(with other: Heading) -> Double { x * other.x + y * other.y }
}

extension Position {
    func heading(to other: Position) -> Heading { Heading(other.x - x, (other.y - y) * 2) }

    func moved(_ heading: Heading, by distance: Double) -> Position {
        Position(x: x + heading.x * distance, y: y + heading.y * distance / 2)
    }
}
