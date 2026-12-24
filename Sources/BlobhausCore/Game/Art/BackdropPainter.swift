import Foundation

/// Paints everything in a place that never moves. It only runs once for each place, so it can take its time.
struct BackdropPainter {
    let place: Place
    let land: Land
    let isNight: Bool
    let horizon: Double
    let width: Double
    let depth: Double

    static let torches = [20.0, 58, 92, 130]

    func paint(with brush: inout Brush, _ dice: inout Dice) {
        brush.box(left: 0, top: 0, right: width, bottom: horizon + 0.5, .down([.init(land.skyTop), .init(land.skyLow, at: 1)]))
        if place == .productionCave { paintCave(with: &brush, &dice) } else { paintSky(with: &brush, &dice) }
        paintGround(with: &brush, &dice)
        for pool in place.pools { paintShore(of: pool, with: &brush) }
        if place != .productionCave { paintTrees(with: &brush, &dice) }
        if place == .backlogFields { paintBlobhaus(with: &brush) }
        paintDusk(with: &brush)
    }

    // MARK: Far away

    private func paintSky(with brush: inout Brush, _ dice: inout Dice) {
        let moon = Position(x: 88, y: 5.6)
        brush.glow(x: moon.x, y: moon.y, radius: 34, land.light, isNight ? 0.4 : 0.9)
        brush.shape(ovalPoints(x: moon.x, y: moon.y, halfWidth: 4.6, halfHeight: 2.3), isSmooth: true, .round(land.light))
        for (x, y, size) in [(86.6, 5.0, 0.9), (89.6, 6.4, 1.2), (88.6, 4.4, 0.5)] {
            brush.shape(ovalPoints(x: x, y: y, halfWidth: size, halfHeight: size / 2), isSmooth: true, .flat(land.light.shaded(0.25), 0.5))
        }
        if isNight {
            // Stars that are really punctuation.
            let codes = Array(".*'.+.".utf8)
            brush.letters { strokes in
                for _ in 0..<90 {
                    let code = codes.randomElement(using: &dice)!, x = Double.random(in: 0...width, using: &dice), y = Double.random(in: 0.3...8, using: &dice)
                    let size = Double.random(in: 0.5...0.9, using: &dice), opacity = Double.random(in: 0.2...0.8, using: &dice)
                    strokes.put(code, x: x, y: y, size: size, land.light, opacity: opacity)
                }
            }
        }
        // Three rows of hills. Each is darker and lower than the one behind it.
        for layer in 0..<3 {
            let share = Double(layer) / 2, color = land.farHill.mixed(with: land.nearHill, share)
            let ridge = stride(from: -4.0, through: width + 4, by: 4).map { x -> (Double, Double) in
                let wide = sin(x * 0.045 + Double(layer) * 2.1) * 1.6, small = sin(x * 0.11 + Double(layer) * 4) * 0.8
                return (x, 8 + share * 2 - (wide + small) * (1 - share * 0.35))
            }
            brush.shape(ridge + [(width + 4, horizon + 1), (-4, horizon + 1)], .down([.init(color.lit(isNight ? 0.1 : 0.2)), .init(color, at: 0.5), .init(color.mixed(with: land.skyLow, 0.35), at: 1)]))
            brush.line(ridge, isSmooth: true, width: 0.3, land.light, opacity: isNight ? 0.16 : 0.5)
        }
    }

    private func paintCave(with brush: inout Brush, _ dice: inout Dice) {
        for x in Self.torches { brush.glow(x: x, y: 8, radius: 30, land.light, 0.45) }
        // Blocks in the wall.
        for row in 0..<5 {
            for column in 0..<13 {
                let left = Double(column) * 12 + (row % 2 == 0 ? 0 : -6), top = 2 + Double(row) * 2
                let shade = Double.random(in: 0.1...0.4, using: &dice)
                brush.box(left: left + 0.25, top: top + 0.12, right: left + 11.75, bottom: top + 1.88, .solid(land.farHill.mixed(with: land.nearHill, shade)), opacity: 0.75)
            }
        }
        for x in Self.torches {
            brush.shape([(x - 1.6, 8.4), (x + 1.6, 8.4), (x + 0.6, 10.4), (x - 0.6, 10.4)], .solid(Ink(0x6A6472)))
            brush.box(left: x - 2, top: 8.2, right: x + 2, bottom: 8.7, .solid(Ink(0x8A8494)))
        }
        // Stone teeth hang from the ceiling, the near ones darker.
        for layer in 0..<2 {
            let color = layer == 0 ? land.nearHill : land.skyTop
            for index in 0..<26 {
                let x = Double(index) * 6 + Double(layer) * 3 + .random(in: -1.5...1.5, using: &dice), half = Double.random(in: 2.4...4.4, using: &dice)
                let tip = Double.random(in: 4...8.4, using: &dice) - Double(layer) * 1.6
                brush.shape([(x - half, -0.5), (x + half, -0.5), (x + 0.5, tip), (x - 0.2, tip + 0.3)], .across([.init(color.lit(0.16)), .init(color, at: 0.45), .init(color.shaded(0.5), at: 1)]))
            }
        }
        brush.box(left: 0, top: horizon - 0.4, right: width, bottom: horizon + 0.6, .down([.init(Ink(0x05060F), 0), .init(Ink(0x05060F), 0.55, at: 1)]))
    }

