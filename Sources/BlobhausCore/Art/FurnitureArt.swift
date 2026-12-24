import Foundation

/// A thing blobs can walk behind. It is part of the backdrop, and painted again only while something is behind it.
struct Furniture {
    /// Where it touches the floor.
    let baseRow: Double
    let left: Double, right: Double, top: Double
    let paint: (inout Brush) -> Void

    func paintAgain(with brush: inout Brush) {
        brush.stamp("furniture \(left) \(baseRow)", left: left - 1, top: top - 1, right: right + 1, bottom: baseRow + 2, paint)
    }

    /// Whether it could cover something that stands at `position`.
    func covers(_ position: Position, halfWidth: Double, height: Double) -> Bool {
        let feet = position.feet
        return position.y <= baseRow && feet.x + halfWidth > left && feet.x - halfWidth < right && feet.y > top && feet.y - height < baseRow + 1
    }
}

struct FurnitureArt {
    let palette: Palette

    var standing: [Furniture] {
        [
            Furniture(baseRow: 19, left: 107, right: 141, top: 14) { paintMeetingTable(with: &$0) },
            Furniture(baseRow: 34, left: 107, right: 134, top: 30) { paintCouch(with: &$0) },
            Furniture(baseRow: 34, left: 135, right: 149, top: 28) { paintCoffeeBar(with: &$0) },
        ] + Self.plants.map { x, row in
            Furniture(baseRow: row, left: x - 6, right: x + 6, top: row - 5) { paintPlant(x: x, y: row + 1, with: &$0) }
        } + FloorPlan.desks.map { corner in
            let left = Double(corner.column), row = Double(corner.row)
            return Furniture(baseRow: row + 7, left: left - 0.5, right: left + 21.5, top: row) { paintDesk(at: corner, codeColor: nil, with: &$0) }
        }
    }

    /// A desk in use. Only the code moves, so the rest is a stamp.
    func paintBusyDesk(at corner: Cell, codeColor: Ink, clock: Double, with brush: inout Brush) {
        let left = Double(corner.column), top = Double(corner.row)
        brush.glow(x: left + 14.1, y: top + 2.7, radius: 13, codeColor, 0.42)
        // Named after the color, because all desks look the same.
        brush.stamp("busy desk \(codeColor)", left: left - 1, top: top - 1, right: left + 22, bottom: top + 9) { paintDesk(at: corner, codeColor: codeColor, with: &$0) }
        brush.with(colorfulness: Calm.blobs) { brush in
            brush.figure(at: deskFeet(corner)) { paintCode(codeColor, time: clock + left, on: &$0) }
        }
    }

    private func deskFeet(_ corner: Cell) -> Position { Position(x: Double(corner.column) + 10.5, y: Double(corner.row) + 8) }

    private static let laptop = 3.6

    private static let plants = [(6.5, 13.0), (101, 43), (146, 13), (84, 43)]

    /// On the floor below everything, so they never have to be painted again.
    func paintShadows(with brush: inout Brush) {
        for corner in FloorPlan.desks { brush.shadow(x: Double(corner.column) + 10.5, y: Double(corner.row) + 7.9, halfWidth: 12) }
        for (x, row) in Self.plants { brush.shadow(x: x, y: row + 0.9, halfWidth: 4) }
        for (x, y, halfWidth) in [(124.0, 20.1, 19.0), (120.5, 34.7, 15), (142, 34.8, 8)] { brush.shadow(x: x, y: y, halfWidth: halfWidth) }
    }

    // MARK: Desks

    /// A free desk has a sleeping laptop. The screen of a busy one has a hint of its blob's color.
    private func paintDesk(at corner: Cell, codeColor: Ink?, with brush: inout Brush) {
        let wood = palette.wood
        brush.figure(at: deskFeet(corner)) { figure in
            // Two chests of drawers under a thick top.
            figure.box(-9.6, 0, 9.6, 4.4, .down(wood.shaded(0.75), wood.shaded(0.6)), weight: 0.3)
            for side in [-1.0, 1] {
                figure.box(side * 6.6 - 3, 0, side * 6.6 + 3, 4.6, .solid(wood.shaded(0.12)), weight: 0.3)
                for drawer in 0..<2 {
                    let up = 0.5 + Double(drawer) * 1.95
                    figure.box(side * 6.6 - 2.5, up, side * 6.6 + 2.5, up + 1.6, .solid(wood.lit(0.06)), weight: 0.15)
                    figure.line([(side * 6.6 - 0.7, up + 0.85), (side * 6.6 + 0.7, up + 0.85)], width: 0.35, palette.metal)
                }
            }
            figure.shape([(-10.4, 4.6), (10.4, 4.6), (9.6, 7.2), (-9.6, 7.2)], .down(wood.lit(0.3), wood.lit(0.1)))
            figure.box(-10.4, 3.9, 10.4, 4.7, .down(wood.lit(0.15), wood.shaded(0.35)), weight: 0.2)
            paintLaptop(codeColor: codeColor, on: &figure)
            // A cup, for the long days.
            figure.box(-8.2, 5.2, -6.6, 6.9, .solid(Ink(0xE4E7F0)), weight: 0.2)
            figure.oval(-7.4, 6.9, 0.8, 0.25, .flat(Ink(0x4A2E22)), weight: 0.12)
        }
    }

