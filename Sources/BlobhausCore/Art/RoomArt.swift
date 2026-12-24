import Foundation

/// The empty office: walls, floor, and all the furniture. Painted once.
struct RoomArt {
    static func of(_ lighting: Lighting) -> Picture { lighting == .night ? night : day }

    private static let night = painted(.night), day = painted(.day)

    private static func painted(_ lighting: Lighting) -> Picture {
        var brush = Brush(columns: Double(FloorPlan.columns), rows: Double(FloorPlan.rows), tone: .of(lighting))
        brush.colorfulness = Calm.places
        RoomArt(palette: .of(lighting), isNight: lighting == .night).paint(with: &brush)
        return brush.picture
    }

    private let palette: Palette
    private let isNight: Bool

    /// Where the back wall meets the floor.
    private let floorTop = 9.8
    private let width = Double(FloorPlan.columns), depth = Double(FloorPlan.rows)
    private let partition = Double(FloorPlan.meetingRoomLeftWall), frontWall = Double(FloorPlan.meetingRoomFrontWall)

    private func paint(with brush: inout Brush) {
        var dice = Dice(seed: 7)
        paintFloor(with: &brush, &dice)
        paintBackWall(with: &brush, &dice)
        paintWindow(with: &brush)
        paintSign(with: &brush)
        paintBookshelf(with: &brush, &dice)
        paintWhiteboard(with: &brush)
        paintRug(with: &brush)
        paintPartition(with: &brush)
        paintLampLight(with: &brush)
        paintFrame(with: &brush)
        let furniture = FurnitureArt(palette: palette)
        furniture.paintShadows(with: &brush)
        for piece in furniture.standing.sorted(by: { $0.baseRow < $1.baseRow }) { piece.paint(&brush) }
    }

    // MARK: Floor and walls

    private func paintFloor(with brush: inout Brush, _ dice: inout Dice) {
        let floor = palette.floor
        brush.box(left: 0, top: floorTop, right: width, bottom: depth, .down(floor.shaded(0.22), floor.lit(isNight ? 0.03 : 0.12)))
        // Planks, no two alike.
        for row in 0..<13 {
            let top = floorTop + Double(row) * 2.8
            var left = -Double.random(in: 0...16, using: &dice)
            while left < width {
                let right = left + Double.random(in: 16...26, using: &dice), shade = Double.random(in: 0...0.16, using: &dice)
                brush.box(left: left, top: top, right: right, bottom: top + 2.8, .flat(Bool.random(using: &dice) ? floor.shaded(1) : floor.lit(1), shade * 0.35))
                brush.line([(right, top), (right, top + 2.8)], width: 0.16, floor.shaded(0.55), opacity: 0.7)
                left = right
            }
            brush.line([(0, top), (width, top)], width: 0.18, floor.shaded(0.55), opacity: 0.7)
            brush.line([(0, top + 0.12), (width, top + 0.12)], width: 0.1, floor.lit(0.4), opacity: 0.35)
        }
        // The floor used to be all dots. A few are still there.
        brush.letters { strokes in
            for row in stride(from: 11.0, to: depth - 2, by: 2.8) {
                for column in stride(from: Int(row) % 2 == 0 ? 5.0 : 14, to: width, by: 18) { strokes.put(UInt8(ascii: "."), x: column, y: row, palette.quiet, opacity: 0.6) }
            }
        }
    }

    private func paintBackWall(with brush: inout Brush, _ dice: inout Dice) {
        let wall = palette.wall
        brush.box(left: 0, top: 0, right: width, bottom: floorTop, .down(wall.shaded(0.35), wall))
        for row in 0..<7 {
            for column in 0..<20 where Int.random(in: 0..<10, using: &dice) < 4 {
                let left = Double(column) * 8 + (row % 2 == 0 ? 0 : 4), top = 0.6 + Double(row) * 1.25
                brush.box(left: left + 0.2, top: top + 0.1, right: left + 7.8, bottom: top + 1.15, .down(wall.lit(0.07), wall.shaded(0.12)), opacity: 0.8)
                brush.line([(left + 0.2, top + 0.12), (left + 7.8, top + 0.12)], width: 0.12, wall.lit(0.35), opacity: 0.4)
            }
        }
        // A skirting board, and the shadow of the wall on the floor.
        brush.box(left: 0, top: floorTop, right: width, bottom: floorTop + 2.6, .down([.init(brush.tone.shadow, 0.5), .init(brush.tone.shadow, 0, at: 1)]))
        brush.box(left: 0, top: floorTop - 0.9, right: width, bottom: floorTop, .down(palette.trim.lit(0.15), palette.trim.shaded(0.35)))
    }

