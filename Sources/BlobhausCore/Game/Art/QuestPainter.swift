import Foundation

extension Quest {
    /// `notice` is a line from home, such as "Mochi needs you".
    public func painted(_ lighting: Lighting = .night, notice: String? = nil) -> AsciiCanvas {
        let art = PlaceArt.of(place, lighting)
        let palette = Palette.of(lighting)
        var canvas = art.backdrop
        art.paintMovingParts(on: &canvas, clock: clock)
        for drop in drops { paint(drop, on: &canvas) }

        var figures = foes.map { foe in (row: foe.position.y, paint: { (canvas: inout AsciiCanvas) in paint(foe, on: &canvas) }) }
        figures.append((hero.position.y, { paintHero(on: &$0, palette) }))
        for figure in figures.sorted(by: { $0.row < $1.row }) { figure.paint(&canvas) }

        for shot in shots { paint(shot, on: &canvas, palette) }
        for effect in effects { EffectArt(effect: effect, age: effect.age(at: clock), palette: palette).paint(on: &canvas) }
        QuestDisplay(quest: self, palette: palette).paint(notice: notice, on: &canvas)
        return canvas
    }

    private func paint(_ foe: Foe, on canvas: inout AsciiCanvas) {
        guard foe.isAwake else {
            paint(Drop(kind: .gold(1), droppedAt: clock, position: foe.position), on: &canvas)
            return
        }
        let isWatched = hero.facing.agreement(with: hero.position.heading(to: foe.position)) > 0.2
        var art = EnemyArt(enemy: foe.enemy, clock: clock + Double(foe.id) * 0.13)
        art.growth = foe.growth(at: clock)
        art.isHit = clock - foe.hurtAt < 0.09
        art.isFaint = foe.enemy.movement == .sneaks && isWatched
        art.isPassing = foe.isPassing(at: clock)
        art.arrival = min(1, (clock - foe.arrivedAt) / Foe.arrivalTime)
        art.paint(on: &canvas, at: foe.position.cell)
        if !foe.enemy.isBoss && foe.health < foe.maxHealth { paintHealth(of: foe, on: &canvas) }
    }

    private func paintHealth(of foe: Foe, on canvas: inout AsciiCanvas) {
        let width = 8
        let filled = Int((foe.health / foe.maxHealth * Double(width)).rounded(.up))
        for step in 0..<width {
            canvas.put(
                " ", .black, on: step < filled ? Ink(0xFF5468) : Ink(0x3A1226),
                column: foe.position.cell.column - width / 2 + step, row: foe.position.cell.row + 1
            )
        }
    }

    private func paintHero(on canvas: inout AsciiCanvas, _ palette: Palette) {
        // Blinks while nothing can hurt it.
        let isBlinking = clock - hero.hurtAt < 0.7 && Int(clock * 12) % 2 == 0
        guard !isBlinking || hero.hasFainted else { return }
        let feet = hero.position.cell
        canvas.shine(Ink(0xFFE0B0), strength: 0.22 * palette.glow, column: feet.column, row: feet.row - 2, radius: 24)
        BlobArt(
            persona: Persona.cast[0], position: hero.position, facesLeft: hero.facesLeft,
            pose: hero.hasFainted ? .sleeping : (hero.isMoving ? .walking : .standing), clock: clock, palette: palette
        ).paint(on: &canvas)
        if !hero.hasFainted { paintSword(on: &canvas, palette) }
    }

    /// Carried on the side the blob faces. A swing is drawn as an effect instead.
    private func paintSword(on canvas: inout AsciiCanvas, _ palette: Palette) {
        guard clock - hero.swungAt > 0.18 else { return }
        let side = hero.facesLeft ? -1 : 1
        let hand = Cell(column: hero.position.cell.column + side * 7, row: hero.position.cell.row - 1)
        let blade = Ink(0xE6F0FF)
        canvas.put("+", palette.alarm, column: hand.column, row: hand.row)
        for length in 1...3 {
            canvas.put(side > 0 ? "/" : "\\", blade, column: hand.column + side * length, row: hand.row - length)
        }
    }

    private func paint(_ shot: Shot, on canvas: inout AsciiCanvas, _ palette: Palette) {
        // The ground is the position. Shots fly at eye height.
        let column = shot.position.cell.column, row = shot.position.cell.row - 2
        switch shot.kind {
        case .fireball:
            for step in 1...4 {
                let behind = shot.position.moved(shot.heading.reversed, by: Double(step) * 2.6)
                let spark: Character = step < 3 ? "*" : "."
                canvas.put(spark, Ink(0xFFB02E).mixed(with: Ink(0xC2301C), Double(step) / 4), column: behind.cell.column, row: behind.cell.row - 2)
            }
            canvas.shine(Ink(0xFF8A2E), strength: 0.8, column: column, row: row, radius: 14)
            Ball(color: Ink(0xFF7A1F), halfWidth: 3.4, height: 3).paint(on: &canvas, column: column, bottomRow: row + 1)
        case .invite:
            canvas.write("[@]", .white, on: Ink(0x3A7BE0), column: column - 1, row: row)
        case .brick:
            canvas.write("[##]", Ink(0xFFE0D0), on: Ink(0xA8553A), column: column - 1, row: row)
        case .venom:
            canvas.write("(~)", Ink(0x16330A), on: Ink(0x9CF06B), column: column - 1, row: row)
        case .spam:
            canvas.write("$$", Ink(0x3A1A00), on: Ink(0xFF9F43), column: column, row: row)
        case .minute:
            canvas.write(":59", .white, on: Ink(0xD0243A), column: column - 1, row: row)
        }
    }

    private func paint(_ drop: Drop, on canvas: inout AsciiCanvas) {
        let isAboutToGo = clock - drop.droppedAt > Drop.lifetime - 3
        if isAboutToGo && Int(clock * 6) % 2 == 0 { return }
        let column = drop.position.cell.column, row = drop.position.cell.row
        let isGlinting = Int(clock * 3) % 3 == 0
        switch drop.kind {
        case .gold(let amount):
            canvas.write(isGlinting ? "(*)" : "($)", Ink(0x6B4200), on: Ink(0xFFD23F), column: column - 1, row: row)
            if amount > 6 { canvas.write("($)", Ink(0x6B4200), on: Ink(0xFFC21A), column: column + 1, row: row - 1) }
        case .heart:
            canvas.write("<3", .white, on: Ink(0xE8305A), column: column, row: row)
        case .coffee:
            canvas.write("c[_]", Ink(0x4A2A14), on: Ink(0xF2E6D0), column: column - 1, row: row)
        }
    }
}
