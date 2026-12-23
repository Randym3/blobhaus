import Foundation

/// One outside screen. What never moves is painted once and reused. Water, leaves, and lights move on top of it.
struct PlaceArt: Sendable {
    private static let horizon = 10

    let place: Place
    let lighting: Lighting
    let backdrop: AsciiCanvas
    private let colors: PlaceColors
    private let trees: [Tree]
    private let water: [Pool]

    private struct Tree: Sendable {
        let foot: Cell
        let halfWidth: Double
        let height: Int
    }

    private struct Pool: Sendable {
        let middle: Cell
        let halfWidth: Double
        let halfHeight: Double

        func contains(column: Int, row: Int) -> Bool {
            let across = Double(column - middle.column) / halfWidth, down = Double(row - middle.row) / halfHeight
            return across * across + down * down <= 1
        }
    }

    static func of(_ place: Place, _ lighting: Lighting) -> PlaceArt { all[place.rawValue + lighting.rawValue]! }

    private static let all: [String: PlaceArt] = {
        var all: [String: PlaceArt] = [:]
        for place in Place.allCases {
            for lighting in [Lighting.night, .day] { all[place.rawValue + lighting.rawValue] = PlaceArt(place, lighting) }
        }
        return all
    }()

    private init(_ place: Place, _ lighting: Lighting) {
        self.place = place
        self.lighting = lighting
        colors = .of(place, lighting)
        trees = Self.trees(in: place)
        water = Self.water(in: place)
        var canvas = AsciiCanvas(columns: FloorPlan.columns, rows: FloorPlan.rows, background: colors.ground)
        Self.paintSky(on: &canvas, colors, place: place)
        Self.paintGround(on: &canvas, colors, seed: UInt64(place.rawValue.count))
        switch place {
        case .backlogFields: Self.paintBlobhaus(on: &canvas, .of(lighting))
        case .legacyWoods, .dependencySwamp: break
        case .productionCave: Self.paintCave(on: &canvas, colors)
        }
        for tree in trees { Self.paintTrunk(of: tree, on: &canvas, colors) }
        backdrop = canvas
    }

    // MARK: Moving parts

    func paintMovingParts(on canvas: inout AsciiCanvas, clock: Double) {
        for pool in water { paint(pool, on: &canvas, clock: clock) }
        for tree in trees { paintLeaves(of: tree, on: &canvas, clock: clock) }
        switch place {
        case .backlogFields: paintSmoke(on: &canvas, clock: clock)
        case .legacyWoods: paintFireflies(on: &canvas, clock: clock, count: 14)
        case .dependencySwamp: paintBubbles(on: &canvas, clock: clock)
        case .productionCave: paintTorchesAndServers(on: &canvas, clock: clock)
        }
    }

    private func paint(_ pool: Pool, on canvas: inout AsciiCanvas, clock: Double) {
        let rows = Int(pool.halfHeight.rounded(.up)), reach = Int(pool.halfWidth.rounded(.up))
        for row in (pool.middle.row - rows)...(pool.middle.row + rows) {
            for column in (pool.middle.column - reach)...(pool.middle.column + reach) where pool.contains(column: column, row: row) {
                let isShore = !pool.contains(column: column - 1, row: row) || !pool.contains(column: column + 1, row: row)
                    || !pool.contains(column: column, row: row - 1)
                let wave = sin(Double(column) * 0.35 + Double(row) * 1.7 + clock * 1.6) + sin(Double(column) * 0.13 - clock * 0.9)
                let character: Character = isShore ? "~" : (wave > 1.1 ? "~" : (wave > 0.7 ? "-" : " "))
                let depth = colors.water.mixed(with: colors.foam, isShore ? 0.3 : max(0, wave) * 0.1)
                canvas.put(character, colors.foam.mixed(with: colors.water, wave > 1.1 ? 0.1 : 0.45), on: depth, column: column, row: row)
            }
        }
    }

    /// The crown leans with the wind, one column at most.
    private func paintLeaves(of tree: Tree, on canvas: inout AsciiCanvas, clock: Double) {
        let wind = sin(clock * 0.9 + Double(tree.foot.column) * 0.08)
        let lean = wind > 0.45 ? 1 : (wind < -0.45 ? -1 : 0)
        let crown = Ball(color: colors.leaf, halfWidth: tree.halfWidth, height: tree.height)
        crown.paint(on: &canvas, column: tree.foot.column + lean, bottomRow: tree.foot.row - 2)
    }

    private func paintSmoke(on canvas: inout AsciiCanvas, clock: Double) {
        for puff in 0..<4 {
            let age = (clock * 0.35 + Double(puff) / 4).truncatingRemainder(dividingBy: 1)
            let column = 21 + Int(age * 9 + sin(clock + Double(puff)))
            canvas.recolor(column: column, row: 3 - Int(age * 3)) { glyph in
                glyph.character = age < 0.4 ? "o" : "."
                glyph.color = Ink.white.mixed(with: glyph.background, 0.3 + age * 0.6)
            }
        }
    }

