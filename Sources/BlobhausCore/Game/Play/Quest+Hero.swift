import Foundation

/// What the player does, and what flies or lies around.
extension Quest {
    mutating func moveHero(_ controls: Controls, by seconds: Double) {
        if controls.held.contains(.dash) { startDash() }
        hero.move(controls.heading, by: seconds, now: clock)
        hero.position = pushedOutOfCover(hero.position, radius: Hero.radius)
        hero.recover(by: seconds)
        leaveRipples(at: hero.position, velocity: hero.velocity, seconds: seconds)
        moveCrosshair(controls, by: seconds)
        startAct(controls)
        if hero.cockHammer(now: clock) {
            show(.click, at: hero.position.moved(hero.aim, by: Hero.radius + 3))
            camera.shake(0.24)
        }
        if let kind = hero.continueAct(now: clock) { land(kind) }
    }

    private mutating func startDash() {
        let before = hero.dashedAt
        hero.dash(now: clock)
        if hero.dashedAt != before { show(.dust, at: hero.position) }
    }

    private mutating func startAct(_ controls: Controls) {
        let wantsToShoot = controls.held.contains(.shoot)
        if wantsToShoot { hero.start(.shoot, now: clock) }
        if controls.held.contains(.reload) || (wantsToShoot && hero.rounds == 0) { hero.start(.reload, now: clock) }
        if controls.held.contains(.sword) { hero.start(.sword, now: clock) }
        if controls.held.contains(.fireball) { hero.start(.fireball, now: clock) }
        let isAnyoneNear = foes.contains { $0.position.distance(to: hero.position) < 70 && $0.canBeHurt(at: clock) }
        if controls.held.contains(.lightning) && isAnyoneNear { hero.start(.lightning, now: clock) }
    }

    private mutating func land(_ kind: Act.Kind) {
        switch kind {
        case .shoot: shootRevolver()
        case .reload: dropShells()
        case .sword: swingSword()
        case .fireball: throwFireball()
        case .lightning: callLightning()
        }
    }

    // MARK: Aiming

    /// Follows the mouse. Without a mouse, it glides to the nearest foe that can be hit.
    private mutating func moveCrosshair(_ controls: Controls, by seconds: Double) {
        if let pointer = controls.pointer {
            // The mouse points at bodies, and those are above the feet that count.
            let spot = camera.place(under: pointer)
            crosshair = Position(x: spot.x, y: spot.y + 2.75)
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
        switch gunshot(from: hero.position, hero.aim, at: .foes, ignoring: heroCover?.id) {
        case .foe(let index, let spot):
            show(.impact, at: spot)
            hurt(index, hero.gear.revolverDamage, push: 5)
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

    private mutating func swingSword() {
        faceNearestFoe(within: Hero.swordReach + 6)
        show(.swing(hero.facing), at: hero.position)
        for index in foes.indices where isInReach(foes[index]) {
            hurt(index, hero.gear.swordDamage, push: 5, shieldBreaking: 2)
        }
    }

    private func isInReach(_ foe: Foe) -> Bool {
        let distance = hero.position.distance(to: foe.position) - foe.radius(at: clock)
        let isInFront = hero.facing.agreement(with: hero.position.heading(to: foe.position)) > 0.1
        return distance < Hero.swordReach && (isInFront || distance < 2)
    }

    private mutating func throwFireball() {
        hero.face(hero.aim)
        fire(Shot(
            kind: .fireball, heading: hero.aim, damage: hero.gear.fireballDamage,
            position: hero.position.moved(hero.aim, by: 6), ignoredCover: heroCover?.id
        ))
        camera.shake(0.15)
    }

    /// Hits the nearest enemy, then jumps from one to the next.
    private mutating func callLightning() {
        var source = hero.position
        var struck: Set<Int> = []
        camera.shake(0.5)
        for _ in 0..<hero.gear.lightningTargets {
            let targets = foes.indices.filter { !struck.contains(foes[$0].id) && foes[$0].canBeHurt(at: clock) }
            guard let nearest = targets.min(by: {
                foes[$0].position.distance(to: source) < foes[$1].position.distance(to: source)
            }), foes[nearest].position.distance(to: source) < 70 else { return }
            let position = foes[nearest].position
            show(.bolt(from: Position(x: position.x + (struck.isEmpty ? 9 : -7), y: 2)), at: position)
            struck.insert(foes[nearest].id)
            source = position
            hurt(nearest, hero.gear.lightningDamage, push: 0)
        }
    }

    /// Keyboards only point eight ways, so a swing leans toward an enemy that is roughly ahead.
    private mutating func faceNearestFoe(within distance: Double) {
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
        if isCovered(shot.position, from: shot.kind.isFromHero ? .foes : .hero, ignoring: shot.ignoredCover) {
            show(.chips(shot.heading.reversed), at: shot.position)
            if shot.kind == .fireball { explode(shot) }
            return true
        }
        switch shot.kind {
        case .fireball:
            guard foes.contains(where: { isHit($0, by: shot) }) || !isInArena(shot) else { break }
            explode(shot)
            return true
        case .invite, .brick, .venom, .spam, .minute:
            let isHit = shot.position.distance(to: hero.position) < Hero.radius + Shot.radius - 1.5
            guard isHit, !hero.isDashing(at: clock) else { break }
            hurtHero(shot.damage)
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
        let blast = hero.gear.fireballBlast
        show(.blast(radius: blast), at: shot.position)
        camera.shake(0.4)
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
            show(.number("+\(amount)g", .gold), at: above)
        case .heart:
            hero.heal(25)
            show(.number("+25", .healing), at: above)
        case .coffee:
            hero.refocus(40)
            show(.number("focus!", .healing), at: above)
        }
    }

    mutating func hurtHero(_ damage: Double) {
        guard !hero.isSafe(at: clock) else { return }
        hero.hurt(damage, now: clock)
        camera.shake(0.5)
        show(.number("-\(Int(damage))", .pain), at: Position(x: hero.position.x, y: hero.position.y - 6))
    }
}