    // MARK: The ground

    /// Slabs of text that nobody reads anymore, now with weeds in between.
    private func paintGround(with brush: inout Brush, _ dice: inout Dice) {
        brush.box(left: 0, top: horizon, right: width, bottom: depth, .down(land.groundFar, land.groundNear))
        for _ in 0..<26 {
            let x = Double.random(in: 0...width, using: &dice), y = Double.random(in: horizon + 3...depth, using: &dice), size = Double.random(in: 6...15, using: &dice)
            brush.shape(ovalPoints(x: x, y: y, halfWidth: size, halfHeight: size * 0.17), isSmooth: true, .rings([.init(land.grass, isNight ? 0.2 : 0.35), .init(land.grass, 0, at: 1)]))
        }
        let words = [
            "TODO fix this later", "// do not touch", "works on my machine", "FIXME FIXME FIXME", "if (true) return true",
            "temporary since 2014", "git commit -m wip", "undefined undefined", "sleep(1000) // why",
        ]
        for row in 0..<9 {
            for column in -1..<9 where Int.random(in: 0..<10, using: &dice) < 6 {
                let left = Double(column) * 18 + (row % 2 == 0 ? 0 : 9) + .random(in: -1...1, using: &dice), top = horizon + 1.6 + Double(row) * 3.7
                paintSlab(words.randomElement(using: &dice)!, left: left, top: top, nearness: Double(row) / 8, with: &brush, &dice)
            }
        }
        brush.letters { strokes in
            for _ in 0..<170 {
                strokes.put(Array(".,:;'".utf8).randomElement(using: &dice)!, x: .random(in: 0...width, using: &dice), y: .random(in: horizon + 1...depth, using: &dice), size: 0.8, land.grass, opacity: 0.6)
            }
        }
    }

    /// A flat stone with a word cut into it. It has a light edge, a thick front, and a shadow.
    private func paintSlab(_ word: String, left: Double, top: Double, nearness: Double, with brush: inout Brush, _ dice: inout Dice) {
        let wide = 15.4, tall = 2.6, slant = 2.2, chip = Double.random(in: 0.3...1.4, using: &dice)
        let color = land.slab.mixed(with: land.groundNear, 0.25 + nearness * 0.35 + .random(in: -0.12...0.12, using: &dice))
        let face = [(left + slant + chip, top), (left + wide + slant, top + 0.05), (left + wide + slant - 0.2, top + 0.35), (left + wide, top + tall), (left + chip * 0.8, top + tall), (left, top + tall - 0.3)]
        brush.shape(face.map { ($0.0 + 0.9, $0.1 + 0.75) }, .flat(brush.tone.shadow, isNight ? 0.4 : 0.22))
        brush.shape(face.map { ($0.0, $0.1 + 0.32) }, .flat(color.shaded(0.5)))
        brush.shape(face, .down(color.lit(0.1), color.shaded(0.08)))
        brush.line([face[5], face[0], face[1]], width: 0.18, color.lit(0.45), opacity: 0.7)
        brush.letters { strokes in
            for line in 0..<2 {
                let codes = Array(word.utf8), size = min(0.76, 13 / Double(codes.count))
                for (index, code) in codes.enumerated() where code != Brush.space {
                    // Every line slants a little, like the stone does. A light copy below makes it look carved.
                    let x = left + 2.5 + Double(index) * size - Double(line) * 0.9, y = top + 0.75 + Double(line) * 1.05
                    strokes.put(code, x: x + 0.07, y: y + 0.06, size: size, color.lit(0.35), opacity: 0.5)
                    strokes.put(code, x: x, y: y, size: size, color.shaded(0.6), opacity: 0.9)
                }
            }
        }
    }

