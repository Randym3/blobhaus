import Foundation

/// What the player does, and what flies or lies around.
extension Quest {
    mutating func moveHero(_ controls: Controls, by seconds: Double) {
        if controls.held.contains(.dash) { startDash() }
        hero.move(controls.heading, by: seconds, now: clock)
        hero.position = hero.isLeaping ? Self.arena.keepInside(hero.position) : pushedOutOfCover(hero.position, radius: Hero.radius)
        hero.recover(by: seconds)
        leaveRipples(at: hero.position, velocity: hero.velocity, seconds: seconds)
        moveCrosshair(controls, by: seconds)
        startAct(controls)
        if hero.cockHammer(now: clock) {
            show(.click, at: hero.position.moved(hero.aim, by: Hero.radius + 3))
            play(.hammer)
            camera.shake(0.24)
        }
        if let act = hero.continueAct(now: clock) { land(act) }
    }

    private mutating func startDash() {
        let before = hero.dashedAt
        hero.dash(now: clock)
        if hero.dashedAt != before { show(.dust, at: hero.position) }
    }

    private mutating func startAct(_ controls: Controls) {
        // A trigger that was pulled just before running dry doesn't have to be let go first.
        let wantsToShoot = controls.held.contains(.shoot)
        if wantsToShoot { hero.start(.shoot, toward: crosshair, now: clock) }
        if controls.held.contains(.reload) || (wantsToShoot && hero.rounds == 0) {
            if hero.act == nil, hero.rounds < Hero.chambers { play(.lid) }
            hero.start(.reload, toward: crosshair, now: clock)
        }
        for (key, slot) in [(Controls.Key.strike, Power.Slot.strike), (.first, .first), (.second, .second), (.finale, .finale)] where controls.held.contains(key) {
            start(hero.gear.heroClass.power(in: slot))
        }
    }

    private mutating func land(_ act: Act) {
        switch act.kind {
        case .shoot: shootRevolver()
        case .reload: dropShells()
        case .power(let power): land(power, act)
        }
    }

    // MARK: Aiming

    /// Follows the mouse. Without a mouse, it glides to the nearest foe that can be hit.
    private mutating func moveCrosshair(_ controls: Controls, by seconds: Double) {
        if let pointer = controls.pointer {
            crosshair = camera.place(under: pointer, at: clock)
        } else {
            let resting = hero.position.moved(hero.isGunOut(at: clock) ? hero.aim : hero.facing, by: 22)
            crosshair = crosshair.moved(toward: bestTarget?.position ?? resting, by: 260 * seconds)
        }
        let heading = hero.position.heading(to: crosshair)
        if heading != .still { hero.aim(heading) }
    }

    private var bestTarget: Foe? {
        func cost(_ foe: Foe) -> Double {
            let isAhead = hero.facing.agreement(with: hero.position.heading(to: foe.position)) > 0
            return foe.position.distance(to: hero.position) + (canShoot(foe) ? 0 : 60) + (isAhead ? 0 : 20)
        }
        return foes
            .filter { $0.isAwake && $0.hasArrived(at: clock) && $0.position.distance(to: hero.position) < 100 }
            .min { cost($0) < cost($1) }
    }

    /// Whether a bullet fired now would reach it.
    func canShoot(_ foe: Foe) -> Bool {
        var ignored: Set<Cover.ID> = []
        if let heroCover { ignored.insert(heroCover.id) }
        if let gunfight = foe.gunfight, gunfight.isPeeking, let cover = gunfight.cover { ignored.insert(cover) }
        return !isBlocked(from: hero.position, to: foe.position, ignoring: ignored)
    }

    // MARK: Attacks

    private mutating func shootRevolver() {
        hero.face(hero.aim)
        let muzzle = hero.position.moved(hero.aim, by: Hero.radius + 4)
        show(.muzzle(hero.aim, isEvil: false), at: muzzle)
        for step in 0..<3 { show(.smoke, at: muzzle.moved(hero.aim, by: Double(step) * 1.6)) }
        camera.shake(0.6)
        play(.shot)
        switch gunshot(from: hero.position, hero.aim, at: .foes, ignoring: heroCover?.id) {
        case .foe(let index, let spot):
            show(.impact, at: spot)
            hurt(index, hero.gear.revolverDamage * hero.takeAdvantage(now: clock), push: 5)
            freeze(for: 0.06)
        case .cover(let spot): show(.chips(hero.aim.reversed), at: spot)
        case .hero, .nothing: break
        }
    }

    private mutating func dropShells() {
        for index in 0..<Hero.chambers {
            show(.shell(toLeft: hero.aim.x > 0), at: hero.position.moved(hero.aim, by: 3 + Double(index) * 0.7))
        }
    }

    /// Keyboards only point eight ways, so a swing leans toward an enemy that is roughly ahead.
    mutating func faceNearestFoe(within distance: Double) {
        let ahead = foes.filter { foe in
            foe.position.distance(to: hero.position) < distance + foe.radius(at: clock)
                && hero.facing.agreement(with: hero.position.heading(to: foe.position)) > 0.55
        }
        if let nearest = ahead.min(by: { $0.position.distance(to: hero.position) < $1.position.distance(to: hero.position) }) {
            hero.face(hero.position.heading(to: nearest.position))
        }
    }

