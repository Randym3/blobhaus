import Foundation

/// A spot or a direction in the world: `x` to the right, `y` up, and `z` toward whoever looks.
/// Measured in columns of the floor plan, like everything else in the game.
typealias Vector = SIMD3<Float>

extension SIMD3 where Scalar == Float {
    func dot(_ other: Vector) -> Float { x * other.x + y * other.y + z * other.z }
    var length: Float { dot(self).squareRoot() }
    var normalized: Vector { self / max(0.000_001, length) }
    func cross(_ other: Vector) -> Vector {
        Vector(y * other.z - z * other.y, z * other.x - x * other.z, x * other.y - y * other.x)
    }

    /// Around the upright axis. Something that looked at you then looks along `heading`.
    func turned(toward heading: Heading) -> Vector {
        let across = Float(heading.x), near = Float(heading.y)
        return Vector(x * near + z * across, y, z * near - x * across)
    }

    /// Around the axis from left to right. Positive tips the top toward you.
    func tipped(by angle: Float) -> Vector { Vector(x, y * cos(angle) - z * sin(angle), z * cos(angle) + y * sin(angle)) }
    /// Around the axis that points at you. Positive tips the top to the left.
    func leaned(by angle: Float) -> Vector { Vector(x * cos(angle) - y * sin(angle), y * cos(angle) + x * sin(angle), z) }
}

extension Position {
    /// A row of the floor plan is twice as deep as a column is wide.
    func raised(_ up: Double = 0) -> Vector { Vector(Float(x), Float(up), Float(y * 2)) }
}

extension Heading {
    var flat: Vector { Vector(Float(x), 0, Float(y)) }
}

/// Light, or a color, as it is before letters are made of it. 1 is as bright as a letter gets, and more is allowed.
typealias Glow = SIMD3<Float>

extension Ink {
    var glow: Glow { Glow(Float(red), Float(green), Float(blue)) / 255 }
}
