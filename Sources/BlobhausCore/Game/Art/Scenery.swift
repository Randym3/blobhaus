import Foundation

/// One outside place. The ground and the trees never move, so they are painted once. Grass, water, and lights move.
struct Scenery: Sendable {
    let place: Place
    let lighting: Lighting
    let backdrop: Picture
    private let blades: [Blade]
    private let tufts: [Blade]

    /// A stem of grass that leans with the wind.
    private struct Blade: Sendable {
        let x: Double
        let y: Double
        let height: Int
        let shade: Double
    }

    static func of(_ place: Place, _ lighting: Lighting) -> Scenery { all[place.rawValue + lighting.rawValue]! }

    var name: String { place.rawValue + lighting.rawValue }

    private static let all: [String: Scenery] = {
        var all: [String: Scenery] = [:]
        for place in Place.allCases {
            for lighting in [Lighting.night, .day] {
                let scenery = Scenery(place, lighting)
                all[scenery.name] = scenery
            }
        }
        return all
    }()

    private static let horizon = 12.0

    private init(_ place: Place, _ lighting: Lighting) {
        self.place = place
        self.lighting = lighting
        var dice = Dice(seed: UInt64(place.rawValue.count * 31))
        let isCave = place == .productionCave
        blades = isCave ? [] : (0..<230).map { index in
            Blade(
                x: Double(index) / 230 * 152 - 1 + .random(in: -0.5...0.5, using: &dice), y: Self.horizon + .random(in: -0.6...0.9, using: &dice),
                height: .random(in: 3...6, using: &dice), shade: .random(in: 0.12...0.3, using: &dice)
            )
        }
        let pools = place.pools
        tufts = (0..<(isCave ? 30 : 130)).map { _ in
            Blade(
                x: .random(in: 2...148, using: &dice), y: .random(in: 14...45, using: &dice),
                height: .random(in: 1...3, using: &dice), shade: .random(in: 0.14...0.34, using: &dice)
            )
        }.filter { tuft in !pools.contains { $0.contains(Position(x: tuft.x, y: tuft.y)) } }

        var brush = Brush(columns: Double(FloorPlan.columns), rows: Double(FloorPlan.rows), tone: .of(lighting))
        Self.paintGround(of: place, with: &brush, &dice)
        for pool in pools { Self.paintShore(of: pool, with: &brush) }
        if isCave {
            Self.paintCaveWall(with: &brush, &dice)
        } else {
            Self.paintFarGrass(with: &brush, &dice)
            for tree in Self.trees(in: place) { Self.paint(tree, with: &brush, &dice) }
        }
        if place == .backlogFields { Self.paintBlobhaus(with: &brush) }
        backdrop = brush.picture
    }

    // MARK: Moving parts

    /// `passers` push the grass aside as they go through it.
    func paintMovingParts(with brush: inout Brush, clock: Double, passers: [Position]) {
        for pool in place.pools { paintWater(of: pool, with: &brush, clock: clock) }
        brush.letters { strokes in
            for blade in blades { paint(blade, with: &strokes, clock: clock, push: 0) }
            for tuft in tufts { paint(tuft, with: &strokes, clock: clock, push: Self.push(on: tuft, by: passers)) }
        }
        switch place {
        case .backlogFields: paintSmoke(with: &brush, clock: clock)
        case .legacyWoods, .dependencySwamp: paintFireflies(with: &brush, clock: clock)
        case .productionCave: paintTorches(with: &brush, clock: clock)
        }
    }

    private func paint(_ blade: Blade, with strokes: inout Brush.Strokes, clock: Double, push: Double) {
        let wind = sin(clock * 1.4 + blade.x * 0.11) * 0.35 + sin(clock * 2.9 + blade.x * 0.31) * 0.15
        let bend = wind + push
        let code = UInt8(ascii: bend > 0.28 ? "/" : (bend < -0.28 ? "\\" : "|"))
        for step in 0..<blade.height {
            let height = Double(step)
            strokes.put(code, x: blade.x + bend * height * (0.6 + height * 0.12), y: blade.y, up: height * 1.5, size: 0.8, strokes.gray(blade.shade * (0.7 + 0.12 * height)))
        }
    }

    private static func push(on blade: Blade, by passers: [Position]) -> Double {
        for passer in passers where abs(passer.x - blade.x) < 7 && abs(passer.y - blade.y) < 2.2 {
            let distance = passer.x - blade.x
            return (distance > 0 ? -1.3 : 1.3) * (1 - abs(distance) / 7)
        }
        return 0
    }