    // MARK: Shots

    mutating func moveShots(by seconds: Double) {
        var flying: [Shot] = []
        let moving = shots
        shots = []
        for var shot in moving {
            shot.position = shot.position.moved(shot.heading, by: shot.speed * seconds)
            if !land(shot) { flying.append(shot) }
        }
        shots = flying + shots
    }

    /// Returns false while the shot is still in the air.
    private mutating func land(_ shot: Shot) -> Bool {
        if isCovered(shot.position, from: shot.isFromHero ? .foes : .hero, ignoring: shot.ignoredCover), !shot.kind.fliesOverCover {
            show(.chips(shot.heading.reversed), at: shot.position)
            if shot.kind == .fireball { explode(shot) }
            return true
        }
        if shot.isReturned || shot.kind == .knife {
            guard let index = foes.firstIndex(where: { isHit($0, by: shot) }) else { return !isInArena(shot) }
            show(.impact, at: shot.position)
            hurt(index, shot.damage, push: 3)
            return true
        }
        switch shot.kind {
        case .knife: break
        case .fireball:
            guard foes.contains(where: { isHit($0, by: shot) }) || !isInArena(shot) else { break }
            explode(shot)
            return true
        case .invite, .brick, .venom, .spam, .minute:
            let isHit = shot.position.distance(to: hero.position) < Hero.radius + Shot.radius - 1.5
            guard isHit, !hero.isDashing(at: clock) else { break }
            if hurtHero(shot.damage, from: shot.position.moved(shot.heading.reversed, by: 8)) == .bounced {
                var back = shot
                back.sendBack(toward: hero.aim, damage: hero.gear.firstDamage)
                fire(back)
                return true
            }
            if shot.kind == .invite { hero.slowDown(until: clock + 1.5) }
            return true
        }
        return !isInArena(shot)
    }

    private func isHit(_ foe: Foe, by shot: Shot) -> Bool {
        foe.hasArrived(at: clock) && foe.position.distance(to: shot.position) < foe.radius(at: clock) + Shot.radius
    }

    private func isInArena(_ shot: Shot) -> Bool { Self.arena.keepInside(shot.position) == shot.position }

    private mutating func explode(_ shot: Shot) {
        let blast = 11 + hero.gear.firstDamage * 0.1
        show(.blast(radius: blast), at: shot.position)
        camera.shake(0.4)
        play(.fire)
        for index in foes.indices where foes[index].position.distance(to: shot.position) < blast + foes[index].radius(at: clock) {
            hurt(index, shot.damage, push: 3)
        }
    }

    // MARK: Water

    /// A ring now and then, more often when somebody hurries.
    mutating func leaveRipples(at position: Position, velocity: Velocity, seconds: Double) {
        guard velocity.speed > 4, place.pools.contains(where: { $0.contains(position) }) else { return }
        if Double.random(in: 0..<1, using: &dice) < velocity.speed * 0.13 * seconds { show(.ripple, at: position) }
    }

    // MARK: Loot

    mutating func collectDrops(by seconds: Double) {
        let pull = 26.0, reach = 6.0
        for index in drops.indices where drops[index].position.distance(to: hero.position) < pull {
            drops[index].position = drops[index].position.moved(toward: hero.position, by: 60 * seconds)
        }
        for drop in drops where drop.position.distance(to: hero.position) < reach { take(drop) }
        drops.removeAll { $0.position.distance(to: hero.position) < reach || clock - $0.droppedAt > Drop.lifetime }
    }

    private mutating func take(_ drop: Drop) {
        let above = Position(x: hero.position.x, y: hero.position.y - 6)
        switch drop.kind {
        case .gold(let amount):
            haul.gold += amount
            events.append(.gold(amount))
            play(.item)
            show(.number("+\(amount)g", .gold), at: above)
        case .heart:
            hero.heal(25)
            play(.heal)
            show(.number("+25", .healing), at: above)
        case .coffee:
            hero.refocus(40)
            show(.number("focus!", .healing), at: above)
        }
    }

    enum Blow { case missed, landed, bounced }

    /// `source` is where it comes from, because a shield only covers one side.
    @discardableResult
    mutating func hurtHero(_ damage: Double, from source: Position) -> Blow {
        guard !hero.isSafe(at: clock) else { return .missed }
        if hero.isGuarding(at: clock), hero.aim.agreement(with: hero.position.heading(to: source)) > -0.2 {
            show(.clang(hero.aim), at: hero.position.moved(hero.aim, by: Hero.radius + 2))
            camera.shake(0.3)
            return .bounced
        }
        hero.hurt(damage, now: clock)
        camera.shake(0.5)
        play(.hurt)
        show(.number("-\(Int(damage))", .pain), at: Position(x: hero.position.x, y: hero.position.y - 6))
        return .landed
    }
}
