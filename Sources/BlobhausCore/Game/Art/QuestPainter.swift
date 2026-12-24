import Foundation

extension Quest {
    /// `notice` is a line from home, such as "Mochi needs you".
    public func painted(_ lighting: Lighting = .night, notice: String? = nil) -> PictureFrame {
        let scenery = Scenery.of(place, lighting)
        let tone = Tone.of(lighting)
        let offset = camera.offset(at: clock)
        var brush = Brush(columns: Camera.columns, rows: Camera.rows, tone: tone, offset: offset, zoom: Camera.zoom)

        let passers = [hero.position] + foes.filter(\.isAwake).map(\.position)
        brush.with(colorfulness: Calm.places) { scenery.paintMovingParts(with: &$0, clock: clock, passers: passers) }
        for effect in effects where effect.isOnGround { paint(effect, with: &brush) }
        for drop in drops { paint(drop, with: &brush) }

        // Back to front, so whatever stands lower on screen covers what is behind it.
        var figures: [(row: Double, paint: (inout Brush) -> Void)] = covers.map { cover in
            (cover.position.y, { $0.with(colorfulness: Calm.places, CoverArt(cover: cover, clock: clock).paint) })
        }
        figures += foes.map { foe in (foe.position.y, { paint(foe, with: &$0) }) }
        figures.append((hero.position.y, { paintHero(with: &$0) }))
        for figure in figures.sorted(by: { $0.row < $1.row }) { figure.paint(&brush) }

        for shot in shots { paint(shot, with: &brush) }
        for effect in effects where !effect.isOnGround { paint(effect, with: &brush) }
        if !hero.hasFainted { paintCrosshair(with: &brush) }

        // The bars don't move with the camera.
        var display = Brush(columns: Camera.columns, rows: Camera.rows, tone: tone)
        QuestDisplay(quest: self, columns: Camera.columns, rows: Camera.rows).paint(notice: notice, with: &display)
        var front = brush.picture
        display.picture.marks.forEach { front.add($0) }
        return PictureFrame(backdrop: scenery.backdrop, backdropName: scenery.name, offset: offset, zoom: Camera.zoom, front: front)
    }

    /// Where something that moves is at this very moment, a little past the last step.
    private func now(_ position: Position, _ velocity: Velocity) -> Position { position.moved(velocity, for: unplayedTime) }

    // MARK: You

    private func paintHero(with brush: inout Brush) {
        // Blinks while nothing can hurt it.
        let isBlinking = clock - hero.hurtAt < 0.7 && Int(clock * 14) % 2 == 0
        guard !isBlinking || hero.hasFainted else { return }
        var art = GunslingerArt(
            look: .hero(brush.tone), position: now(hero.position, hero.velocity), velocity: hero.velocity,
            turn: hero.isGunOut(at: clock) ? hero.aim : hero.facing, aim: hero.aim, clock: clock
        )
        art.raise = raisedArm
        art.sinceShot = clock - hero.shotAt
        if let act = hero.act, act.kind == .shoot, act.hasClicked, !act.hasLanded { art.sinceClick = clock - act.startedAt - Act.hammerTime }
        art.duck = isHeroHiding && !hero.isMoving && !foes.isEmpty ? 1 : 0
        art.isAsleep = hero.hasFainted
        brush.with(colorfulness: 1) { paintScarf(duck: art.duck, with: &$0) }
        art.paint(with: &brush)
    }

    /// Up during the wind-up, out for a moment after the shot, then down.
    private var raisedArm: Double {
        if let act = hero.act, act.kind == .shoot, !act.hasLanded {
            let wasUp = max(0, 1 - max(0, clock - act.startedAt - (hero.shotAt + 0.5 - act.startedAt)) * 5)
            return max(min(1, act.progress(at: clock) * 3.2), clock - hero.shotAt < 0.9 ? wasUp : 0)
        }
        return max(0, min(1, 1 - (clock - hero.shotAt - 0.5) * 5))
    }