    /// A thing that hangs on the wall: a shadow, a frame, and what is inside.
    private func paintFrame(left: Double, top: Double, right: Double, bottom: Double, _ color: Ink, inside: Paint, with brush: inout Brush) {
        brush.box(left: left + 0.7, top: top + 0.5, right: right + 0.9, bottom: bottom + 0.6, .flat(brush.tone.shadow, isNight ? 0.4 : 0.2))
        brush.box(left: left, top: top, right: right, bottom: bottom, .solid(color))
        brush.box(left: left + 0.6, top: top + 0.3, right: right - 0.6, bottom: bottom - 0.3, inside)
    }

    private func paintWindow(with brush: inout Brush) {
        let left = 3.0, right = 22.0, top = 1.6, bottom = 7.8
        paintFrame(left: left, top: top, right: right, bottom: bottom, palette.trim.lit(0.1), inside: .down(isNight ? Ink(0x0B1236) : Ink(0x86C4F0), isNight ? Ink(0x4A5FA8) : Ink(0xE8F4F6)), with: &brush)
        if isNight {
            brush.letters { strokes in
                for (code, x, y) in [("*", 6.2, 3), (".", 9.4, 4.2), ("+", 7.6, 5.3), (".", 5, 6.4), ("*", 11, 2.6), (".", 13.6, 5.6)] as [(String, Double, Double)] { strokes.put(code.utf8.first!, x: x, y: y, size: 0.9, .white, opacity: 0.8) }
            }
        }
        let light = isNight ? Ink(0xEDF2FF) : Ink(0xFFE08A)
        brush.glow(x: 17, y: 3.7, radius: 7, light, 0.6)
        brush.shape(ovalPoints(x: 17, y: 3.7, halfWidth: 2, halfHeight: 1), isSmooth: true, .round(light))
        brush.shape([(3.6, 7.5), (3.6, 6.6), (7, 6), (11, 6.7), (15.5, 5.9), (21.4, 6.7), (21.4, 7.5)], .flat(isNight ? Ink(0x18244E) : Ink(0x7DB08C)))
        brush.lines([[Position(x: 12.5, y: top + 0.3), Position(x: 12.5, y: bottom - 0.3)], [Position(x: left + 0.6, y: 4.7), Position(x: right - 0.6, y: 4.7)]], width: 0.6, palette.trim.lit(0.1))
        brush.shape([(4.5, 4.5), (8, 1.9), (9.6, 1.9), (6, 4.5)], .flat(.white, 0.1))
        brush.box(left: left - 0.8, top: bottom - 0.1, right: right + 0.8, bottom: bottom + 0.5, .solid(palette.trim.lit(0.25)))
        // Moonlight on the floor.
        brush.shape([(5, floorTop + 0.2), (20, floorTop + 0.2), (30, 17), (12, 17)], .down([.init(light, isNight ? 0.16 : 0.45), .init(light, 0, at: 1)]))
    }

    /// The name in neon.
    private func paintSign(with brush: inout Brush) {
        let glow = isNight ? Ink(0xFF8AB8) : Ink(0xD8487E), middle = 45.5
        paintFrame(left: 25.5, top: 2, right: 65.5, bottom: 7.4, palette.metal.shaded(0.45), inside: .down(Ink(0x171A26), Ink(0x242A3C)), with: &brush)
        brush.glow(x: middle, y: 4.7, radius: 26, squash: 0.4, glow, isNight ? 0.55 : 0.9)
        brush.write("BLOBHAUS", x: middle + 0.22, y: 4.85, size: 4.4, glow.shaded(0.6))
        brush.write("BLOBHAUS", x: middle, y: 4.7, size: 4.4, glow.lit(isNight ? 0.45 : 0.35))
        for x in [27.2, 63.8] {
            for y in [2.9, 6.5] { brush.shape(ovalPoints(x: x, y: y, halfWidth: 0.4, halfHeight: 0.2), isSmooth: true, .round(palette.metal)) }
        }
    }

