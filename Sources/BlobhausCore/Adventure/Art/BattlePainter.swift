import Foundation

/// The stage of a fight and everybody on it. The bars and menus are in BattleDisplay.
struct BattlePainter {
    let battle: Battle

    private var clock: Double { battle.clock }

    func paint(with brush: inout Brush, scenery: Scenery) {
        scenery.paintMovingParts(with: &brush, clock: clock, passers: [])
        for effect in battle.effects where effect.isFlat { paint(effect, with: &brush) }

        let figures = battle.fighters.filter { $0.isStanding || $0.isHero }.map { ($0, battle.stance(of: $0)) }
        for (fighter, stance) in figures.sorted(by: { $0.1.position.y < $1.1.position.y }) {
            paintTile(under: fighter, with: &brush)
            if fighter.isHero { paintHero(fighter, stance, with: &brush) } else { paintFoe(fighter, stance, with: &brush) }
        }
        if case .acting(let performance) = battle.phase {
            paintFlight(of: performance, with: &brush)
            paintTimingRing(for: performance, with: &brush)
        }
        for effect in battle.effects where !effect.isFlat { paint(effect, with: &brush) }
        if let aiming = battle.aiming { paintArrow(over: battle[aiming.target], with: &brush) }
    }

    private func paint(_ effect: Effect, with brush: inout Brush) { EffectArt(effect: effect, age: effect.age(at: clock), numberSize: 1.7).paint(with: &brush) }

    /// A lit spot to stand on, brighter for whoever's turn it is.
    private func paintTile(under fighter: Fighter, with brush: inout Brush) {
        var isActing = false
        switch battle.phase {
        case .acting(let performance): isActing = performance.actor == fighter.id
        case .choosing: isActing = fighter.isHero
        default: break
        }
        let radius = fighter.isBoss ? 18.0 : 10
        brush.letters { strokes in
            for step in 0..<Int(radius * 3) where step % 3 != 2 {
                let angle = Double(step) / (radius * 3) * 2 * .pi + (isActing ? clock * 0.8 : 0)
                strokes.put(UInt8(ascii: isActing ? "=" : "."), x: fighter.home.x + cos(angle) * radius, y: fighter.home.y + sin(angle) * radius * 0.36, size: 0.8, isActing ? strokes.tone.fire : strokes.gray(0.35))
            }
        }
    }

    // MARK: The hero

    private func paintHero(_ hero: Fighter, _ stance: Battle.Stance, with brush: inout Brush) {
        var art = HeroArt(heroClass: battle.heroClass, position: stance.position, up: stance.up, velocity: stance.velocity, clock: clock)
        art.isHurt = clock - hero.hurtAt < 0.12
        if stance.velocity.x < 0 { art.turn = Heading(-0.9, 0.4) }
        art.pose = pose(of: hero, stance)
        if hero.has(.strong) || hero.has(.quick) || hero.has(.tough) { paintAura(of: hero, at: stance, with: &brush) }
        art.paint(with: &brush)
    }

    private func pose(of hero: Fighter, _ stance: Battle.Stance) -> HeroArt.Pose {
        if !hero.isStanding { return .fainted }
        if case .won = battle.phase { return .cheering }
        if hero.isGuarding || clock - hero.blockedAt < 0.35 { return .guarding }
        guard case .acting(let performance) = battle.phase else { return .standing }
        if performance.actor != hero.id {
            // Lifts its guard as soon as the button was pressed in time.
            return performance.next?.isTimed == true ? .guarding : .standing
        }
        if stance.sinceStrike < 0.22 { return .striking(stance.sinceStrike / 0.22) }
        guard performance.next != nil else { return .standing }
        switch performance.action.style {
        case .gather, .spell, .meteor: return .casting(stance.windUp)
        default: return .windingUp(stance.windUp)
        }
    }

    private func paintAura(of fighter: Fighter, at stance: Battle.Stance, with brush: inout Brush) {
        let color = fighter.has(.tough) ? brush.tone.shield : (fighter.has(.strong) || fighter.has(.charged) ? brush.tone.danger : brush.tone.fire)
        brush.letters { strokes in
            for index in 0..<14 {
                let age = (clock * 1.4 + Double(index) / 14).truncatingRemainder(dividingBy: 1)
                let side = Double((index * 5) % 14) - 6.5
                strokes.put(UInt8(ascii: age < 0.5 ? "|" : "'"), x: stance.position.x + side * 1.2, y: stance.position.y, up: stance.up + age * 14, size: 1.1 - age * 0.4, color)
            }
        }
    }