    private func paintFireflies(on canvas: inout AsciiCanvas, clock: Double, count: Int) {
        for index in 0..<count {
            let phase = Double(index) * 2.4
            let brightness = sin(clock * 1.7 + phase)
            guard brightness > 0 else { continue }
            let column = 8 + (index * 41) % 134 + Int(sin(clock * 0.6 + phase) * 4)
            let row = 12 + (index * 7) % 30 + Int(cos(clock * 0.5 + phase) * 1.5)
            canvas.recolor(column: column, row: row) { glyph in
                glyph.character = "*"
                glyph.color = glyph.background.mixed(with: colors.lamp, brightness)
            }
        }
    }

    private func paintBubbles(on canvas: inout AsciiCanvas, clock: Double) {
        for (number, pool) in water.enumerated() {
            for bubble in 0..<3 {
                let age = (clock * 0.5 + Double(bubble) * 0.37 + Double(number) * 0.19).truncatingRemainder(dividingBy: 1)
                let column = pool.middle.column + Int(pool.halfWidth * 0.6 * sin(Double(bubble * 5 + number * 3)))
                let character: Character = age < 0.4 ? "." : (age < 0.8 ? "o" : "*")
                canvas.put(character, colors.foam, column: column, row: pool.middle.row - Int(age * 1.5))
            }
        }
        paintFireflies(on: &canvas, clock: clock, count: 6)
    }

    private func paintTorchesAndServers(on canvas: inout AsciiCanvas, clock: Double) {
        for (number, column) in Self.torches.enumerated() {
            let flicker = 0.75 + 0.25 * sin(clock * 9 + Double(number) * 2) * sin(clock * 5.3)
            canvas.shine(colors.lamp, strength: 0.4 * flicker * (lighting == .night ? 1 : 0.4), column: column, row: 8, radius: 20)
            let isTall = Int(clock * 8 + Double(number)) % 2 == 0
            canvas.write(isTall ? "(" : ")", Ink(0xFFE9A8), column: column, row: 6)
            canvas.write("(#)", Ink(0xFFD479), on: colors.lamp, column: column - 1, row: 7)
        }
        for (number, left) in Self.servers.enumerated() {
            for row in 0..<4 {
                for light in 0..<4 {
                    let isOn = Int(clock * 3 + Double(number * 7 + row * 5 + light * 3)) % 4 != 0
                    let isFailing = (number + row + light) % 7 == 0
                    let color = isFailing ? Ink(0xFF4D5E) : Ink(0x5CF2A0)
                    canvas.put("o", isOn ? color : color.dimmed(to: 0.35), column: left + 8 + light, row: 5 + row)
                }
            }
        }
    }

    // MARK: Painted once

    private static let torches = [30, 74, 118]
    private static let servers = [42, 57, 86, 101]

    private static func trees(in place: Place) -> [Tree] {
        switch place {
        case .backlogFields:
            return [(58, 12, 8.0, 6), (74, 11, 6.0, 5), (128, 12, 9.0, 7), (143, 11, 7.0, 6)].map(tree)
        case .legacyWoods:
            return [
                (8, 11, 10.0, 8), (26, 12, 8.0, 7), (41, 11, 9.0, 8), (60, 12, 10.0, 8), (79, 11, 8.0, 7),
                (95, 12, 10.0, 8), (113, 11, 8.0, 7), (128, 12, 9.0, 8), (144, 11, 9.0, 8),
            ].map(tree)
        case .dependencySwamp:
            return [(12, 11, 8.0, 5), (48, 11, 7.0, 4), (92, 11, 8.0, 5), (138, 11, 9.0, 5)].map(tree)
        case .productionCave:
            return []
        }
    }

    private static func tree(column: Int, row: Int, halfWidth: Double, height: Int) -> Tree {
        Tree(foot: Cell(column: column, row: row), halfWidth: halfWidth, height: height)
    }

    /// Water is shallow, so nobody gets stuck in it.
    private static func water(in place: Place) -> [Pool] {
        switch place {
        case .backlogFields: return [Pool(middle: Cell(column: 101, row: 13), halfWidth: 17, halfHeight: 2.6)]
        case .legacyWoods: return [Pool(middle: Cell(column: 120, row: 40), halfWidth: 14, halfHeight: 2.6)]
        case .dependencySwamp:
            return [
                Pool(middle: Cell(column: 30, row: 13), halfWidth: 16, halfHeight: 2.6), Pool(middle: Cell(column: 70, row: 14), halfWidth: 18, halfHeight: 3.2),
                Pool(middle: Cell(column: 115, row: 13), halfWidth: 17, halfHeight: 2.6), Pool(middle: Cell(column: 40, row: 39), halfWidth: 21, halfHeight: 3.6),
                Pool(middle: Cell(column: 112, row: 37), halfWidth: 24, halfHeight: 4.2),
            ]
        case .productionCave:
            return [
                Pool(middle: Cell(column: 24, row: 43), halfWidth: 20, halfHeight: 1.7), Pool(middle: Cell(column: 110, row: 43), halfWidth: 28, halfHeight: 1.8),
            ]
        }
    }

