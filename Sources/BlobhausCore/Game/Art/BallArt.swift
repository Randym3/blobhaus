import Foundation

/// A round body made of letters that stick to its surface. When it turns, the letters travel around it.
struct BallArt {
    /// Letters to write around the body, over and over.
    var word: [UInt8]
    var radius = 6.0
    /// 1 is round. Below 1 is flat and wide, above 1 is tall and thin.
    var stretch = 1.0
    /// How far the top is ahead of the bottom, in columns.
    var lean = 0.0
    /// Where it looks. 0 is right, and a quarter turn is toward you.
    var turn = 0.0
    /// The darkest and the lightest gray.
    var shades = 0.2...1.0
    /// Replaces gray, for example when hit.
    var color: Ink?

    static let letterSize = 0.8

    var halfWidth: Double { radius / stretch.squareRoot() }
    var halfHeight: Double { radius * stretch }

    func paint(with brush: inout Brush, at feet: Position, up: Double) {
        let middle = up + halfHeight
        brush.fillOval(x: feet.x + lean / 2, y: feet.y, up: middle, halfWidth: halfWidth + 0.2, halfHeight: halfHeight + 0.2)
        let sinTurn = sin(turn), cosTurn = cos(turn)
        brush.letters { strokes in
            for (index, spot) in Self.surface.enumerated() {
                // Turned around the upright axis, then tipped toward the viewer.
                let x = spot.x * cosTurn - spot.z * sinTurn, flatZ = spot.x * sinTurn + spot.z * cosTurn
                let y = spot.y * Self.tipCos + flatZ * -Self.tipSin, z = flatZ * Self.tipCos + spot.y * Self.tipSin
                guard z > 0.06 else { continue }
                let light = max(0, -0.5 * x + 0.62 * y + 0.6 * z)
                let shade = shades.lowerBound + (shades.upperBound - shades.lowerBound) * min(1, light * light * 0.75 + 0.3 * light + 0.12)
                strokes.put(
                    word[index % word.count], x: feet.x + x * halfWidth + lean * (y + 1) / 2, y: feet.y, up: middle + y * halfHeight,
                    size: Self.letterSize, color ?? strokes.gray(shade)
                )
            }
        }
    }

    /// Where a spot on the face is right now, or nil when it is on the far side. `side` and `height` are angles from the nose.
    func face(side: Double, height: Double, at feet: Position, up: Double) -> (x: Double, up: Double, width: Double)? {
        // The face never turns all the way to the edge, so you can always tell who is looking where.
        let nose = Heading(cos(turn) * 0.55, 0.72 + 0.65 * sin(turn))
        let angle = nose.angle - side
        let x = cos(angle) * cos(height), z = sin(angle) * cos(height), y = sin(height)
        guard z > 0.12 else { return nil }
        let tipped = y * Self.tipCos - z * Self.tipSin
        return (feet.x + x * halfWidth + lean * (tipped + 1) / 2, up + halfHeight + tipped * halfHeight, min(1, z + 0.25))
    }

    func paintEyes(with brush: inout Brush, at feet: Position, up: Double, color: Ink, isClosed: Bool = false, isEvil: Bool = false) {
        for side in [-0.36, 0.36] {
            guard let spot = face(side: side, height: 0.02, at: feet, up: up) else { continue }
            let height = isClosed ? 0.25 : 1.75 * stretch
            brush.fillOval(x: spot.x, y: feet.y, up: spot.up, halfWidth: 1.75 * spot.width, halfHeight: 2.6 * stretch)
            // Evil blobs squint down toward the nose, because they mean it.
            brush.fillOval(
                x: spot.x, y: feet.y, up: spot.up, halfWidth: (isEvil ? 1.3 : 1.05) * spot.width,
                halfHeight: isEvil ? height * 0.5 : height, tilt: isEvil ? side * 1.6 : 0, color
            )
        }
    }

    private static let tipSin = sin(0.3), tipCos = cos(0.3)

    private struct Spot { let x: Double, y: Double, z: Double }

    /// Evenly spread rows of spots on a ball with radius 1.
    private static let surface: [Spot] = {
        var spots: [Spot] = []
        let rows = 14
        for row in 0..<rows {
            let height = (Double(row) + 0.5) / Double(rows) * .pi - .pi / 2
            let count = max(1, Int(2 * .pi * cos(height) * 6 / 0.92))
            for index in 0..<count {
                // Backward, so words read from left to right.
                let angle = -Double(index) / Double(count) * 2 * .pi
                spots.append(Spot(x: cos(angle) * cos(height), y: sin(height), z: sin(angle) * cos(height)))
            }
        }
        return spots
    }()
}

extension Brush.Strokes {
    func gray(_ strength: Double) -> Ink { tone.gray(strength) }
}
