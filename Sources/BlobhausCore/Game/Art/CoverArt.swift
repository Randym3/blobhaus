import Foundation

/// Boulders, crates, and servers: lines of letters wrapped around something solid.
struct CoverArt {
    let cover: Cover
    let clock: Double

    static let height = 9.0

    private var x: Double { cover.position.x }
    /// The front edge, where it meets the ground.
    private var front: Double { cover.position.y + 1.6 }

    func paint(with brush: inout Brush) {
        switch cover.kind {
        case .boulder: paintBoulder(with: &brush)
        case .crate: paintCrate(with: &brush)
        case .server: paintServer(with: &brush)
        }
    }

    // MARK: Boulder

    private func paintBoulder(with brush: inout Brush) {
        let half = cover.radius + 0.6
        let outline = (0...16).map { step -> Position in
            let angle = Double(step) / 16 * .pi
            return Position(x: x + cos(angle) * reach(half, angle), y: front - sin(angle) * Self.height * 0.95 / 2)
        }
        brush.fill(outline)
        brush.letters { strokes in
            for row in 0..<8 {
                // Each line of text bends over the top like a stripe on a ball.
                let level = Double(row) / 8
                let width = (1 - level * level).squareRoot() * half - 0.6
                var index = row * 5
                for across in stride(from: -width, through: width, by: 0.86) {
                    let share = across / half
                    let sag = share * share * 1.6
                    let light = 0.24 + 0.32 * level - 0.16 * share
                    let code = Self.moss[index % Self.moss.count]
                    index += 1
                    guard code != Brush.space else { continue }
                    strokes.put(code, x: x + across, y: front, up: level * Self.height * 0.98 - sag * level + 0.5, size: 0.8, strokes.gray(light))
                }
            }
            for step in 0...34 {
                let angle = Double(step) / 34 * .pi
                strokes.put(
                    UInt8(ascii: "."), x: x + cos(angle) * reach(half, angle), y: front, up: sin(angle) * Self.height * 0.95 + 0.4,
                    size: 0.8, strokes.gray(0.75)
                )
            }
        }
    }

    /// Not quite round, and every boulder in its own way.
    private func reach(_ half: Double, _ angle: Double) -> Double { half * (1 + 0.05 * sin(angle * 5 + Double(cover.id) * 2)) }

    private static let moss = Array("8#$8 B8&o 88S# Q8% 0o8 ".utf8)

    // MARK: Box

    private func paintCrate(with brush: inout Brush) {
        paintBox(with: &brush, word: Array("NODE_MODULES FRAGILE ".utf8), height: Self.height)
        brush.letters { strokes in
            // Two planks across.
            for step in 0..<14 {
                let share = Double(step) / 13
                strokes.put(UInt8(ascii: "\\"), x: x - 5.4 + share * 10.8, y: front, up: 7 - share * 6, size: 0.8, strokes.gray(0.7))
                strokes.put(UInt8(ascii: "/"), x: x - 5.4 + share * 10.8, y: front, up: 1 + share * 6, size: 0.8, strokes.gray(0.7))
            }
        }
    }

    private func paintServer(with brush: inout Brush) {
        paintBox(with: &brush, word: Array("[====] [====] ".utf8), height: Self.height + 2)
        brush.letters { strokes in
            for row in 0..<5 {
                for light in 0..<3 {
                    let isOn = Int(clock * 3 + Double(cover.id * 7 + row * 5 + light * 3)) % 4 != 0
                    strokes.put(UInt8(ascii: "o"), x: x + 2.4 + Double(light) * 1.2, y: front, up: 1.6 + Double(row) * 1.8, size: 0.7, isOn ? strokes.tone.hacker : strokes.gray(0.2))
                }
            }
        }
    }

    /// Seen a little from above, so the top shows.
    private func paintBox(with brush: inout Brush, word: [UInt8], height: Double) {
        let half = cover.radius, depth = 3.4
        func corner(_ across: Double, _ up: Double) -> Position { Position(x: x + across, y: front - up / 2) }
        brush.fill([corner(-half, 0), corner(half, 0), corner(half, height), corner(half - 1.2, height + depth), corner(-half + 1.2, height + depth), corner(-half, height)])
        brush.letters { strokes in
            var index = cover.id
            for up in stride(from: 1.2, to: height - 0.6, by: 1.5) {
                for across in stride(from: -half + 1, through: half - 1, by: 0.82) {
                    let code = word[index % word.count]
                    index += 1
                    if code != Brush.space { strokes.put(code, x: x + across, y: front, up: up, size: 0.75, strokes.gray(0.24)) }
                }
            }
            for across in stride(from: -half, through: half, by: 0.8) {
                strokes.put(UInt8(ascii: "-"), x: x + across, y: front, up: 0.2, size: 0.8, strokes.gray(0.6))
                strokes.put(UInt8(ascii: "="), x: x + across, y: front, up: height, size: 0.8, strokes.gray(0.85))
                strokes.put(UInt8(ascii: "-"), x: x + across * (half - 1.2) / half, y: front, up: height + depth, size: 0.8, strokes.gray(0.6))
            }
            for up in stride(from: 0.9, to: height, by: 1.3) {
                for side in [-half, half] { strokes.put(UInt8(ascii: "|"), x: x + side, y: front, up: up, size: 0.8, strokes.gray(0.7)) }
            }
            for step in 1...2 {
                for side in [-1.0, 1] {
                    strokes.put(
                        UInt8(ascii: side < 0 ? "/" : "\\"), x: x + side * (half - Double(step) * 0.4), y: front,
                        up: height + depth * Double(step) / 3, size: 0.8, strokes.gray(0.6)
                    )
                }
            }
        }
    }
}
