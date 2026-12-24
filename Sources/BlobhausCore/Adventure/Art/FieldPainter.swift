import Foundation

/// A stage while you walk around in it.
struct FieldPainter {
    let field: Field
    let heroClass: HeroClass

    private var clock: Double { field.clock }

    func paint(with brush: inout Brush, scenery: Scenery) {
        let passers = [field.position] + field.groups.map(\.position)
        brush.with(colorfulness: Calm.places) { scenery.paintMovingParts(with: &$0, clock: clock, passers: passers) }
        // Back to front.
        var figures: [(row: Double, paint: (inout Brush) -> Void)] = field.covers.map { cover in
            (cover.position.y, { $0.with(colorfulness: Calm.places, CoverArt(cover: cover, clock: clock).paint) })
        }
        figures += field.groups.map { group in (group.position.y, { paint(group, with: &$0) }) }
        if let chest = field.chest { figures.append((chest.position.y, { paint(chest, with: &$0) })) }
        if let locked = field.lockedChest { figures.append((locked.position.y, { paint(locked, with: &$0) })) }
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
        let steps = max(1, Int(20 * share))
        brush.line((0...steps).map { step in
            let angle = Double(step) / 20 * 2 * .pi - .pi / 2
            return (field.position.x + cos(angle) * 10, field.position.y + sin(angle) * 2.6)
        }, isSmooth: true, width: 0.8, brush.tone.shield, opacity: 0.9)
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
        if group.members.count > 1 { brush.writeBold("x\(group.members.count)", x: group.position.x + (enemy.isBoss ? 15 : 8), y: group.position.y, size: 1.3, brush.tone.gray(1)) }
        // Sees you.
        if !field.isSafe, group.position.distance(to: field.position) < 34 { brush.writeBold("!", x: group.position.x, y: group.position.y, up: enemy.isBoss ? 21 : 13, size: 2.2, brush.tone.danger) }
    }

    /// Iron, with a sign over it that says what kind of lock it has.
    private func paint(_ chest: Field.LockedChest, with brush: inout Brush) {
        let x = chest.position.x, y = chest.position.y, iron = Ink(0x59607A), trim = brush.tone.shield, lock = field.stage.vault?.lock
        brush.shadow(x: x, y: y, halfWidth: 6.4)
        if !chest.isOpen { brush.glow(x: x, y: y - 1.6, radius: 13, trim, 0.3 + 0.1 * sin(clock * 3)) }
        brush.figure(at: chest.position, scale: 1.15) { figure in
            figure.drawAsOutline(trim)
            if chest.isOpen {
                figure.shape([(-4.6, 3.4), (4.6, 3.4), (4.9, 7), (3.8, 8), (-3.8, 8), (-4.9, 7)], .down(iron.shaded(0.5), iron.shaded(0.75)))
            } else {
                figure.shape([(-4.7, 3.2), (-4.7, 5), (-3.6, 6.4), (3.6, 6.4), (4.7, 5), (4.7, 3.2)], .solid(iron.lit(0.12)))
            }
            figure.box(-4.6, 0, 4.6, 3.4, .solid(iron))
            for side in [-3.3, 3.3] { figure.box(side - 0.4, 0, side + 0.4, 3.4, .solid(iron.lit(0.3)), weight: 0.15) }
            if !chest.isOpen { figure.oval(0, 3.3, 1.5, 1.5, .round(iron.lit(0.4)), weight: 0.3) }
        }
        guard !chest.isOpen else { return }
        let sign = lock == .pins ? "|||" : (lock == .echo ? "- -." : "*")
        brush.writeBold(sign, x: x, y: y, up: 11 + sin(clock * 2.4) * 0.6, size: 1.6, lock == .spark ? brush.tone.fire : trim)
    }

    private func paint(_ chest: Field.Chest, with brush: inout Brush) {
        let x = chest.position.x, y = chest.position.y, wood = Ink(0x9A5E34), brass = Ink(0xFFC83A)
        brush.shadow(x: x, y: y, halfWidth: 5.4)
        if !chest.isOpen { brush.glow(x: x, y: y - 1, radius: 11, brush.tone.fire, 0.28 + 0.1 * sin(clock * 4)) }
        let gold = brush.tone.fire
        brush.figure(at: chest.position) { figure in
            figure.drawAsOutline(gold)
            if chest.isOpen {
                figure.shape([(-4.2, 3.4), (4.2, 3.4), (4.5, 6.8), (3.6, 7.8), (-3.6, 7.8), (-4.5, 6.8)], .down(wood.shaded(0.5), wood.shaded(0.75)))
                figure.oval(0, 3.5, 3.9, 0.7, .flat(Ink(0x120A08)), weight: 0)
            } else {
                figure.shape([(-4.3, 3.2), (-4.3, 4.7), (-3.4, 6), (3.4, 6), (4.3, 4.7), (4.3, 3.2)], .solid(wood.lit(0.12)))
            }
            figure.box(-4.2, 0, 4.2, 3.4, .solid(wood))
            for side in [-3.0, 3] { figure.box(side - 0.45, 0, side + 0.45, chest.isOpen ? 3.4 : 5.9, .solid(brass), weight: 0.15) }
            figure.line([(-4.2, 3.3), (4.2, 3.3)], width: 0.5, brass)
            if !chest.isOpen { figure.box(-0.9, 2.2, 0.9, 4, corner: 0.3, .solid(brass), weight: 0.25) }
        }
        let age = clock - field.foundAt
        if age < 1.2 { brush.writeBold("* \(chest.item.name) *", x: x, y: y, up: 8 + age * 6, size: 1.2, brush.tone.fire) }
    }

    /// Goes up when everybody is beaten.
    private func paintFlag(with brush: inout Brush) {
        let spot = Field.flag
        let raised = field.clearedAt.map { min(1, (clock - $0) / 1.2) } ?? 0
        let color = field.isCleared ? brush.tone.fire : brush.tone.gray(0.45)
        if field.isCleared { brush.glow(x: spot.x, y: spot.y, up: 8, radius: 18, brush.tone.fire, 0.3) }
        brush.shadow(x: spot.x, y: spot.y, halfWidth: 4)
        brush.figure(at: spot) { figure in
            figure.oval(0, 0.3, 3.6, 1.1, .solid(Ink(0x7C859C)))
            figure.bar([(0, 0.6), (0, 19)], width: 0.7, Ink(0xC9D2E6), weight: 0.3)
            let foot = 3.2 + raised * 10.4
            func edge(_ height: Double) -> [(Double, Double)] {
                (0...6).map { step in
                    let along = Double(step) * 1.4
                    return (-0.4 - along, foot + height + sin(clock * 5 - along * 0.6) * along * 0.09)
                }
            }
            let cloth = field.isCleared ? Ink(0xFFB92E) : Ink(0x6E7690)
            figure.shape(edge(4.8) + edge(0).reversed(), isSmooth: false, .across([.init(cloth.shaded(0.25)), .init(cloth.lit(0.2), at: 0.35), .init(cloth.shaded(0.15), at: 0.6), .init(cloth, at: 1)]))
            figure.write("ok", -4.4, foot + 2.4 + sin(clock * 5 - 2.4) * 0.35, size: 1.8, Ink(0x14161F), opacity: 0.75)
            figure.oval(0, 19.6, 1.1, 1.1, .round(color), weight: 0.35)
        }
    }
}