    private func paintLaptop(codeColor: Ink?, on figure: inout Figure) {
        let metal = palette.metal, x = Self.laptop
        figure.box(x - 5.8, 6.4, x + 5.8, 14.6, corner: 0.5, .solid(metal), weight: 0.3)
        let screen = palette.screen
        figure.box(x - 5.2, 7, x + 5.2, 14.1, .down(codeColor.map { screen.mixed(with: $0, 0.16) } ?? screen, screen), weight: 0)
        // The keyboard lies in front of the screen.
        figure.shape([(x - 5.8, 6.4), (x + 5.8, 6.4), (x + 6.8, 4.9), (x - 6.8, 4.9)], .down(metal.shaded(0.1), metal.lit(0.3)), weight: 0.3)
        for (reach, up) in [(5.2, 6.0), (5.5, 5.55)] { figure.line([(x - reach, up), (x + reach, up)], width: 0.22, metal.shaded(0.6), opacity: 0.8) }
        if codeColor == nil { figure.write("- -", x, 10.8, size: 1, palette.quiet, opacity: 0.8) }
    }

    private func paintCode(_ color: Ink, time: Double, on figure: inout Figure) {
        let x = Self.laptop
        let source = Self.source, firstLine = time * 2.5, slide = firstLine.truncatingRemainder(dividingBy: 1)
        for row in 0..<4 {
            let line = source[(Int(firstLine) + row) % source.count], up = 12.9 - (Double(row) - slide) * 1.75
            // Lines fade in at the bottom and out at the top.
            let share = min(1, min((up - 7) / 1.4, (14.1 - up) / 1.2))
            guard share > 0 else { continue }
            figure.write(line, x - 4.3 + Double(line.utf8.count - 1) * 0.49, up, size: 0.98, color.lit(0.2), opacity: share)
        }
        figure.shape([(x - 5.2, 14.1), (x - 1.4, 14.1), (x - 5.2, 9)], .flat(.white, 0.07), weight: 0)
    }

    private static let source = [
        "if ok {", "  run()", "  x += 1", "}", "let y = 2", "for b in", "  n -= 1", "}", "return ok",
    ]

    // MARK: The meeting room

    private func paintMeetingTable(with brush: inout Brush) {
        let wood = palette.wood
        brush.figure(at: Position(x: 124, y: 20)) { figure in
            for x in [-11.0, 11] { figure.shape([(x - 1.6, 0), (x + 1.6, 0), (x + 1, 5), (x - 1, 5)], .solid(wood.shaded(0.35))) }
            func top(_ down: Double) -> [(Double, Double)] { [(-16, 6), (-15, 3.4), (-9, 2.2), (9, 2.2), (15, 3.4), (16, 6), (14.6, 9.4), (9, 10.8), (-9, 10.8), (-14.6, 9.4)].map { ($0.0, $0.1 - down) } }
            figure.shape(top(1.1), isSmooth: true, .solid(wood.shaded(0.45)))
            figure.shape(top(0), isSmooth: true, .solid(wood.lit(0.1)), weight: 0.2)
            figure.line([(-13, 8.6), (-8, 9.9), (4, 9.9)], isSmooth: true, width: 0.35, .white, opacity: 0.35)
            for x in [-8.0, 8] {
                figure.shape([(x - 2.4, 5.2), (x + 2.4, 5.2), (x + 2, 7.4), (x - 2, 7.4)], .solid(Ink(0xEDEFF6)), weight: 0.2)
                figure.lines([5.9, 6.6].map { up in [(x - 1.5, up), (x + 1.2, up)] }, width: 0.2, Ink(0x59627E), opacity: 0.8)
            }
            figure.box(-1, 5.6, 1, 7.6, .solid(Ink(0xE8745A)), weight: 0.2)
            figure.oval(0, 7.6, 1, 0.35, .flat(Ink(0x4A2E22)), weight: 0.12)
        }
    }