    // MARK: Foes

    private func paintFoe(_ foe: Fighter, _ stance: Battle.Stance, with brush: inout Brush) {
        guard let enemy = foe.enemy else { return }
        // Fades and shakes when it gathers power, so you know what is coming.
        var position = stance.position
        if foe.has(.charged) {
            position.x += sin(clock * 40) * 0.3
            paintAura(of: foe, at: stance, with: &brush)
        }
        let isHit = clock - foe.hurtAt < 0.12
        let arrival = min(1, max(0.05, (clock - foe.arrivedAt) / 0.45))
        // Jumping moves the drawing up. The shadow stays.
        brush.letters { strokes in
            for step in -5...5 { strokes.put(UInt8(ascii: "_"), x: position.x + Double(step) * (foe.isBoss ? 2.2 : 1.1), y: position.y - 0.1, size: 0.9, strokes.gray(0.16)) }
        }
        position.y -= stance.up / 2
        if enemy.isHacker {
            var art = GunslingerArt(look: .hacker(enemy.id, brush.tone), position: position, velocity: stance.velocity, turn: Heading(-0.85, 0.4), aim: Heading(-1, 0.04), clock: clock)
            art.arrival = arrival
            art.isHit = isHit
            if case .acting(let performance) = battle.phase, performance.actor == foe.id, performance.action.style == .shoot {
                art.raise = min(1, (clock - performance.startedAt) / 0.3)
                art.sinceShot = stance.sinceStrike
            }
            art.paint(with: &brush)
        } else {
            var art = EnemyArt(enemy: enemy, clock: clock + Double(foe.id) * 0.37, velocity: stance.velocity)
            // Crouches before it jumps at you.
            art.growth = (foe.isBoss ? 1.1 : 1.35) * (1 + 0.1 * stance.windUp)
            art.isHit = isHit
            art.isFaint = foe.has(.elusive)
            art.arrival = arrival
            art.paint(with: &brush, at: position)
        }
    }

    // MARK: Things in the air

    private func paintFlight(of performance: Performance, with brush: inout Brush) {
        guard let next = performance.next, let until = performance.untilNext(at: clock) else { return }
        let actor = battle[performance.actor]
        if performance.action.style == .shoot { return paintAim(of: actor, isLocked: until < 0.3, with: &brush) }
        guard until < performance.flight else { return }
        let share = 1 - until / performance.flight
        for id in next.targets {
            let target = battle[id]
            guard target.isStanding else { continue }
            let start = Position(x: actor.home.x + (actor.isHero ? 9 : -8), y: actor.home.y)
            let spot = Position(x: start.x + (target.home.x - start.x) * share, y: start.y + (target.home.y - start.y) * share)
            paintThing(performance.action.style, at: spot, share: share, isFromHero: actor.isHero, target: target, with: &brush)
        }
    }