    private func paintBookshelf(with brush: inout Brush, _ dice: inout Dice) {
        let left = Double(FloorPlan.bookshelf.column), right = left + 32, top = 0.8, bottom = 10.4, wood = palette.wood
        brush.shadow(x: (left + right) / 2 + 2, y: bottom, halfWidth: 17)
        brush.box(left: left + 0.8, top: top + 0.6, right: right + 1.4, bottom: bottom, .flat(brush.tone.shadow, 0.35))
        brush.box(left: left, top: top, right: right, bottom: bottom, .solid(wood))
        let spines = [Ink(0x5B6C9C), Ink(0x8A5668), Ink(0x5E8A7C), Ink(0xA88A5A), Ink(0x6E6488), Ink(0x8D97B0)].map { isNight ? $0 : $0.lit(0.15) }
        for shelf in 0..<3 {
            let foot = 3.7 + Double(shelf) * 3
            brush.box(left: left + 0.7, top: foot - 2.5, right: right - 0.7, bottom: foot, .down(wood.shaded(0.75), wood.shaded(0.55)))
            var x = left + 1.2
            while x < right - 2.6 {
                if Int.random(in: 0..<9, using: &dice) == 0 {
                    paintKnickknack(shelf, x: x + 1.6, foot: foot, with: &brush)
                    x += 3.6
                    continue
                }
                let thick = Double.random(in: 0.8...1.5, using: &dice), tall = Double.random(in: 1.5...2.2, using: &dice), color = spines.randomElement(using: &dice)!
                brush.box(left: x, top: foot - tall, right: x + thick, bottom: foot, .across([.init(color.lit(0.25)), .init(color, at: 0.4), .init(color.shaded(0.45), at: 1)]))
                brush.line([(x + 0.15, foot - tall * 0.72), (x + thick - 0.15, foot - tall * 0.72)], width: 0.18, .white, opacity: 0.35)
                x += thick + 0.1
            }
            brush.box(left: left + 0.4, top: foot, right: right - 0.4, bottom: foot + 0.45, .down(wood.lit(0.25), wood.shaded(0.2)))
        }
    }

    private func paintKnickknack(_ kind: Int, x: Double, foot: Double, with brush: inout Brush) {
        brush.figure(at: Position(x: x, y: foot)) { figure in
            switch kind {
            case 0: figure.shape([(-1.2, 0), (1.2, 0), (0.7, 2.8), (-0.7, 2.8)], .solid(palette.alarm), weight: 0.2)
            case 1: figure.oval(0, 1.5, 1.4, 1.4, .round(Ink(0x5CBEFF)), weight: 0.2)
            default:
                figure.oval(0, 2.4, 1.3, 1, .round(palette.leaf), weight: 0.2)
                figure.box(-0.8, 0, 0.8, 1.5, .solid(palette.metal), weight: 0.2)
            }
        }
    }

    private func paintWhiteboard(with brush: inout Brush) {
        paintFrame(left: 113, top: 1.6, right: 141, bottom: 7.8, palette.metal, inside: .down(Ink(0xF2F4F8), Ink(0xC6CCDA)), with: &brush)
        let ink = Ink(0x2E3650), red = Ink(0xD8483A)
        for (row, text) in ["TODO", "[x] blobs", "[ ] bugs"].enumerated() { brush.write(text, left: 115.5, y: 3 + Double(row) * 1.45, size: row == 0 ? 1.2 : 1, row == 2 ? red : ink) }
        // Somebody drew boxes and arrows. It explains everything.
        brush.line([(128, 3), (131.4, 3), (131.4, 4.6), (128, 4.6)], isClosed: true, width: 0.3, Ink(0x3A6FC8))
        brush.line([(131.8, 3.8), (134.6, 3.8)], width: 0.3, ink)
        brush.line([(133.8, 3.4), (134.7, 3.8), (133.8, 4.2)], width: 0.3, ink)
        brush.line([(137, 2.8), (139, 4.6), (135, 4.6)], isClosed: true, width: 0.3, Ink(0x3A9A62))
        brush.line([(128, 6), (130, 5.7), (132, 6.2), (134, 5.7), (136, 6.2), (138, 5.8)], isSmooth: true, width: 0.3, red)
        brush.box(left: 121, top: 7.7, right: 133, bottom: 8.15, .solid(palette.metal.lit(0.2)))
        for (x, color) in [(123.0, red), (126, Ink(0x3A6FC8))] { brush.line([(x, 7.6), (x + 2, 7.6)], width: 0.45, color) }
    }