    private func paintScarf(duck: Double, with brush: inout Brush) {
        let up = 6.8 - 2.6 * duck
        /// The scarf as a ribbon, a little narrower toward the end.
        func edge(_ off: Double) -> [(Double, Double)] {
            scarf.knots.enumerated().map { index, knot in (knot.x, (knot.y - up - off * (1.15 - Double(index) * 0.07)) / 2) }
        }
        let color = Ink(0xFFB03A)
        brush.line(edge(1) + edge(-1).reversed(), isSmooth: true, isClosed: true, width: 0.9, color.calmed(to: Calm.outlines))
        let cloth = color.calmed(to: Calm.bodies)
        brush.shape(edge(1) + edge(-1).reversed(), isSmooth: true, .across(cloth.shaded(0.35), cloth.shaded(0.6)))
        brush.line(edge(-0.45), isSmooth: true, width: 0.45, cloth.shaded(0.8), opacity: 0.5)
    }

    /// Closes in while the hammer goes back, and jumps open with the bang.
    private func paintCrosshair(with brush: inout Brush) {
        guard !foes.isEmpty else { return }
        let target = crosshair
        var radius = 3.2 + 3.5 * exp(-(clock - hero.shotAt) * 7)
        var strength = 0.55
        if let act = hero.act, act.kind == .shoot, !act.hasLanded {
            // Snaps shut with the click, then holds still until the bang.
            radius = act.hasClicked ? 1.5 : 3.2
            strength = 1
        }
        let spin = clock * 0.6, color = brush.tone.gray(1)
        // Four arcs around a dot.
        brush.lines((0..<4).map { part in
            (0...3).map { step in
                let angle = spin + (Double(part) + Double(step) * 0.22) * .pi / 2
                return Position(x: target.x + cos(angle) * radius, y: target.y - (5.5 + sin(angle) * radius) / 2)
            }
        }, isSmooth: true, width: 0.5, color, opacity: strength + 0.2)
        brush.shape(ovalPoints(x: target.x, y: target.y - 2.75, halfWidth: 0.45, halfHeight: 0.23), isSmooth: true, .flat(color), opacity: strength + 0.3)
    }

    // MARK: Foes

    private func paint(_ foe: Foe, with brush: inout Brush) {
        let position = now(foe.position, foe.velocity)
        guard foe.isAwake else {
            paint(Drop(kind: .gold(1), droppedAt: clock, position: position), with: &brush)
            return
        }
        let arrival = min(1, (clock - foe.arrivedAt) / Foe.arrivalTime)
        if let gunfight = foe.gunfight {
            paintHacker(foe, gunfight, at: position, arrival: arrival, with: &brush)
        } else {
            var art = EnemyArt(enemy: foe.enemy, clock: clock + Double(foe.id) * 0.37, velocity: foe.velocity)
            art.growth = foe.growth(at: clock)
            art.isHit = clock - foe.hurtAt < 0.09
            art.isFaint = foe.enemy.movement == .sneaks && hero.facing.agreement(with: hero.position.heading(to: foe.position)) > 0.2
            art.isPassing = foe.isPassing(at: clock)
            art.arrival = arrival
            art.paint(with: &brush, at: position)
        }
        if let rush = foe.rush, rush.isWindingUp(at: clock) {
            brush.with(colorfulness: Calm.alarms) { paintLane(of: rush, radius: foe.radius(at: clock), from: position, with: &$0) }
        }
        if foe.shield.isUp, arrival >= 1 { ShieldArt(foe: foe, clock: clock).paint(with: &brush, at: position) }
        if !foe.enemy.isBoss && foe.health < foe.maxHealth { brush.with(colorfulness: Calm.alarms) { paintHealth(of: foe, at: position, with: &$0) } }
    }

