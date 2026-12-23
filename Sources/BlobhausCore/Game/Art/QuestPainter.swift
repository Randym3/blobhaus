import Foundation

extension Quest {
    /// `notice` is a line from home, such as "Mochi needs you".
    public func painted(_ lighting: Lighting = .night, notice: String? = nil) -> QuestFrame {
        let scenery = Scenery.of(place, lighting)
        let tone = Tone.of(lighting)
        let offset = camera.offset(at: clock)
        var brush = Brush(columns: Camera.columns, rows: Camera.rows, tone: tone, offset: offset, zoom: Camera.zoom)

        scenery.paintMovingParts(with: &brush, clock: clock, passers: [hero.position] + foes.filter(\.isAwake).map(\.position))
        for effect in effects where effect.isOnGround { paint(effect, with: &brush) }
        for drop in drops { paint(drop, with: &brush) }

        // Back to front, so whatever stands lower on screen covers what is behind it.
        var figures: [(row: Double, paint: (inout Brush) -> Void)] = covers.map { cover in
            (cover.position.y, { CoverArt(cover: cover, clock: clock).paint(with: &$0) })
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
        return QuestFrame(backdrop: scenery.backdrop, backdropName: scenery.name, offset: offset, zoom: Camera.zoom, front: front)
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
        let isWalkingAway = hero.facing.y < -0.3
        if !isWalkingAway { paintScarf(duck: art.duck, with: &brush) }
        art.paint(with: &brush)
        if isWalkingAway { paintScarf(duck: art.duck, with: &brush) }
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
        let knots = scarf.knots
        brush.letters { strokes in
            for (index, knot) in knots.enumerated().dropFirst() {
                let before = knots[index - 1]
                let thickness = index < 6 ? 2 : 1
                for part in 0..<2 {
                    let share = Double(part) / 2
                    let x = before.x + (knot.x - before.x) * share, y = before.y + (knot.y - before.y) * share
                    for layer in 0..<thickness {
                        strokes.put(UInt8(ascii: "~"), x: x, y: y / 2, up: 6.4 - 2.6 * duck + Double(layer) * 0.8, size: 0.95, index < 7 ? strokes.tone.fire : strokes.tone.ember)
                    }
                }
            }
        }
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
        let spin = clock * 0.6
        brush.letters { strokes in
            for step in 0..<14 {
                let angle = Double(step) / 14 * 2 * .pi + spin
                strokes.put(UInt8(ascii: "o"), x: target.x + cos(angle) * radius, y: target.y, up: 5.5 + sin(angle) * radius, size: 0.5, strokes.gray(strength))
            }
            strokes.put(UInt8(ascii: "."), x: target.x, y: target.y, up: 6.2, size: 0.9, strokes.gray(strength))
        }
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
            paintLane(of: rush, radius: foe.radius(at: clock), from: position, with: &brush)
        }
        if foe.shield.isUp, arrival >= 1 { ShieldArt(foe: foe, clock: clock).paint(with: &brush, at: position) }
        if !foe.enemy.isBoss && foe.health < foe.maxHealth { paintHealth(of: foe, at: position, with: &brush) }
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
        if case .aiming(let start) = gunfight.phase { paintLaser(from: position, gunfight.aim, isLocked: clock - start > difficulty.aimTime - difficulty.lockTime, with: &brush) }
    }

    /// A thin line that shows where the shot will go. It blinks when it is about to.
    private func paintLaser(from position: Position, _ aim: Heading, isLocked: Bool, with brush: inout Brush) {
        guard !isLocked || Int(clock * 24) % 2 == 0 else { return }
        let color = brush.tone.tint(Ink(0xFF4B4B), isLocked ? 1 : 0.75)
        brush.letters { strokes in
            for step in 0..<30 {
                let spot = position.moved(aim, by: 11 + Double(step) * 2.6 + (clock * 9).truncatingRemainder(dividingBy: 2.6))
                strokes.put(UInt8(ascii: "."), x: spot.x, y: spot.y, up: 5.6, size: 1.2, color)
            }
        }
    }