    private func paintRug(with brush: inout Brush) {
        let cloth = palette.cloth, x = 47.5, y = 40.6
        func ring(_ reach: Double, down: Double = 0) -> [(Double, Double)] { ovalPoints(x: x, y: y + down, halfWidth: 25 * reach, halfHeight: 2.9 * reach) }
        brush.shape(ring(1.02, down: 0.35), isSmooth: true, .flat(brush.tone.shadow, 0.4))
        for (reach, share) in [(1.0, 0.15), (0.92, 0.45), (0.86, 0.1), (0.5, 0.38), (0.43, 0.05)] { brush.shape(ring(reach), isSmooth: true, .down(cloth.shaded(share + 0.12), cloth.shaded(share))) }
        brush.letters { strokes in
            for step in 0..<26 {
                let angle = Double(step) / 26 * 2 * .pi, code = Array("<>".utf8)[step % 2]
                strokes.put(code, x: x + cos(angle) * 17.4, y: y + sin(angle) * 2, size: 1, cloth.lit(0.5), opacity: 0.7)
            }
        }
    }

    /// The walls of the meeting room. You look over them from above, so their tops are light.
    private func paintPartition(with brush: inout Brush) {
        let wall = palette.wall, top = palette.trim, door = FloorPlan.meetingRoomDoorway
        brush.box(left: partition + 2, top: floorTop, right: partition + 7, bottom: frontWall, .across([.init(brush.tone.shadow, 0.45), .init(brush.tone.shadow, 0, at: 1)]))
        brush.box(left: partition, top: 0, right: partition + 2, bottom: frontWall + 0.6, .across(top.lit(0.25), top.shaded(0.15)))
        for (left, right, word) in [(partition, Double(door.lowerBound), "THE TABLE"), (Double(door.upperBound + 1), width, "LOUNGE")] {
            brush.box(left: left, top: frontWall + 2, right: right + 0.8, bottom: frontWall + 3.4, .down([.init(brush.tone.shadow, 0.45), .init(brush.tone.shadow, 0, at: 1)]))
            brush.box(left: left, top: frontWall + 0.5, right: right, bottom: frontWall + 2.2, .down(wall.lit(0.05), wall.shaded(0.35)))
            brush.box(left: left, top: frontWall - 0.1, right: right, bottom: frontWall + 0.6, .down(top.lit(0.3), top))
            brush.write(word, x: (left + right) / 2, y: frontWall + 1.4, size: 1.1, palette.line)
        }
    }

    /// Lamps over the desks, the table, and the lounge.
    private func paintLampLight(with brush: inout Brush) {
        let spots: [(Double, Double, Double)] = [(14, 21, 20), (36, 21, 20), (58, 21, 20), (80, 21, 20), (14, 34, 20), (36, 34, 20), (58, 34, 20), (80, 34, 20), (124, 18, 34), (122, 36, 34)]
        for (x, y, radius) in spots { brush.glow(x: x, y: y, radius: radius, squash: 0.5, palette.lamp, 0.17 * palette.lampStrength) }
        let dark = brush.tone.shadow, strength = isNight ? 0.5 : 0.1
        brush.box(left: 0, top: 0, right: 18, bottom: depth, .across([.init(dark, strength), .init(dark, 0, at: 1)]))
        brush.box(left: width - 12, top: 0, right: width, bottom: depth, .across([.init(dark, 0), .init(dark, strength * 0.8, at: 1)]))
        brush.box(left: 0, top: depth - 8, right: width, bottom: depth, .down([.init(dark, 0), .init(dark, strength, at: 1)]))
    }

    private func paintFrame(with brush: inout Brush) {
        // The way out: a mat, and a sign that glows.
        brush.box(left: 3, top: 43.3, right: 14, bottom: 45.2, .flat(brush.tone.shadow, 0.4))
        brush.box(left: 2.6, top: 43, right: 13.6, bottom: 44.9, .solid(palette.wood.shaded(0.2)))
        brush.write("::::::::", x: 8.1, y: 43.9, palette.wood.lit(0.3), opacity: 0.7)
        brush.box(left: 0, top: depth - 0.9, right: width, bottom: depth, .down(palette.trim.lit(0.2), palette.trim.shaded(0.3)))
        brush.glow(x: 8.1, y: depth - 0.6, radius: 8, palette.good, 0.35)
        brush.box(left: 4, top: depth - 1.35, right: 12.2, bottom: depth, .solid(palette.good.shaded(0.55)))
        brush.write("EXIT", x: 8.1, y: depth - 0.68, size: 1.2, isNight ? palette.good.lit(0.4) : .white)
    }
}