    private func paintThing(_ style: Action.Style, at spot: Position, share: Double, isFromHero: Bool, target: Fighter, with brush: inout Brush) {
        let tone = brush.tone, arc = 6 + sin(share * .pi) * 6, back = isFromHero ? -1.0 : 1
        switch style {
        case .spell(.fire):
            brush.glow(x: spot.x, y: spot.y, up: 6, radius: 20, tone.ember, 0.6)
            brush.letters { strokes in
                for index in 0..<30 {
                    let tail = Double(index / 3), wobble = sin(clock * 30 + Double(index)) * 0.5
                    strokes.put(Array("@##**+^..".utf8)[min(8, index / 3)], x: spot.x + back * tail * 1.2, y: spot.y, up: 6 + (Double(index % 3) - 1) * (1.6 - tail * 0.1) + wobble, size: 1.6 - tail * 0.1, index < 12 ? tone.fire : tone.ember)
                }
            }
        case .spell(nil):
            brush.glow(x: spot.x, y: spot.y, up: 6, radius: 14, tone.tint(Ink(0xB79CFF)), 0.5)
            brush.letters { strokes in
                for index in 0..<12 {
                    let tail = Double(index)
                    strokes.put(UInt8(ascii: index < 3 ? "@" : "*"), x: spot.x + back * tail * 0.9, y: spot.y, up: 6 + sin(clock * 20 + tail) * tail * 0.12, size: 1.4 - tail * 0.07, tone.tint(Ink(0xB79CFF), 1 - tail / 14))
                }
            }
        case .meteor:
            let up = 6 + (1 - share) * 50, x = target.home.x - (1 - share) * 30
            brush.glow(x: x, y: target.home.y, up: up, radius: 26, tone.ember, 0.7)
            brush.letters { strokes in
                for index in 0..<60 {
                    let tail = Double(index / 6)
                    let side = (Double(index % 6) - 2.5) * (1.4 - tail * 0.08)
                    strokes.put(Array("@@##%**+^.".utf8)[index / 6], x: x - tail * 1.1 + side * 0.8, y: target.home.y, up: up + tail * 1.7 + side * 0.6, size: 1.7 - tail * 0.1, index < 18 ? tone.gray(0.8) : (index < 40 ? tone.fire : tone.ember))
                }
            }
        case .knives:
            brush.letters { strokes in
                let codes = Array("--=>".utf8)
                for (index, code) in codes.enumerated() { strokes.put(code, x: spot.x + Double(index) - 2, y: spot.y, up: 6, size: 1.4, tone.gray(1)) }
            }
        case .hurl(let letters):
            brush.write(letters, x: spot.x, y: spot.y, up: arc, size: 1.7, tone.gray(1))
        case .spell(.ice), .spell(.lightning):
            // Gathers over the target before it strikes.
            let color = tone.tint(style == .spell(.ice) ? Ink(0x9BE4FF) : Ink(0xF4F4F6))
            brush.letters { strokes in
                for index in 0..<16 {
                    let angle = Double(index) / 16 * 2 * .pi + clock * 7
                    strokes.put(UInt8(ascii: "*"), x: target.home.x + cos(angle) * 14 * (1 - share), y: target.home.y, up: 6 + sin(angle) * 12 * (1 - share), size: 0.7 + share, color)
                }
            }
        case .slash, .smash, .gather, .shoot, .quake: break
        }
    }

    /// A red line that blinks when the shot is about to come.
    private func paintAim(of foe: Fighter, isLocked: Bool, with brush: inout Brush) {
        guard !isLocked || Int(clock * 24) % 2 == 0 else { return }
        let start = Position(x: foe.home.x - 12, y: foe.home.y), end = battle.hero.home
        brush.letters { strokes in
            for step in 0..<22 {
                let share = (Double(step) + (clock * 3).truncatingRemainder(dividingBy: 1)) / 22
                strokes.put(UInt8(ascii: "."), x: start.x + (end.x + 6 - start.x) * share, y: start.y + (end.y - start.y) * share, up: 5.6, size: 1.3, isLocked ? strokes.tone.danger : strokes.tone.tint(Ink(0xFF4B4B), 0.7))
            }
        }
    }

    // MARK: Timing

    /// Closes around whoever is about to be hit. Yellow means now.
    private func paintTimingRing(for performance: Performance, with brush: inout Brush) {
        guard performance.action.isAttack, let next = performance.next, let until = performance.untilNext(at: clock), until < 0.65, let id = next.targets.first else { return }
        let target = battle[id]
        guard target.isStanding else { return }
        let isNow = until <= battle.difficulty.timingWindow
        let tone = brush.tone
        let color = next.isSpoiled ? tone.gray(0.3) : (next.isTimed ? tone.shield : (isNow ? tone.fire : tone.gray(0.6)))
        let radius = 8 + (next.isTimed ? 0 : until * 24), middle = target.isBoss ? 9.0 : 6
        brush.letters { strokes in
            for step in 0..<36 {
                let angle = Double(step) / 36 * 2 * .pi
                strokes.put(ShieldArt.stroke(at: angle), x: target.home.x + cos(angle) * radius, y: target.home.y, up: middle + sin(angle) * radius, size: isNow || next.isTimed ? 1.25 : 0.9, color)
            }
        }
        if isNow, !next.isSpoiled, !next.isTimed { brush.write("!", x: target.home.x, y: target.home.y, up: middle + 13, size: 3, tone.fire) }
    }

    private func paintArrow(over foe: Fighter, with brush: inout Brush) {
        let up = (foe.isBoss ? 23 : 15) + abs(sin(clock * 5)) * 2
        brush.letters { strokes in
            for (row, codes) in ["#####", "###", "#"].enumerated() {
                for index in 0..<codes.count {
                    strokes.put(UInt8(ascii: "V"), x: foe.home.x + (Double(index) - Double(codes.count - 1) / 2) * 1.1, y: foe.home.y, up: up - Double(row) * 1.4, size: 1.2, strokes.tone.fire)
                }
            }
        }
    }
}

private extension Effect {
    var isFlat: Bool {
        if case .ring = kind { return true }
        return false
    }
}