    /// The ground a charging boss is about to cross, as wide as the boss. It blinks once the direction is settled.
    private func paintLane(of rush: Rush, radius: Double, from position: Position, with brush: inout Brush) {
        let isLocked = rush.isLocked(at: clock)
        guard !isLocked || Int(clock * 20) % 2 == 0 else { return }
        let color = isLocked ? brush.tone.danger : brush.tone.tint(Ink(0xFF4B4B), 0.75)
        let edge = ShieldArt.stroke(at: Heading(rush.heading.x, -rush.heading.y).turned(by: .pi / 2).angle + 2 * .pi)
        let length = Rush.speed * Rush.length + radius
        brush.letters { strokes in
            for reach in stride(from: radius, to: length, by: 1.6) {
                let middle = position.moved(rush.heading, by: reach)
                for side in [-1.0, 1] {
                    let spot = middle.moved(rush.heading.turned(by: side * .pi / 2), by: radius)
                    strokes.put(edge, x: spot.x, y: spot.y, size: 1.2, color)
                }
            }
            // Marks that run ahead, so you see which way.
            for reach in stride(from: radius + (clock * 40).truncatingRemainder(dividingBy: 9), to: length, by: 9) {
                let spot = position.moved(rush.heading, by: reach)
                strokes.put(UInt8(ascii: "!"), x: spot.x, y: spot.y, size: 1.8, color)
            }
        }
    }

    private func paintHealth(of foe: Foe, at position: Position, with brush: inout Brush) {
        let width = 9
        let filled = Int((foe.health / foe.maxHealth * Double(width)).rounded(.up))
        brush.write(String(repeating: "=", count: filled) + String(repeating: "-", count: width - filled), x: position.x, y: position.y + 1, size: 0.8, brush.tone.danger)
    }

    // MARK: Shots, loot, and effects

    private func paint(_ shot: Shot, with brush: inout Brush) {
        let position = shot.position.moved(shot.heading, by: shot.speed * unplayedTime)
        // The ground is the position. Shots fly at chest height.
        let up = 5.5, tone = brush.tone
        switch shot.kind {
        case .fireball:
            brush.glow(x: position.x, y: position.y, up: up, radius: 20, tone.ember, 0.6)
            for layer in 0..<3 {
                let wobble = sin(clock * 30 + Double(layer) * 2) * 1.2
                brush.letters { strokes in
                    for (index, code) in Array("###**+^.".utf8).enumerated() {
                        let spot = position.moved(shot.heading.reversed, by: Double(index) * 1.2)
                        let color = index < 3 ? strokes.tone.fire : strokes.tone.ember
                        strokes.put(code, x: spot.x, y: spot.y, up: up + (Double(layer) - 1) * 1.4 + wobble * Double(index) / 8, size: 1.3 - Double(index) * 0.09, color)
                    }
                }
            }
        case .invite: brush.write("[@]", x: position.x, y: position.y, up: up, tone.gray(1))
        case .brick: brush.write("[##]", x: position.x, y: position.y, up: up, tone.gray(0.9))
        case .venom: brush.write("(~)", x: position.x, y: position.y, up: up, tone.tint(Ink(0x9CF06B)))
        case .spam: brush.write("$$", x: position.x, y: position.y, up: up, tone.ember)
        case .minute: brush.write(":59", x: position.x, y: position.y, up: up, tone.danger)
        }
    }

    private func paint(_ drop: Drop, with brush: inout Brush) {
        let age = clock - drop.droppedAt
        if age > Drop.lifetime - 3 && Int(clock * 6) % 2 == 0 { return }
        let x = drop.position.x, y = drop.position.y, tone = brush.tone
        let up = 0.8 + 0.5 * sin(clock * 3 + x) + 5 * abs(cos(min(1, age * 1.8) * 1.5 * .pi)) * max(0, 1 - age * 1.8)
        switch drop.kind {
        case .gold(let amount):
            // A spinning coin.
            let isEdgeOn = abs(sin(clock * 4 + x)) < 0.35
            brush.write(isEdgeOn ? "|" : "($)", x: x, y: y, up: up, tone.fire)
            if amount > 6 { brush.write("($)", x: x + 2, y: y, up: up + 1.6, tone.fire) }
        case .heart: brush.write("<3", x: x, y: y, up: up, tone.tint(Ink(0xFF8AB8)))
        case .coffee: brush.write("c[_]", x: x, y: y, up: up, tone.gray(1))
        }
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
