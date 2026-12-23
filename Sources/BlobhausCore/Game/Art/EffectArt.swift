import Foundation

struct EffectArt {
    let effect: Effect
    /// From 0 at the start to 1 at the end.
    let age: Double
    let palette: Palette

    private var middle: Cell { effect.position.cell }

    func paint(on canvas: inout AsciiCanvas) {
        switch effect.kind {
        case .number(let text, let tint): paintNumber(text, tint, on: &canvas)
        case .swing(let heading): paintSwing(heading, on: &canvas)
        case .blast(let radius): paintBlast(radius, on: &canvas)
        case .bolt(let source): paintBolt(from: source, on: &canvas)
        case .sparks(let color): paintSparks(color, on: &canvas)
        case .puff: paintPuff(on: &canvas)
        }
    }

    private func paintNumber(_ text: String, _ tint: Effect.Tint, on canvas: inout AsciiCanvas) {
        let color: Ink
        switch tint {
        case .damage: color = Ink(0xFFFFFF)
        case .pain: color = Ink(0xFF6B7A)
        case .gold: color = Ink(0xFFD23F)
        case .healing: color = Ink(0x7CF5B0)
        case .quiet: color = Ink(0xB8C0E0)
        }
        canvas.write(text, color, on: Ink(0x171022), column: middle.column - text.count / 2, row: middle.row - 1 - Int(age * 3))
    }

    /// A bright arc that sweeps from one side of the hero to the other.
    private func paintSwing(_ heading: Heading, on canvas: inout AsciiCanvas) {
        let center = Position(x: effect.position.x, y: effect.position.y - 2)
        let sweep = 2.3
        for step in 0...22 {
            let share = Double(step) / 22
            guard share <= age * 1.6 + 0.25 else { continue }
            let direction = heading.turned(by: (share - 0.5) * sweep)
            for distance in [Hero.swordReach - 6, Hero.swordReach - 4, Hero.swordReach - 2, Hero.swordReach] {
                let cell = center.moved(direction, by: distance).cell
                let isEdge = distance == Hero.swordReach
                canvas.recolor(column: cell.column, row: cell.row) { glyph in
                    glyph.character = isEdge ? Self.stroke(along: direction) : (distance > Hero.swordReach - 5 ? "=" : "-")
                    glyph.color = isEdge ? .white : Ink(0x9FE8FF)
                    glyph.background = glyph.background.mixed(with: Ink(0xBFEFFF), isEdge ? 0.55 : 0.28)
                }
            }
        }
    }

    /// The character that lies across a direction, like the edge of a circle does.
    private static func stroke(along heading: Heading) -> Character {
        if abs(heading.x) > 0.85 { return "|" }
        if abs(heading.y) > 0.85 { return "-" }
        return heading.x * heading.y > 0 ? "/" : "\\"
    }

    private func paintBlast(_ radius: Double, on canvas: inout AsciiCanvas) {
        canvas.shine(Ink(0xFFB04D), strength: 1 - age, column: middle.column, row: middle.row - 1, radius: radius * 2.2)
        let edge = radius * (0.4 + 0.6 * age)
        let reach = Int(edge)
        for down in -(reach / 2)...(reach / 2) {
            for across in -reach...reach {
                let distance = Double(across * across + 4 * down * down).squareRoot() / edge
                guard distance <= 1, distance > age * 0.9 else { continue }
                let heat = (1 - age) * (1.3 - distance)
                let flames = Array(".:*#@")
                let character = flames[min(flames.count - 1, max(0, Int(heat * 5)))]
                canvas.put(
                    character, Ink(0xFFF3C4), on: Ink(0xC2301C).mixed(with: Ink(0xFFD23F), min(1, max(0, heat))),
                    column: middle.column + across, row: middle.row - 1 + down
                )
            }
        }
    }

    /// Zigzags down the screen. The corners depend on where it strikes, so the bolt holds still while it lasts.
    private func paintBolt(from source: Position, on canvas: inout AsciiCanvas) {
        var dice = Dice(seed: UInt64(abs(middle.column) * 151 + abs(middle.row)))
        let color = age < 0.5 ? Ink.white : Ink(0xB9A5FF)
        var column = source.x
        let top = source.cell.row, bottom = max(top + 1, middle.row - 1)
        for row in top...bottom {
            let share = Double(row - top) / Double(bottom - top)
            let path = source.x + (effect.position.x - source.x) * share
            let next = row == bottom ? effect.position.x : path + Double.random(in: -4...4, using: &dice)
            let from = Int(min(column, next)), to = Int(max(column, next))
            for cell in from...to {
                canvas.put(next > column ? "\\" : "/", color, on: Ink(0x7C5CFF).mixed(with: .white, 0.6 * (1 - age)), column: cell, row: row)
            }
            column = next
        }
        canvas.shine(Ink(0xB9A5FF), strength: 1 - age, column: middle.column, row: middle.row - 1, radius: 26)
    }

    private func paintSparks(_ color: Ink, on canvas: inout AsciiCanvas) {
        var dice = Dice(seed: UInt64(effect.startedAt * 1000))
        for _ in 0..<7 {
            let heading = Heading(angle: .random(in: 0..<(2 * .pi), using: &dice))
            let place = effect.position.moved(heading, by: 3 + age * 10).cell
            canvas.put(age < 0.5 ? "*" : ".", color.mixed(with: .white, 0.4), column: place.column, row: place.row)
        }
    }

    private func paintPuff(on canvas: inout AsciiCanvas) {
        for step in 0..<12 {
            let place = effect.position.moved(Heading(angle: Double(step) / 12 * 2 * .pi), by: 3 + age * 9).cell
            canvas.put(age < 0.35 ? "O" : (age < 0.7 ? "o" : "."), Ink(0xE6E0F5), column: place.column, row: place.row - 2)
        }
    }
}
