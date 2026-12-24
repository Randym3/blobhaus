import Foundation

/// The stage of a fight and everybody on it. The bars and menus are in BattleDisplay.
struct BattlePainter {
    let battle: Battle

    private var clock: Double { battle.clock }

    func paint(with brush: inout Brush, scenery: Scenery) {
        brush.with(colorfulness: Calm.places) { scenery.paintMovingParts(with: &$0, clock: clock, passers: [], lastRow: BattleDisplay.panelTop) }
        for effect in battle.effects where effect.isFlat { paint(effect, with: &brush) }

        let figures = battle.fighters.filter { $0.isStanding || $0.isHero }.map { ($0, battle.stance(of: $0)) }
        for (fighter, _) in figures { paintTile(under: fighter, in: scenery, with: &brush) }
        for (fighter, stance) in figures.sorted(by: { $0.1.position.y < $1.1.position.y }) {
            if fighter.isHero { paintHero(fighter, stance, with: &brush) } else { paintFoe(fighter, stance, with: &brush) }
        }
        if case .acting(let performance) = battle.phase {
            paintFlight(of: performance, with: &brush)
            paintHint(for: performance, with: &brush)
        }
        for effect in battle.effects where !effect.isFlat { paint(effect, with: &brush) }
        if let aiming = battle.aiming { paintArrow(over: battle[aiming.target], with: &brush) }
    }

    private func paint(_ effect: Effect, with brush: inout Brush) { EffectArt(effect: effect, age: effect.age(at: clock), numberSize: 1.7).paint(with: &brush) }