    private func paintHacker(_ foe: Foe, _ gunfight: Gunfight, at position: Position, arrival: Double, with brush: inout Brush) {
        let toHero = foe.position.heading(to: hero.position)
        var art = GunslingerArt(
            look: .hacker(foe.enemy.id, brush.tone), position: position, velocity: foe.velocity,
            turn: foe.velocity.speed > 8 && !gunfight.isPeeking ? Heading(foe.velocity.x, foe.velocity.y) : toHero, aim: gunfight.aim, clock: clock + Double(foe.id)
        )
        art.arrival = arrival
        art.isHit = clock - foe.hurtAt < 0.09
        switch gunfight.phase {
        case .running: break
        case .hiding: art.duck = 1
        case .aiming(let start):
            art.raise = min(1, (clock - start) / 0.25)
            art.duck = max(0, 1 - (clock - start) / 0.2)
        case .shooting(_, let next):
            art.raise = 1
            art.sinceShot = max(0, clock - next + 0.24)
        }
        art.paint(with: &brush)
        if case .aiming(let start) = gunfight.phase {
            let isLocked = clock - start > difficulty.aimTime - difficulty.lockTime
            brush.with(colorfulness: Calm.alarms) { paintLaser(from: position, gunfight.aim, isLocked: isLocked, with: &$0) }
        }
    }

    /// A thin line that shows where the shot will go. It blinks when it is about to.
    private func paintLaser(from position: Position, _ aim: Heading, isLocked: Bool, with brush: inout Brush) {
        guard !isLocked || Int(clock * 24) % 2 == 0 else { return }
        let red = Ink(0xFF4B4B), start = position.moved(aim, by: 11), end = position.moved(aim, by: 89)
        let path = [(start.x, start.y - 2.8), (end.x, end.y - 2.8)]
        brush.line(path, width: 1, red, opacity: isLocked ? 0.35 : 0.15)
        brush.line(path, width: 0.28, red, opacity: isLocked ? 1 : 0.7)
    }

    /// The ground a charging boss is about to cross, as wide as the boss. It blinks once the direction is settled.
    private func paintLane(of rush: Rush, radius: Double, from position: Position, with brush: inout Brush) {
        let isLocked = rush.isLocked(at: clock)
        guard !isLocked || Int(clock * 20) % 2 == 0 else { return }
        let color = brush.tone.danger, length = Rush.speed * Rush.length + radius, side = rush.heading.turned(by: .pi / 2)
        func at(_ reach: Double, _ off: Double) -> (Double, Double) {
            let spot = position.moved(rush.heading, by: reach).moved(side, by: off)
            return (spot.x, spot.y)
        }
        brush.shape([at(radius, -radius), at(length, -radius), at(length, radius), at(radius, radius)], .flat(color, isLocked ? 0.3 : 0.14))
        for off in [-radius, radius] { brush.line([at(radius, off), at(length, off)], width: 0.6, color, opacity: 0.9) }
        // Arrows that run ahead, so you see which way.
        for reach in stride(from: radius + (clock * 40).truncatingRemainder(dividingBy: 9), to: length, by: 9) {
            brush.line([at(reach - 2.4, -3), at(reach, 0), at(reach - 2.4, 3)], width: 1, color, opacity: 0.9)
        }
    }

    private func paintHealth(of foe: Foe, at position: Position, with brush: inout Brush) {
        let width = 9.0, left = position.x - width / 2, y = position.y + 1.2
        brush.line([(left - 0.2, y), (left + width + 0.2, y)], width: 1.3, brush.tone.edge)
        brush.line([(left, y), (left + width, y)], width: 0.8, GaugeArt.health.shaded(0.7))
        brush.line([(left, y), (left + width * max(0.02, foe.health / foe.maxHealth), y)], width: 0.8, GaugeArt.health)
    }

    // MARK: Shots, loot, and effects