    /// Slow patches of light on dark water.
    private func paintWater(of pool: Pool, with brush: inout Brush, clock: Double) {
        let tint = place == .productionCave ? Ink(0xF2701D) : Ink(0xBFD4E6)
        brush.letters { strokes in
            for line in 0..<9 {
                let depth = (Double(line) + 0.5) / 9 * 2 - 1
                let reach = (1 - depth * depth).squareRoot() * (pool.halfWidth - 1.5)
                for across in stride(from: -reach, through: reach, by: 1.05) {
                    let wave = sin(across * 0.55 + clock * 0.9 + Double(line) * 1.9) + sin(across * 0.23 - clock * 0.6 + Double(line))
                    guard wave > 1.05 else { continue }
                    let code = UInt8(ascii: wave > 1.6 ? "0" : "o")
                    strokes.put(code, x: pool.middle.x + across, y: pool.middle.y + depth * pool.halfWidth / 2, size: 0.7, strokes.tone.tint(tint, (wave - 0.9) * 0.6))
                }
            }
        }
    }

    private func paintSmoke(with brush: inout Brush, clock: Double) {
        brush.letters { strokes in
            for puff in 0..<9 {
                let age = (clock * 0.22 + Double(puff) / 9).truncatingRemainder(dividingBy: 1)
                strokes.put(
                    UInt8(ascii: age < 0.5 ? "o" : "."), x: 22 + age * 8 + sin(clock + Double(puff) * 2) * age * 1.6, y: 5.4 - age * 5,
                    size: 0.8 + age * 0.5, strokes.gray(0.5 * (1 - age))
                )
            }
        }
    }

    private func paintFireflies(with brush: inout Brush, clock: Double) {
        brush.letters { strokes in
            for index in 0..<16 {
                let phase = Double(index) * 2.4
                let brightness = sin(clock * 1.7 + phase)
                guard brightness > 0 else { continue }
                strokes.put(
                    UInt8(ascii: "*"), x: 8 + Double((index * 41) % 134) + sin(clock * 0.6 + phase) * 4, y: 14 + Double((index * 7) % 28) + cos(clock * 0.5 + phase) * 1.5,
                    up: 5, size: 0.6, strokes.tone.tint(Ink(0xFFD23F), brightness * 0.7)
                )
            }
        }
    }

    private static let torches = [20.0, 58, 92, 130]

    private func paintTorches(with brush: inout Brush, clock: Double) {
        for (number, x) in Self.torches.enumerated() {
            let flicker = 0.75 + 0.25 * sin(clock * 9 + Double(number) * 2) * sin(clock * 5.3)
            brush.glow(x: x, y: 9, up: 3, radius: 20, brush.tone.ember, 0.3 * flicker)
            brush.letters { strokes in
                for spark in 0..<12 {
                    let age = (clock * 1.5 + Double(spark) / 12 + Double(number) * 0.3).truncatingRemainder(dividingBy: 1)
                    let color = age < 0.45 ? strokes.tone.fire : strokes.tone.ember
                    strokes.put(
                        UInt8(ascii: age < 0.4 ? "#" : (age < 0.75 ? "*" : "^")), x: x + sin(clock * 6 + Double(spark) * 2.2) * (0.4 + age * 1.3),
                        y: 9, up: age * 6, size: 0.9 - age * 0.3, color
                    )
                }
                strokes.put(UInt8(ascii: "H"), x: x, y: 9.6, size: 1, strokes.gray(0.5))
            }
        }
    }

    // MARK: Painted once

    /// Slabs of text that nobody reads anymore.
    private static func paintGround(of place: Place, with brush: inout Brush, _ dice: inout Dice) {
        let words = [
            "TODO fix this later", "// do not touch", "works on my machine", "FIXME FIXME FIXME", "if (true) return true",
            "temporary since 2014", "git commit -m wip", "undefined undefined", "sleep(1000) // why",
        ]
        brush.letters { strokes in
            for row in 0..<9 {
                for column in -1..<9 where Int.random(in: 0..<10, using: &dice) < 7 {
                    let left = Double(column) * 18 + (row % 2 == 0 ? 0 : 9) + .random(in: -1...1, using: &dice)
                    let top = Self.horizon + 1.6 + Double(row) * 3.7
                    let shade = Double.random(in: 0.07...0.13, using: &dice)
                    let word = Array(words.randomElement(using: &dice)!.utf8)
                    for line in 0..<4 {
                        for index in 0..<22 {
                            let code = word[(index + line * 7) % word.count]
                            guard code != Brush.space else { continue }
                            // Every line slants a little, like flagstones do.
                            let x = left + Double(index) * 0.72 - Double(line) * 0.7
                            strokes.put(code, x: x, y: top + Double(line) * 0.72 - Double(index) * 0.018, size: 0.72, strokes.gray(shade))
                        }
                    }
                }
            }
        }
    }

    private static func paintShore(of pool: Pool, with brush: inout Brush) {
        let middle = pool.middle
        brush.fillOval(x: middle.x, y: middle.y, up: 0, halfWidth: pool.halfWidth, halfHeight: pool.halfWidth)
        brush.letters { strokes in
            for step in 0..<Int(pool.halfWidth * 5) {
                let angle = Double(step) / (pool.halfWidth * 5) * 2 * .pi
                let reach = pool.halfWidth * (1 + 0.03 * sin(angle * 7))
                strokes.put(UInt8(ascii: step % 3 == 0 ? "o" : "."), x: middle.x + cos(angle) * reach, y: middle.y + sin(angle) * reach / 2, size: 0.8, strokes.gray(0.36))
            }
        }
    }