    private func paintCouch(with brush: inout Brush) {
        let cloth = palette.cloth
        brush.figure(at: Position(x: 120.5, y: 35)) { figure in
            for x in [-9.5, 9.5] { figure.bar([(x, 0.3), (x, 1.6)], width: 0.9, palette.wood) }
            figure.box(-11, 3, 11, 9.4, corner: 1.4, .solid(cloth.shaded(0.12)))
            for x in [-4.7, 4.7] {
                figure.box(x - 4.5, 4.2, x + 4.5, 8.8, corner: 1, .solid(cloth.lit(0.06)), weight: 0.2)
                figure.shape([(x - 4.6, 2.6), (x + 4.6, 2.6), (x + 4.4, 4.9), (x - 4.4, 4.9)], .down(cloth.lit(0.28), cloth), weight: 0.2)
            }
            figure.box(-10.6, 1.2, 10.6, 2.9, .down(cloth.shaded(0.15), cloth.shaded(0.5)), weight: 0.3)
            for side in [-1.0, 1] { figure.box(side * 11 - 1.7, 1.2, side * 11 + 1.7, 6.8, corner: 1, .solid(cloth.lit(0.1))) }
            // A pillow with an opinion.
            figure.shape([(5.8, 4.4), (9.2, 4.8), (9, 8), (5.6, 7.4)], .solid(palette.alarm.shaded(0.1)), weight: 0.25)
            figure.write("zz", 7.4, 6.2, size: 1.1, Ink(0x3A2E18))
        }
    }

    private func paintCoffeeBar(with brush: inout Brush) {
        let wood = palette.wood, metal = palette.metal
        brush.figure(at: Position(x: 142, y: 35)) { figure in
            figure.box(-5.6, 0, 5.6, 5.4, .solid(wood))
            figure.lines([-1.9, 1.9].map { x in [(x, 0.4), (x, 5)] }, width: 0.22, wood.shaded(0.6))
            figure.shape([(-6.2, 5.2), (6.2, 5.2), (5.6, 7), (-5.6, 7)], .down(wood.lit(0.45), wood.lit(0.2)), weight: 0.3)
            // The machine.
            figure.box(-4.6, 6, 1.8, 13.4, corner: 0.6, .solid(metal))
            figure.box(-3.8, 6.8, 1, 9.6, .down(Ink(0x12141D), Ink(0x2A3040)), weight: 0.15)
            figure.box(-2.4, 6.9, -0.4, 8.4, .solid(Ink(0xEDEFF6)), weight: 0.15)
            figure.line([(-1.4, 9.6), (-1.4, 8.5)], width: 0.3, Ink(0x7A4E34))
            figure.write("JAVA", -1.4, 11.6, size: 1.2, Ink(0x2A1A14))
            figure.oval(1, 12.8, 0.35, 0.35, .flat(palette.good), weight: 0)
            for (x, up) in [(3.6, 6.2), (4.4, 7.8)] { figure.box(x - 0.9, up, x + 0.9, up + 1.5, .solid(Ink(0xE8745A)), weight: 0.2) }
        }
    }

    private func paintPlant(x: Double, y: Double, with brush: inout Brush) {
        brush.figure(at: Position(x: x, y: y)) { figure in
            for (across, up, turn, shade) in [(-3.0, 6.2, 2.3, 0.3), (3, 6.2, 0.84, 0.35), (-1.6, 8, 1.95, 0.12), (1.7, 8, 1.2, 0.18), (0, 8.8, 1.57, 0)] as [(Double, Double, Double, Double)] {
                figure.oval(across, up, 2.9, 1.05, turned: turn, .solid(palette.leaf.shaded(shade)), weight: 0.3)
                figure.line([(across - cos(turn) * 2.2, up - sin(turn) * 2.2), (across + cos(turn) * 2, up + sin(turn) * 2)], width: 0.2, palette.leaf.lit(0.4), opacity: 0.6)
            }
            figure.shape([(-2.4, 4), (2.4, 4), (1.8, 0), (-1.8, 0)], .solid(Ink(0xB8694A)))
            figure.box(-2.8, 3.5, 2.8, 4.6, .solid(Ink(0xC87A58)), weight: 0.25)
        }
    }
}