    private static func paintSky(on canvas: inout AsciiCanvas, _ colors: PlaceColors, place: Place) {
        var dice = Dice(seed: 7)
        for row in 0...horizon {
            let fill = colors.skyTop.mixed(with: colors.skyBottom, Double(row) / Double(horizon))
            for column in 0..<canvas.columns {
                let hill = 6.5 + 2 * sin(Double(column) * 0.07) + 1.2 * sin(Double(column) * 0.19 + 1)
                let isStar = Int.random(in: 0..<60, using: &dice) == 0
                if Double(row) > hill {
                    canvas.put((column + row * 3) % 7 == 0 ? "^" : " ", colors.hill.mixed(with: .white, 0.15), on: colors.hill, column: column, row: row)
                } else {
                    canvas.put(isStar && place != .productionCave ? "." : " ", colors.foam, on: fill, column: column, row: row)
                }
            }
        }
    }

    private static func paintGround(on canvas: inout AsciiCanvas, _ colors: PlaceColors, seed: UInt64) {
        var dice = Dice(seed: seed)
        for row in (horizon + 1)..<canvas.rows {
            for column in 0..<canvas.columns {
                let isTile = (column / 12 + row / 4) % 2 == 0
                canvas.put(" ", colors.mark, on: isTile ? colors.groundTile : colors.ground, column: column, row: row)
            }
        }
        for _ in 0..<150 {
            let column = Int.random(in: 1..<(canvas.columns - 4), using: &dice), row = Int.random(in: (horizon + 1)..<(canvas.rows - 1), using: &dice)
            let isFlower = Int.random(in: 0..<6, using: &dice) == 0
            let tuft = [",", "'", "\"", ",,", "\\|/", ".:"].randomElement(using: &dice)!
            canvas.write(isFlower ? "*" : tuft, isFlower ? colors.flower : colors.mark, column: column, row: row)
        }
        canvas.darken(to: 0.8, columns: 0...(canvas.columns - 1), row: horizon + 1)
    }

    private static func paintTrunk(of tree: Tree, on canvas: inout AsciiCanvas, _ colors: PlaceColors) {
        for row in (tree.foot.row - 2)...tree.foot.row {
            canvas.write(row == tree.foot.row ? "/|||\\" : " ||| ".trimmingCharacters(in: .whitespaces), colors.trunk.mixed(with: .white, 0.25), on: colors.trunk, column: tree.foot.column - (row == tree.foot.row ? 2 : 1), row: row)
        }
        canvas.darken(to: 0.7, columns: (tree.foot.column - 5)...(tree.foot.column + 5), row: tree.foot.row + 1)
    }

    /// Home, seen from outside.
    private static func paintBlobhaus(on canvas: inout AsciiCanvas, _ palette: Palette) {
        let house = Drawing(#"""
                 _[]_
           .-----'  '--------.
          /  BLOBHAUS         \
         /_____________________\
          |  .--.   ____   .--. |
          |  |++|  |    |  |++| |
          |  '--'  |   o|  '--' |
          |________|____|_______|
        """#, paint: """
                 tttt
           tttttttttttttttttt
          tttssssssssttttttttttt
         ttttttttttttttttttttttt
          wwwyyyywwwddddwwwyyyyww
          wwwyyyywwddddddwwyyyyww
          wwwyyyywwddddddwwyyyyww
          wwwwwwwwwddddddwwwwwwww
        """, base: .init(ink: palette.trim, fill: palette.trimFill), colors: [
            "t": .init(ink: palette.sign, fill: Ink(0x7A2A5E)), "s": .init(ink: palette.star, fill: Ink(0x7A2A5E)),
            "w": .init(ink: palette.woodDark, fill: palette.woodFill), "y": .init(ink: Ink(0x8A5236), fill: Ink(0xFFE08A)),
            "d": .init(ink: palette.wood, fill: palette.woodDarkFill),
        ])
        canvas.stamp(house, column: 3, row: 4)
        canvas.shine(Ink(0xFFC46B), strength: 0.45 * palette.glow, column: 15, row: 12, radius: 26)
    }

    private static func paintCave(on canvas: inout AsciiCanvas, _ colors: PlaceColors) {
        for column in 0..<canvas.columns {
            let length = 1 + Int((sin(Double(column) * 0.5) + sin(Double(column) * 0.21) + 2) * 0.9)
            for row in 0..<length {
                canvas.put(row == length - 1 ? "V" : "#", colors.trunk.mixed(with: .white, 0.15), on: colors.trunk, column: column, row: row)
            }
        }
        let metal = Ink(0x39415C)
        for left in servers {
            for row in 0..<7 {
                canvas.write(row == 0 ? ".-----------." : "| =====     |", Ink(0x8C97B8), on: metal.mixed(with: .black, Double(row) * 0.06), column: left, row: 4 + row)
            }
        }
        for column in torches { canvas.write("|", colors.trunk.mixed(with: .white, 0.3), column: column, row: 9) }
    }
}