    private static func paintFarGrass(with brush: inout Brush, _ dice: inout Dice) {
        brush.letters { strokes in
            for _ in 0..<2600 {
                let y = Double.random(in: 0.5...Self.horizon, using: &dice)
                let code = [UInt8(ascii: "|"), UInt8(ascii: "/"), UInt8(ascii: "\\"), UInt8(ascii: "|")].randomElement(using: &dice)!
                strokes.put(code, x: .random(in: 0...150, using: &dice), y: y, size: 0.8, strokes.gray(.random(in: 0.05...0.17, using: &dice)))
            }
        }
    }

    private struct Tree {
        let x: Double
        let halfWidth: Double
        let leaf: Ink
    }

    private static func trees(in place: Place) -> [Tree] {
        let green = Ink(0x3E8A6A), red = Ink(0x9A3A4E), violet = Ink(0x6E5A96)
        switch place {
        case .backlogFields: return [(62, 8, green), (76, 6, red), (126, 9, green), (143, 7, green)].map(Tree.init)
        case .legacyWoods:
            return [
                (8, 10, green), (26, 8, green), (42, 9, red), (60, 10, green), (79, 8, green), (95, 10, red), (113, 8, green), (128, 9, green), (144, 9, red),
            ].map(Tree.init)
        case .dependencySwamp: return [(12, 8, violet), (48, 7, green), (92, 8, violet), (138, 9, violet)].map(Tree.init)
        case .productionCave: return []
        }
    }

    private static func paint(_ tree: Tree, with brush: inout Brush, _ dice: inout Dice) {
        let foot = horizon
        brush.letters { strokes in
            for row in 0..<9 {
                for across in -1...1 {
                    strokes.put(UInt8(ascii: "|"), x: tree.x + Double(across) * 0.8, y: foot, up: Double(row) * 1.2, size: 0.8, strokes.gray(0.36))
                }
            }
        }
        brush.fillOval(x: tree.x, y: foot, up: 15, halfWidth: tree.halfWidth, halfHeight: 8)
        brush.letters { strokes in
            for row in -7...7 {
                let height = Double(row) / 7.5
                let reach = (1 - height * height).squareRoot() * tree.halfWidth
                for across in stride(from: -reach, through: reach, by: 0.95) {
                    let light = 0.3 + 0.22 * height - 0.12 * across / tree.halfWidth
                    guard Int.random(in: 0..<7, using: &dice) > 0 else { continue }
                    strokes.put(Array("&%8@".utf8).randomElement(using: &dice)!, x: tree.x + across, y: foot, up: 15 + height * 8, size: 0.8, strokes.tone.tint(tree.leaf, light * 1.7))
                }
            }
        }
    }

    /// Home, seen from outside.
    private static func paintBlobhaus(with brush: inout Brush) {
        let house = [
            "                 _[]_    ",
            "      .---------'    '-. ",
            "     /     BLOBHAUS     \\",
            "    /____________________\\",
            "     |  .--.  ____  .--. |",
            "     |  |++| |    | |++| |",
            "     |  '--' |   o| '--' |",
            "     |_______|____|______|",
        ]
        let left = 1.0, top = 5.0
        brush.fill([
            Position(x: left + 5, y: top + 1), Position(x: left + 24, y: top + 1), Position(x: left + 26, y: top + 3.5),
            Position(x: left + 25, y: top + 7.5), Position(x: left + 5, y: top + 7.5), Position(x: left + 4, y: top + 3.5),
        ])
        for (row, line) in house.enumerated() {
            brush.write(line, left: left, y: top + Double(row), brush.tone.gray(0.8))
        }
        for window in [10.5, 21.5] {
            brush.write("++", x: left + window, y: top + 5, brush.tone.fire)
            brush.glow(x: left + window, y: top + 5, radius: 8, brush.tone.fire, 0.16)
        }
    }

    private static func paintCaveWall(with brush: inout Brush, _ dice: inout Dice) {
        brush.letters { strokes in
            for column in 0..<190 {
                let x = Double(column) * 0.8
                let length = 5 + 2.5 * sin(x * 0.21) + 2 * sin(x * 0.53) + .random(in: -0.8...0.8, using: &dice)
                for row in stride(from: 0.3, to: max(1, length), by: 0.8) {
                    strokes.put(Array("#8%&B".utf8).randomElement(using: &dice)!, x: x, y: row, size: 0.8, strokes.gray(0.1 + 0.03 * row))
                }
                strokes.put(UInt8(ascii: "V"), x: x, y: max(1, length), size: 0.8, strokes.gray(0.42))
                strokes.put(UInt8(ascii: "_"), x: x, y: horizon, size: 0.9, strokes.gray(0.35))
            }
        }
    }
}