    private func paint(_ shot: Shot, with brush: inout Brush) {
        let position = shot.position.moved(shot.heading, by: shot.speed * unplayedTime)
        // The ground is the position. Shots fly at chest height.
        let up = 5.5, tone = brush.tone
        brush.shadow(x: position.x, y: position.y, up: up, halfWidth: 3, strength: 0.8)
        switch shot.kind {
        case .fireball:
            FireballArt(clock: clock).paint(with: &brush, x: position.x, y: position.y, up: up, back: shot.heading.reversed)
        case .invite: brush.writeBold("[@]", x: position.x, y: position.y, up: up, size: 1.4, tone.gray(1))
        case .brick: brush.writeBold("[##]", x: position.x, y: position.y, up: up, size: 1.4, tone.gray(0.9))
        case .venom: brush.writeBold("(~)", x: position.x, y: position.y, up: up, size: 1.4, tone.tint(Ink(0x9CF06B)))
        case .spam: brush.writeBold("$$", x: position.x, y: position.y, up: up, size: 1.4, tone.ember)
        case .minute: brush.writeBold(":59", x: position.x, y: position.y, up: up, size: 1.4, tone.danger)
        }
    }

    private func paint(_ drop: Drop, with brush: inout Brush) {
        let age = clock - drop.droppedAt
        if age > Drop.lifetime - 3 && Int(clock * 6) % 2 == 0 { return }
        let x = drop.position.x, y = drop.position.y, tone = brush.tone
        let up = 0.8 + 0.5 * sin(clock * 3 + x) + 5 * abs(cos(min(1, age * 1.8) * 1.5 * .pi)) * max(0, 1 - age * 1.8)
        brush.shadow(x: x, y: y, up: up, halfWidth: 2.2, strength: 0.8)
        brush.figure(at: drop.position, up: up) { figure in
            switch drop.kind {
            case .gold(let amount):
                figure.drawAsOutline(Ink(0xFFC83A))
                if amount > 6 { paintCoin(x: 1.9, up: 3.4, turn: clock * 4 + x + 1, on: &figure) }
                paintCoin(x: 0, up: 1.9, turn: clock * 4 + x, on: &figure)
            case .heart:
                let pink = Ink(0xFF6FA5)
                figure.drawAsOutline(pink)
                figure.glow(0, 2.2, radius: 6, pink, 0.4)
                figure.shape([(0, 0), (-2.2, 2.2), (-2.3, 3.7), (-1.1, 4.4), (0, 3.4), (1.1, 4.4), (2.3, 3.7), (2.2, 2.2)], .round(pink))
            case .coffee:
                figure.line([(1.5, 2.9), (2.9, 2.7), (2.7, 1.1), (1.4, 1)], isSmooth: true, width: 1.1, figure.edge)
                figure.line([(1.5, 2.9), (2.9, 2.7), (2.7, 1.1), (1.4, 1)], isSmooth: true, width: 0.5, tone.gray(0.95))
                figure.shape([(-1.8, 3.6), (1.8, 3.6), (1.4, 0.2), (-1.4, 0.2)], .solid(Ink(0xEDEFF6)))
                figure.oval(0, 3.6, 1.6, 0.45, .flat(Ink(0x5A3420)), weight: 0.2)
                figure.line([(-0.4, 4.6), (0.3, 5.5 + sin(clock * 4) * 0.2), (-0.3, 6.6)], isSmooth: true, width: 0.35, .white, opacity: 0.5)
            }
        }
    }

    /// It spins, so it is as wide as its turn lets you see.
    private func paintCoin(x: Double, up: Double, turn: Double, on figure: inout Figure) {
        let half = max(0.35, abs(cos(turn)) * 1.8), gold = Ink(0xFFC83A)
        figure.oval(x, up, half, 1.8, .round(gold), weight: 0.35)
        if half > 0.9 { figure.write("$", x, up, size: 1.5, gold.shaded(0.6)) }
    }

    private func paint(_ effect: Effect, with brush: inout Brush) {
        EffectArt(effect: effect, age: effect.age(at: clock)).paint(with: &brush)
    }
}

private extension Effect {
    var isOnGround: Bool {
        if case .ripple = kind { return true }
        return false
    }
}