    private func paintShore(of pool: Pool, with brush: inout Brush) {
        let middle = pool.middle
        func edge(_ reach: Double, down: Double = 0) -> [(Double, Double)] {
            (0..<28).map { step in
                let angle = Double(step) / 28 * 2 * .pi, bump = pool.halfWidth * reach * (1 + 0.03 * sin(angle * 7) + 0.02 * sin(angle * 3 + middle.x))
                return (middle.x + cos(angle) * bump, middle.y + sin(angle) * bump / 2 + down)
            }
        }
        let bank = land.groundFar.mixed(with: land.slab, 0.6)
        brush.shape(edge(1.09), isSmooth: true, .down(bank.shaded(0.25), bank.lit(0.12)))
        // The water lies lower than the ground, so the far bank throws a shadow on it.
        brush.shape(edge(1.01), isSmooth: true, .flat(bank.shaded(0.6)))
        brush.shape(edge(0.985, down: 0.35), isSmooth: true, .down([.init(land.water.shaded(0.45)), .init(land.water, at: 0.4), .init(land.water.mixed(with: land.shine, 0.22), at: 1)]))
        brush.line(Array(edge(0.97, down: 0.35)[2...12]), isSmooth: true, width: 0.35, land.shine, opacity: 0.5)
        if place == .productionCave { brush.glow(x: middle.x, y: middle.y, radius: pool.halfWidth * 1.7, squash: 0.6, land.light, 0.5) }
    }

    // MARK: Trees

    private struct Tree {
        let x: Double
        let halfWidth: Double
        let leaf: Ink
    }

    private var trees: [Tree] {
        let green = Ink(0x3F9A72), red = Ink(0xB0445C), violet = Ink(0x8468BC)
        switch place {
        case .backlogFields: return [(62, 8, green), (76, 6, red), (112, 7, green), (126, 9, green), (143, 7, green)].map(Tree.init)
        case .legacyWoods:
            return [
                (8, 10, green), (26, 8, green), (42, 9, red), (60, 10, green), (79, 8, green), (95, 10, red), (113, 8, green), (128, 9, green), (144, 9, red),
            ].map(Tree.init)
        case .dependencySwamp: return [(12, 8, violet), (32, 6, green), (48, 7, green), (68, 7, violet), (92, 8, violet), (114, 7, green), (138, 9, violet)].map(Tree.init)
        case .productionCave: return []
        }
    }

    private func paintTrees(with brush: inout Brush, _ dice: inout Dice) {
        // A dark row further back makes the ones in front stand out.
        for index in 0..<22 {
            let x = Double(index) * 7.2 + .random(in: -2...2, using: &dice), half = Double.random(in: 3...5, using: &dice), top = Double.random(in: 7.4...8.8, using: &dice)
            let color = land.nearHill.mixed(with: land.farHill, 0.2)
            if index % 3 == 0 {
                brush.shape(ovalPoints(x: x, y: top + 1.5, halfWidth: half, halfHeight: 1.9), isSmooth: true, .down(color.lit(0.08), color.shaded(0.25)))
                brush.box(left: x - 0.4, top: top + 2, right: x + 0.4, bottom: horizon + 0.3, .flat(color.shaded(0.3)))
            } else {
                brush.shape([(x, top - 0.8), (x + half * 0.7, top + 2), (x + half * 0.4, top + 1.9), (x + half, horizon + 0.3), (x - half, horizon + 0.3), (x - half * 0.4, top + 1.9), (x - half * 0.7, top + 2)], .down(color.lit(0.08), color.shaded(0.25)))
            }
        }
        for tree in trees { paint(tree, with: &brush, &dice) }
    }

    private func paint(_ tree: Tree, with brush: inout Brush, _ dice: inout Dice) {
        let x = tree.x, foot = horizon + 0.7, half = tree.halfWidth, leaf = isNight ? tree.leaf.mixed(with: land.nearHill, 0.25) : tree.leaf.lit(0.15)
        let bark = Ink(0x5E4A48).mixed(with: land.nearHill, 0.2)
        brush.shadow(x: x + half * 0.5, y: foot + 0.4, halfWidth: half * 1.15, strength: 0.9)
        brush.shape([(x - 2, foot + 0.1), (x - 0.9, foot - 0.9), (x - 0.75, foot - 4.5), (x + 0.75, foot - 4.5), (x + 0.95, foot - 0.9), (x + 2.3, foot + 0.15), (x + 0.4, foot - 0.2)], .across([.init(bark.lit(0.2)), .init(bark, at: 0.4), .init(bark.shaded(0.6), at: 1)]))
        // Balls of leaves, the lower ones in the shade of the upper ones.
        let puffs: [(Double, Double, Double)] = [(-0.55, 4.1, 0.6), (0.58, 4, 0.58), (0, 3.7, 0.7), (-0.32, 5.7, 0.62), (0.36, 5.6, 0.6), (0, 6.9, 0.55)]
        for (index, puff) in puffs.enumerated() {
            let shade = max(0, 0.42 - Double(index) * 0.09), size = half * puff.2
            brush.shape(ovalPoints(x: x + puff.0 * half, y: foot - puff.1, halfWidth: size, halfHeight: size * 0.42), isSmooth: true, .round(leaf.shaded(shade)))
        }
        brush.letters { strokes in
            for _ in 0..<Int(half * 5) {
                let angle = Double.random(in: 0...(2 * .pi), using: &dice), reach = Double.random(in: 0...0.85, using: &dice).squareRoot()
                let across = cos(angle) * reach * half, up = 5.4 - sin(angle) * reach * 2.6
                let isLit = across < 0 || up > 6
                strokes.put(Array("&%8@".utf8).randomElement(using: &dice)!, x: x + across, y: foot - up, size: 0.8, isLit ? leaf.lit(0.4) : leaf.shaded(0.45), opacity: 0.5)
            }
        }
    }

