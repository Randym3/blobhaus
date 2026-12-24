import Foundation

/// Boulders, crates, and servers. They look heavy, so you trust them with your life.
struct CoverArt {
    let cover: Cover
    let clock: Double

    static let height = 9.0

    /// The front edge, where it meets the ground.
    private var feet: Position { Position(x: cover.position.x, y: cover.position.y + 1.6) }

    func paint(with brush: inout Brush) {
        brush.shadow(x: feet.x + 1.4, y: feet.y - 0.3, halfWidth: cover.radius * 1.25, strength: 1)
        let half = cover.radius + 4
        brush.stamp("\(cover.kind) \(cover.id) \(cover.radius)", left: feet.x - half, top: feet.y - 8, right: feet.x + half, bottom: feet.y + 1.5) { brush in
            brush.figure(at: feet) { figure in
                switch cover.kind {
                case .boulder: paintBoulder(on: &figure)
                case .crate: paintCrate(on: &figure)
                case .server: paintServer(on: &figure)
                }
            }
        }
        if cover.kind == .server { brush.figure(at: feet) { paintLights(on: &$0) } }
    }

    private func paintBoulder(on figure: inout Figure) {
        let half = cover.radius + 0.6, tall = Self.height * 0.98, stone = Ink(0x6E7890), moss = Ink(0x5A9A62)
        /// Not quite round, and every boulder in its own way.
        func around(_ angle: Double, _ reach: Double = 1) -> (Double, Double) {
            let bump = reach * (1 + 0.06 * sin(angle * 5 + Double(cover.id) * 2))
            return (cos(angle) * half * bump, max(0, sin(angle)) * tall * bump)
        }
        let rim = (0...10).map { around(Double($0) / 10 * .pi) }
        figure.shape(rim + [(-half * 0.8, -0.5), (half * 0.8, -0.5)], .solid(stone), weight: 0.55)
        // Flat faces: one in the light, one in the shade.
        let peak = around(1.75, 0.55)
        figure.shape([rim[5], rim[6], rim[7], rim[8], (peak.0 - half * 0.3, peak.1 * 0.8), peak], .down(stone.lit(0.32), stone.lit(0.05)), weight: 0)
        figure.shape([rim[0], rim[1], rim[2], rim[3], (peak.0 + half * 0.4, peak.1 * 0.7), (half * 0.35, -0.3), (half * 0.8, -0.4)], .down(stone.shaded(0.3), stone.shaded(0.65)), weight: 0)
        figure.lines([[(peak.0, peak.1), (peak.0 + half * 0.4, peak.1 * 0.7), (half * 0.35, 0)], [(-half * 0.55, tall * 0.25), (-half * 0.3, tall * 0.38), (-half * 0.12, tall * 0.2)]], width: 0.3, stone.shaded(0.7), opacity: 0.8)
        // Moss on top, still made of letters.
        figure.shape([rim[3], rim[4], rim[5], rim[6], rim[7], around(2.0, 0.78), around(1.7, 0.7), around(1.4, 0.8), around(1.15, 0.72)], isSmooth: true, .down(moss.lit(0.18), moss.shaded(0.3)), weight: 0)
        let codes = Array("8#&%8B&o88S#Q8%0o8".utf8)
        figure.put((0..<16).map { index in
            let angle = 0.9 + Double(index % 8) * 0.18, reach = index < 8 ? 0.93 : 0.82, spot = around(angle, reach)
            return (codes[(index + cover.id) % codes.count], spot.0, spot.1)
        }, size: 0.85, moss.lit(0.45), opacity: 0.8)
    }

    private func paintCrate(on figure: inout Figure) {
        let half = cover.radius, tall = Self.height, wood = Ink(0xA97848)
        paintBox(on: &figure, half: half, height: tall, wood)
        figure.lines([1.0, 2, 3, 4].map { row -> [(Double, Double)] in [(-half, row * tall / 5), (half, row * tall / 5)] }, width: 0.22, wood.shaded(0.65))
        // A frame with two planks across, and somebody's warning stenciled on top.
        let planks: [[(Double, Double)]] = [[(-half + 1, 1), (half - 1, tall - 1)], [(-half + 1, tall - 1), (half - 1, 1)]]
        for line in planks {
            figure.line(line, width: 1.9, wood.shaded(0.72))
            figure.line(line, width: 1.3, wood.lit(0.06))
        }
        figure.line([(-half + 0.6, 0.7), (half - 0.6, 0.7), (half - 0.6, tall - 0.7), (-half + 0.6, tall - 0.7)], isClosed: true, width: 1.2, wood.lit(0.16))
        figure.line([(-half + 1.2, 1.3), (half - 1.2, 1.3), (half - 1.2, tall - 1.3), (-half + 1.2, tall - 1.3)], isClosed: true, width: 0.2, wood.shaded(0.7))
        figure.box(-5, tall / 2 - 1.1, 5, tall / 2 + 1.1, .solid(wood.lit(0.2)), weight: 0.2)
        figure.write("FRAGILE", 0, tall / 2, size: 1.3, Ink(0x8E2A22))
        figure.shapes([(-half + 0.6, 0.7), (half - 0.6, 0.7), (-half + 0.6, tall - 0.7), (half - 0.6, tall - 0.7)].map { ovalPoints(x: $0.0, y: $0.1, halfWidth: 0.28, halfHeight: 0.28) }, isSmooth: true, .flat(wood.shaded(0.75)))
    }

    private func paintServer(on figure: inout Figure) {
        let half = cover.radius, tall = Self.height + 2, metal = Ink(0x4C566E)
        paintBox(on: &figure, half: half, height: tall, metal)
        for row in 0..<5 {
            let bottom = 0.8 + Double(row) * 2
            figure.box(-half + 0.7, bottom, half - 0.7, bottom + 1.6, corner: 0.25, .down(Ink(0x2A3040), Ink(0x171B27)), weight: 0.15)
            let slots = (0..<5).map { slot -> [(Double, Double)] in
                let x = -half + 1.6 + Double(slot) * 1.1
                return [(x, bottom + 0.4), (x, bottom + 1.2)]
            }
            figure.lines(slots, width: 0.35, metal.lit(0.1))
        }
    }

    private func paintLights(on figure: inout Figure) {
        for row in 0..<5 {
            let bottom = 0.8 + Double(row) * 2
            for light in 0..<3 {
                let isOn = Int(clock * 3 + Double(cover.id * 7 + row * 5 + light * 3)) % 4 != 0, x = 2.2 + Double(light) * 1.3
                figure.oval(x, bottom + 0.8, 0.38, 0.38, .flat(isOn ? Ink(0x4DF08A) : Ink(0x3A4256)), weight: 0)
            }
        }
        figure.glow(3.5, 5.5, radius: 9, Ink(0x4DF08A), 0.22)
    }

    /// Seen a little from above and from the left, so the top and the right side show.
    private func paintBox(on figure: inout Figure, half: Double, height: Double, _ color: Ink) {
        let depth = 3.0, slide = 1.8
        figure.shape([(half, 0), (half + slide, 1.4), (half + slide, height + depth - 0.6), (half, height)], .down(color.shaded(0.45), color.shaded(0.75)))
        figure.shape([(-half, height), (half, height), (half + slide, height + depth - 0.6), (-half + slide, height + depth - 0.6)], .down(color.lit(0.4), color.lit(0.2)))
        figure.box(-half, 0, half, height, .solid(color))
    }
}