    /// A lit spot to stand on, brighter for whoever's turn it is.
    private func paintTile(under fighter: Fighter, in scenery: Scenery, with brush: inout Brush) {
        var isActing = false
        switch battle.phase {
        case .acting(let performance): isActing = performance.actor == fighter.id
        case .choosing: isActing = fighter.isHero
        default: break
        }
        let radius = fighter.isBoss ? 18.0 : 10, x = fighter.home.x, y = fighter.home.y, color = isActing ? brush.tone.fire : Ink(0x9FB0D8)
        func disc(_ reach: Double, down: Double = 0) -> [(Double, Double)] { ovalPoints(x: x, y: y + down, halfWidth: radius * reach, halfHeight: radius * reach * 0.24) }
        let name = "tile \(battle.place) \(radius) \(isActing)"
        brush.stamp(name, left: x - radius - 1, top: y - radius * 0.26, right: x + radius + 1, bottom: y + radius * 0.27 + 1) { brush in
            // A low stone plate with a lit rim.
            brush.shape(disc(1.06, down: 0.75), isSmooth: true, .flat(brush.tone.shadow, 0.5))
            brush.shape(disc(1, down: 0.4), isSmooth: true, .down(scenery.land.slab.shaded(0.3), scenery.land.slab.shaded(0.65)))
            brush.shape(disc(1), isSmooth: true, .down(scenery.land.slab.shaded(0.2), scenery.land.slab.lit(0.12)))
            brush.line(disc(0.9), isSmooth: true, isClosed: true, width: isActing ? 0.6 : 0.3, color, opacity: isActing ? 0.95 : 0.4)
            if isActing { brush.shape(disc(0.88), isSmooth: true, .rings([.init(color, 0), .init(color, 0.28, at: 1)])) }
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
        brush.glow(x: stance.position.x, y: stance.position.y, up: stance.up + 6, radius: 15, color, 0.25)
        for (part, width) in [(0, 0.7), (1, 0.35)] {
            brush.lines((0..<7).map { index in
                let age = (clock * 1.4 + Double(index * 2 + part) / 14).truncatingRemainder(dividingBy: 1), x = stance.position.x + (Double((index * 10 + part * 5) % 14) - 6.5) * 1.2
                let y = stance.position.y - (stance.up + age * 14) / 2
                return [Position(x: x, y: y), Position(x: x, y: y - 1.6 * (1 - age))]
            }, width: width, color.lit(0.2), opacity: 0.8)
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
        if enemy.isHacker {
            var art = GunslingerArt(look: .hacker(enemy.id, brush.tone), position: position, velocity: stance.velocity, turn: Heading(-0.85, 0.4), aim: Heading(-1, 0.04), clock: clock)
            art.arrival = arrival
            art.up = stance.up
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
            art.up = stance.up
            art.paint(with: &brush, at: position)
        }
    }

    // MARK: Things in the air

    private func paintFlight(of performance: Performance, with brush: inout Brush) {
        guard let next = performance.next, let until = performance.untilNext(at: clock) else { return }
        let actor = battle[performance.actor]
        if performance.action.style == .shoot { return brush.with(colorfulness: Calm.alarms) { paintAim(of: actor, with: &$0) } }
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
            FireballArt(clock: clock).paint(with: &brush, x: spot.x, y: spot.y, up: 6, back: Heading(back, 0))
        case .spell(nil):
            let color = Ink(0xB79CFF)
            brush.glow(x: spot.x, y: spot.y, up: 6, radius: 16, color, 0.7)
            for index in (0..<7).reversed() {
                let tail = Double(index), half = 1.9 - tail * 0.22
                brush.shape(ovalPoints(x: spot.x + back * tail * 1.5, y: spot.y - (6 + sin(clock * 20 + tail) * tail * 0.16) / 2, halfWidth: half, halfHeight: half / 2), isSmooth: true, index == 0 ? .round(color.lit(0.3)) : .flat(color), opacity: 1 - tail / 8)
            }
            brush.write("@", x: spot.x, y: spot.y, up: 6, size: 1.5, .white)
        case .meteor:
            let up = 6 + (1 - share) * 50, x = target.home.x - (1 - share) * 30
            brush.shadow(x: target.home.x, y: target.home.y, halfWidth: 4 + share * 8, strength: share)
            FireballArt(clock: clock, size: 2.1).paint(with: &brush, x: x, y: target.home.y, up: up, back: Heading(-0.55, -0.84))
            brush.figure(at: Position(x: x, y: target.home.y), up: up - 3.4) { figure in
                figure.shape([(-3.2, 1.6), (-1.8, 0.2), (1.2, 0), (3.2, 1.8), (3.4, 4.4), (1.6, 6.4), (-1.4, 6.6), (-3.4, 4.6)], .solid(Ink(0x6E5A5A)))
                for (across, high, size) in [(-1.2, 4.4, 0.9), (1.4, 2.4, 0.7), (1.2, 5, 0.5)] { figure.oval(across, high, size, size * 0.85, .flat(Ink(0x3A2A2E)), weight: 0) }
            }
        case .knives:
            brush.figure(at: spot, up: 6) { figure in
                figure.shape([(-0.4, -0.5), (3.2, -0.35), (4.4, 0), (3.2, 0.35), (-0.4, 0.5)], .down(.white, Ink(0x8E9AB4)), weight: 0.3)
                figure.bar([(-2.4, 0), (-0.5, 0)], width: 0.6, Ink(0x3FE0C5), weight: 0.25)
            }
            brush.line([(spot.x - 9, spot.y - 3), (spot.x - 3, spot.y - 3)], width: 0.4, .white, opacity: 0.4)
        case .hurl(let letters):
            brush.shadow(x: spot.x, y: spot.y, up: arc, halfWidth: 3)
            brush.writeBold(letters, x: spot.x, y: spot.y, up: arc, size: 1.9, tone.gray(1))
        case .spell(.ice), .spell(.lightning):
            // A small cloud over the target before it strikes.
            let isIce = style == .spell(.ice), color = isIce ? Ink(0xA9D8EE) : Ink(0x68728F)
            let puffs: [(across: Double, up: Double, half: Double)] = [(-6, 19, 3.6), (-2, 20.4, 4.4), (3, 20.2, 4.2), (6.6, 19, 3.2), (0.4, 18.6, 4.6)]
            brush.ovals(puffs.map { puff in
                let sway = sin(clock * 3 + puff.across) * 0.5
                return Oval(x: target.home.x + puff.across + sway, y: target.home.y - puff.up / 2, halfWidth: puff.half, halfHeight: puff.half * 0.36)
            }, .down(color.lit(0.35), color.shaded(0.35)))
            brush.letters { strokes in
                for index in 0..<7 {
                    let sway = sin(clock * 9 + Double(index) * 2.4)
                    strokes.put(UInt8(ascii: "*"), x: target.home.x + Double(index) * 2.2 - 6.6 + sway, y: target.home.y, up: 16 + sway * 0.6, size: 1.1, isIce ? .white : tone.fire)
                }
            }
        case .slash, .smash, .gather, .shoot, .quake: break
        }
    }

    /// A steady red line. It doesn't tell when the shot comes, only the hint does.
    private func paintAim(of foe: Fighter, with brush: inout Brush) {
        let start = Position(x: foe.home.x - 12, y: foe.home.y), end = battle.hero.home
        let red = Ink(0xFF4B4B), tip = (end.x + 6, end.y - 2.8), muzzle = (start.x, start.y - 2.8)
        brush.line([muzzle, tip], width: 0.8, red, opacity: 0.2)
        brush.line([muzzle, tip], width: 0.25, red, opacity: 0.85)
        brush.shape(ovalPoints(x: tip.0, y: tip.1, halfWidth: 0.8, halfHeight: 0.4), isSmooth: true, .flat(red))
    }

    // MARK: Timing

    /// One still circle around whoever is about to be hit. It is there for a moment, and then it's up to you.
    private func paintHint(for performance: Performance, with brush: inout Brush) {
        guard performance.action.isAttack, performance.isHinting(at: clock, window: battle.difficulty.timingWindow), let id = performance.next?.targets.first else { return }
        let target = battle[id]
        guard target.isStanding else { return }
        let radius = target.isBoss ? 14.0 : 10, middle = target.isBoss ? 9.0 : 6
        let ring = ovalPoints(x: target.home.x, y: target.home.y - middle / 2, halfWidth: radius, halfHeight: radius / 2)
        brush.line(ring, isSmooth: true, isClosed: true, width: 1.7, brush.tone.shadow, opacity: 0.6)
        brush.line(ring, isSmooth: true, isClosed: true, width: 0.9, brush.tone.fire)
    }

    private func paintArrow(over foe: Fighter, with brush: inout Brush) {
        let up = (foe.isBoss ? 26 : 21) + abs(sin(clock * 5)) * 2
        let color = brush.tone.fire
        brush.figure(at: foe.home, up: up - 3) { figure in
            figure.shape([(0, 0), (3.2, 3), (1.3, 3), (1.3, 5.4), (-1.3, 5.4), (-1.3, 3), (-3.2, 3)], .solid(color))
        }
    }
}

private extension Effect {
    var isFlat: Bool {
        if case .ring = kind { return true }
        return false
    }
}