    // MARK: Home

    /// Home, seen from outside, with the lights on.
    private func paintBlobhaus(with brush: inout Brush) {
        let left = 6.0, right = 27.0, foot = 13.2, eaves = 8.2, ridge = 5.4
        let wall = isNight ? Ink(0x55608A) : Ink(0xF1E6D2), roof = isNight ? Ink(0x8E3F55) : Ink(0xC25A5A), glow = Ink(0xFFD98A), wood = Ink(0x7A4E34)
        brush.shadow(x: 19, y: foot, halfWidth: 15, strength: 1)
        brush.box(left: 19.4, top: 4.4, right: 22, bottom: 7, .across([.init(roof.lit(0.1)), .init(roof.shaded(0.5), at: 1)]))
        brush.box(left: 19, top: 4.1, right: 22.4, bottom: 4.6, .solid(wall))
        brush.shape([(right, eaves), (right + 3.4, eaves - 0.6), (right + 3.4, foot - 0.7), (right, foot)], .down(wall.shaded(0.55), wall.shaded(0.7)))
        brush.box(left: left, top: eaves, right: right, bottom: foot, .solid(wall))
        // The roof hangs over and throws a shadow on the wall.
        brush.box(left: left, top: eaves, right: right, bottom: eaves + 0.8, .down([.init(Ink(0x05060F), 0.55), .init(Ink(0x05060F), 0, at: 1)]))
        brush.shape([(right + 1, eaves + 0.2), (right - 3.4, ridge), (right, ridge - 0.5), (right + 4.6, eaves - 0.6)], .flat(roof.shaded(0.6)))
        brush.shape([(left - 1.4, eaves + 0.2), (left + 3, ridge), (right - 3.4, ridge), (right + 1, eaves + 0.2)], .down(roof.lit(0.2), roof.shaded(0.2)))
        brush.lines((1...3).map { row in
            let y = ridge + Double(row) * 0.72, reach = Double(row) * 1.1
            return [Position(x: left + 3 - reach, y: y), Position(x: right - 3.4 + reach, y: y)]
        }, width: 0.2, roof.shaded(0.5), opacity: 0.7)
        brush.writeBold("BLOBHAUS", x: 16.4, y: 6.95, size: 1.35, glow)
        for x in [8.2, 21.2] {
            brush.glow(x: x + 1.8, y: 10.5, radius: 10, glow, 0.4)
            brush.box(left: x - 0.35, top: 9.3, right: x + 3.95, bottom: 11.7, .solid(wood))
            brush.box(left: x, top: 9.5, right: x + 3.6, bottom: 11.4, .down(glow.lit(0.4), Ink(0xF2A03D)))
            brush.lines([[Position(x: x + 1.8, y: 9.5), Position(x: x + 1.8, y: 11.4)], [Position(x: x, y: 10.45), Position(x: x + 3.6, y: 10.45)]], width: 0.35, wood)
        }
        brush.box(left: 14, top: 9.4, right: 19, bottom: foot, .solid(wood))
        brush.box(left: 14.6, top: 9.8, right: 18.4, bottom: foot, .down(Ink(0xA8683E), Ink(0x5E3620)))
        brush.shape(ovalPoints(x: 17.6, y: 11.6, halfWidth: 0.35, halfHeight: 0.18), isSmooth: true, .flat(glow))
        // Light falls out on the grass.
        brush.shape([(14.6, foot), (18.4, foot), (22, foot + 2.4), (12, foot + 2.4)], .down([.init(glow, 0.3), .init(glow, 0, at: 1)]))
    }

    /// The edges are darker, which pulls the eye to the middle.
    private func paintDusk(with brush: inout Brush) {
        let dark = Ink(0x05060F), strength = isNight ? 0.5 : 0.14
        brush.box(left: 0, top: depth - 11, right: width, bottom: depth, .down([.init(dark, 0), .init(dark, strength, at: 1)]))
        brush.box(left: 0, top: 0, right: 16, bottom: depth, .across([.init(dark, strength), .init(dark, 0, at: 1)]))
        brush.box(left: width - 16, top: 0, right: width, bottom: depth, .across([.init(dark, 0), .init(dark, strength, at: 1)]))
    }
}
