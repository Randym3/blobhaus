import Foundation

/// A stage while you walk around in it.
struct FieldPainter {
    let field: Field
    let heroClass: HeroClass

    private var clock: Double { field.clock }

    func paint(with brush: inout Brush, scenery: Scenery) {
        scenery.paintMovingParts(with: &brush, clock: clock, passers: [field.position] + field.groups.map(\.position))
        // Back to front.
        var figures: [(row: Double, paint: (inout Brush) -> Void)] = field.covers.map { cover in
            (cover.position.y, { CoverArt(cover: cover, clock: clock).paint(with: &$0) })
        }
        figures += field.groups.map { group in (group.position.y, { paint(group, with: &$0) }) }
        if let chest = field.chest { figures.append((chest.position.y, { paint(chest, with: &$0) })) }
        figures.append((Field.flag.y, { paintFlag(with: &$0) }))
        figures.append((field.position.y, { paintHero(with: &$0) }))
        for figure in figures.sorted(by: { $0.row < $1.row }) { figure.paint(&brush) }
    }

    private func paintHero(with brush: inout Brush) {
        // Blinks for as long as nobody can touch it, and faster toward the end.
        if field.isSafe {
            paintSafeTime(with: &brush)
            let left = field.safeUntil - clock
            guard Int(clock * (left < 1 ? 16 : 9)) % 2 == 0 else { return }
        }
        HeroArt(heroClass: heroClass, position: field.position, velocity: field.velocity, turn: field.facing.y == 0 ? Heading(field.facing.x, 0.35) : field.facing, clock: clock).paint(with: &brush)
    }

    /// A thin ring that runs out.
    private func paintSafeTime(with brush: inout Brush) {
        let share = min(1, (field.safeUntil - clock) / Field.safeTimeAfterRunning)
        brush.letters { strokes in
            for step in 0..<Int(40 * share) {
                let angle = Double(step) / 40 * 2 * .pi - .pi / 2
                strokes.put(UInt8(ascii: "o"), x: field.position.x + cos(angle) * 10, y: field.position.y + sin(angle) * 2.6, size: 0.7, strokes.tone.shield)
            }
        }
    }

    private func paint(_ group: Field.Group, with brush: inout Brush) {
        let enemy = group.leader
        if enemy.isHacker {
            GunslingerArt(
                look: .hacker(enemy.id, brush.tone), position: group.position, velocity: group.velocity,
                turn: group.velocity.speed > 1 ? Heading(group.velocity.x, max(0.3 * abs(group.velocity.x), group.velocity.y)) : Heading(-0.5, 0.8), aim: Heading(-1, 0.1), clock: clock + Double(group.id)
            ).paint(with: &brush)
        } else {
            EnemyArt(enemy: enemy, clock: clock + Double(group.id) * 0.4, velocity: group.velocity).paint(with: &brush, at: group.position)
        }
        if group.members.count > 1 { brush.write("x\(group.members.count)", x: group.position.x + (enemy.isBoss ? 15 : 8), y: group.position.y, size: 1.1, brush.tone.gray(0.8)) }
        // Sees you.
        if !field.isSafe, group.position.distance(to: field.position) < 34 { brush.write("!", x: group.position.x, y: group.position.y, up: enemy.isBoss ? 21 : 13, size: 2.2, brush.tone.danger) }
    }

    private func paint(_ chest: Field.Chest, with brush: inout Brush) {
        let lines = chest.isOpen ? [" ______ ", "/      \\", "|______|", "|  []  |", "'------'"] : ["        ", ".------.", "|__[]__|", "|      |", "'------'"]
        let x = chest.position.x, y = chest.position.y
        brush.fill([Position(x: x - 4, y: y - 2.6), Position(x: x + 4, y: y - 2.6), Position(x: x + 4, y: y + 0.4), Position(x: x - 4, y: y + 0.4)])
        for (row, line) in lines.enumerated() { brush.write(line, x: x, y: y - 3.4 + Double(row) * 0.92, size: 1, chest.isOpen ? brush.tone.gray(0.45) : brush.tone.fire) }
        if !chest.isOpen { brush.glow(x: x, y: y - 1, radius: 10, brush.tone.fire, 0.2 + 0.08 * sin(clock * 4)) }
        let age = clock - field.foundAt
        if age < 1.2 { brush.write("* \(chest.item.name) *", x: x, y: y, up: 8 + age * 6, size: 1.2, brush.tone.fire) }
    }

    /// Goes up when everybody is beaten.
    private func paintFlag(with brush: inout Brush) {
        let spot = Field.flag
        let raised = field.clearedAt.map { min(1, (clock - $0) / 1.2) } ?? 0
        let color = field.isCleared ? brush.tone.fire : brush.tone.gray(0.45)
        if field.isCleared { brush.glow(x: spot.x, y: spot.y, up: 8, radius: 18, brush.tone.fire, 0.3) }
        brush.letters { strokes in
            for step in 0..<15 { strokes.put(UInt8(ascii: "|"), x: spot.x, y: spot.y, up: Double(step) * 1.3, size: 1.1, strokes.gray(0.8)) }
            strokes.put(UInt8(ascii: "@"), x: spot.x, y: spot.y, up: 20, size: 1.5, color)
            for step in -4...4 { strokes.put(UInt8(ascii: "="), x: spot.x + Double(step), y: spot.y + 0.1, size: 1, strokes.gray(0.6)) }
            for row in 0..<4 {
                for column in 0..<(9 - row) {
                    let wave = sin(clock * 5 - Double(column) * 0.6) * Double(column) * 0.09
                    strokes.put(UInt8(ascii: "#"), x: spot.x - 1 - Double(column) * 0.9, y: spot.y, up: 3.5 + raised * 11 + Double(row) * 1.2 + wave, size: 0.9, color)
                }
            }
        }
    }
}
