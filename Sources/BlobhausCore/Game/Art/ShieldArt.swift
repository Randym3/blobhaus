import Foundation

/// A thin blue ring around whoever has a shield. It loses letters as it wears down.
struct ShieldArt {
    let foe: Foe
    let clock: Double

    func paint(with brush: inout Brush, at feet: Position) {
        let radius = foe.radius(at: clock) + 3
        let share = foe.shield.left / foe.shield.full
        let isHit = clock - foe.shield.hurtAt < 0.1
        let count = Int(radius * 4)
        brush.letters { strokes in
            // Ten slots at a time, so the holes are spread evenly.
            for step in 0..<count where Double(step * 7 % 10) < max(1, share * 10) {
                let angle = Double(step) / Double(count) * 2 * .pi
                strokes.put(
                    Self.stroke(at: angle), x: feet.x + cos(angle) * radius, y: feet.y, up: radius * 0.85 + sin(angle) * radius,
                    size: isHit ? 1.1 : 0.85, isHit ? strokes.gray(1) : strokes.tone.shield
                )
            }
        }
    }

    /// The line that runs along the edge of a circle.
    static func stroke(at angle: Double) -> UInt8 {
        let lines = Array("|\\-/".utf8)
        return lines[Int((angle / (.pi / 4)).rounded()) % 4]
    }
}
