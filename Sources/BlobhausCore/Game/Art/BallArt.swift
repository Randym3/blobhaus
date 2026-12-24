import Foundation

/// A round, shaded body with words that stick to its surface. When it turns, the words travel around it.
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
    var color = Ink(0x59627E)
    /// Light that wraps around the dark side. It sets the ball apart from whatever is behind it.
    var rim = Ink(0x9FB4E8)
    var ink = Ink(0xF4F4F6)

    static let letterSize = 0.95

    var halfWidth: Double { radius / stretch.squareRoot() }
    var halfHeight: Double { radius * stretch }

    /// Paints it standing on the feet of the figure.
    func paint(on figure: inout Figure) {
        let lean = lean, tall = halfHeight * 2
        figure.bend = { height in lean * height / tall }
        figure.oval(0, halfHeight, halfWidth, halfHeight, .round(color), weight: 0.5)
        paintRim(on: &figure)
        paintWords(on: &figure)
        // The bright spot where the light hits first.
        figure.oval(-halfWidth * 0.38, halfHeight * 1.56, halfWidth * 0.3, halfHeight * 0.16, turned: 0.5, .rings([.init(.white, 0.55), .init(.white, 0, at: 1)]), weight: 0)
    }

    private func paintRim(on figure: inout Figure) {
        func arc(_ reach: Double, _ angles: [Double]) -> [(Double, Double)] {
            angles.map { (cos($0) * halfWidth * reach, halfHeight + sin($0) * halfHeight * reach) }
        }
        let outside = stride(from: -1.9, through: 0.75, by: 0.265).map { $0 }
        // A crescent: along the edge, and back a little further in.
        let inside = outside.reversed().map { angle in (cos(angle) * halfWidth * 0.93 - 0.35, halfHeight + sin(angle) * halfHeight * 0.93 + 0.3) }
        figure.shape(arc(0.97, outside) + inside, isSmooth: true, .down([.init(rim, 0.1), .init(rim, 0.75, at: 0.55), .init(rim, 0.35, at: 1)]), weight: 0)
    }

    private func paintWords(on figure: inout Figure) {
        let sinTurn = sin(turn), cosTurn = cos(turn)
        // A few shades, so the letters stay quick to draw.
        var shades: [[(code: UInt8, x: Double, up: Double)]] = Array(repeating: [], count: 4)
        for (index, spot) in Self.surface.enumerated() {
            // Turned around the upright axis, then tipped toward the viewer.
            let x = spot.x * cosTurn - spot.z * sinTurn, flatZ = spot.x * sinTurn + spot.z * cosTurn
            let y = spot.y * Self.tipCos + flatZ * -Self.tipSin, z = flatZ * Self.tipCos + spot.y * Self.tipSin
            guard z > 0.3 else { continue }
            let light = min(0.99, max(0, -0.45 * x + 0.55 * y + 0.5 * z) * min(1, (z - 0.2) * 2.2))
            shades[Int(light * 4)].append((word[index % word.count], x * halfWidth, halfHeight + y * halfHeight))
        }
        for (shade, letters) in shades.enumerated() where !letters.isEmpty {
            figure.put(letters, size: Self.letterSize, ink, opacity: 0.12 + 0.24 * Double(shade))
        }
    }

    /// Where a spot on the face is right now, or nil when it is on the far side. `side` and `height` are angles from the nose.
    func face(side: Double, height: Double) -> (x: Double, up: Double, width: Double)? {
        // The face never turns all the way to the edge, so you can always tell who is looking where.
        let nose = Heading(cos(turn) * 0.55, 0.72 + 0.65 * sin(turn))
        let angle = nose.angle - side
        let x = cos(angle) * cos(height), z = sin(angle) * cos(height), y = sin(height)
        guard z > 0.12 else { return nil }
        let tipped = y * Self.tipCos - z * Self.tipSin
        return (x * halfWidth, halfHeight + tipped * halfHeight, min(1, z + 0.25))
    }

    func paintEyes(on figure: inout Figure, color: Ink, isClosed: Bool = false, isEvil: Bool = false) {
        let size = radius / 6
        for side in [-0.36, 0.36] {
            guard let spot = face(side: side, height: 0.02) else { continue }
            let socket = 1.6 * spot.width * size, width = (isEvil ? 1.35 : 1.12) * spot.width * size
            if isClosed {
                let half = socket * 0.8, low = spot.up - 0.5 * size
                let lid: [(Double, Double)] = [(spot.x - half, spot.up), (spot.x, low), (spot.x + half, spot.up)]
                figure.line(lid, isSmooth: true, width: 0.6 * size, color)
                continue
            }
            let tall = (isEvil ? 0.95 : 1.95) * stretch * size
            // Evil blobs squint down toward the nose, because they mean it.
            let slant = isEvil ? (side < 0 ? -0.5 : 0.5) : 0
            figure.oval(spot.x, spot.up, socket, tall + 0.55 * size, turned: slant, .flat(self.color.shaded(0.88)), weight: 0)
            figure.withColor { $0.oval(spot.x, spot.up, width, tall, turned: slant, .down(color.lit(0.4), color), weight: 0) }
        }
    }

    private static let tipSin = sin(0.3), tipCos = cos(0.3)

    private struct Spot { let x: Double, y: Double, z: Double }

    /// Evenly spread rows of spots on a ball with radius 1.
    private static let surface: [Spot] = {
        var spots: [Spot] = []
        let rows = 11
        for row in 0..<rows {
            let height: Double = Double.pi * ((Double(row) + 0.5) / Double(rows) - 0.5)
            let around: Double = cos(height) * 33.66
            let count = max(1, Int(around))
            for index in 0..<count {
                // Backward, so words read from left to right.
                let angle = -Double(index) / Double(count) * 2 * .pi
                spots.append(Spot(x: cos(angle) * cos(height), y: sin(height), z: sin(angle) * cos(height)))
            }
        }
        return spots
    }()
}
