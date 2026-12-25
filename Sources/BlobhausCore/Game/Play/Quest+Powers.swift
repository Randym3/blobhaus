import Foundation

/// The rogue picks everyone out first, then shoots, one after the other.
struct Deadeye: Sendable {
    /// How fast everything else moves meanwhile.
    static let slowness = 0.16
    static let markTime = 0.09, shotTime = 0.13

    /// Who gets shot, in that order.
    let marks: [Foe.ID]
    var age = 0.0
    var shots = 0

    /// How many marks are on by now.
    var marksShown: Int { min(marks.count, Int(age / Self.markTime) + 1) }
    var firstShotAt: Double { Double(marks.count) * Self.markTime + 0.18 }
    var isOver: Bool { shots >= marks.count }
}

/// What each class can do.
extension Quest {
    static let frostReach = 20.0, slamReach = 19.0, meteorReach = 24.0
    private static let deadeyeReach = 95.0

    mutating func start(_ power: Power) {
        let isAnyoneNear = foes.contains { $0.position.distance(to: hero.position) < Self.deadeyeReach && $0.canBeHurt(at: clock) }
        // Nobody likes to waste these.
        if power == .chainLightning || power == .deadeye, !isAnyoneNear { return }
        var target = crosshair
        if power == .slam {
            let way = hero.position.heading(to: crosshair)
            target = pushedOutOfCover(hero.position.moved(way, by: min(Hero.leapReach, hero.position.distance(to: crosshair))), radius: Hero.radius)
        }
        let wasFree = hero.act == nil
        hero.start(.power(power), toward: Self.arena.keepInside(target), now: clock)
        if wasFree, hero.act?.power == .meteor { play(.charge) }
    }

    mutating func land(_ power: Power, _ act: Act) {
        switch power {
        case .sweep: strike(reach: 17, breaking: 2)
        case .daggers: strike(reach: 15, breaking: 1)
        case .guardUp:
            hero.raiseGuard(until: clock + 2.4)
            show(.clang(hero.aim), at: hero.position.moved(hero.aim, by: Hero.radius + 2))
        case .slam: slam()
        case .warCry:
            hero.rage(until: clock + 7)
            hero.heal(hero.gear.health * 0.3)
            show(.ring(radius: 30), at: hero.position)
            show(.sparkle, at: hero.position)
            camera.shake(0.7)
            play(.growl)
            for index in foes.indices where foes[index].position.distance(to: hero.position) < 30 { push(index, by: 90) }
        case .frostRing: burstIntoFrost()
        case .fireball:
            hero.face(hero.aim)
            let damage = hero.gear.firstDamage * hero.takeAdvantage(now: clock)
            fire(Shot(kind: .fireball, heading: hero.aim, damage: damage, position: hero.position.moved(hero.aim, by: 6), ignoredCover: heroCover?.id))
            camera.shake(0.15)
            play(.hurl)
        case .chainLightning: callLightning()
        case .meteor: dropMeteor(on: act.target)
        case .knives: throwKnives()
        case .vanish: disappear(for: 3)
        case .deadeye:
            let marks = foes.filter { $0.canBeHurt(at: clock) && $0.position.distance(to: hero.position) < Self.deadeyeReach }
                .sorted { $0.position.distance(to: hero.position) < $1.position.distance(to: hero.position) }
            guard !marks.isEmpty else { return }
            // With few to shoot at, the last ones get the bullets that are left.
            deadeye = Deadeye(marks: (0..<max(marks.count, Hero.chambers)).map { marks[$0 % marks.count].id })
            play(.shimmer)
        }
    }

    // MARK: Knight

    private mutating func strike(reach: Double, breaking: Double) {
        faceNearestFoe(within: reach + 6)
        show(.swing(hero.facing, isMirrored: hero.strikes % 2 == 0), at: hero.position)
        play(.slash)
        let edge = foes.contains { isInReach($0, reach) } ? hero.takeAdvantage(now: clock) : 1
        for index in foes.indices where isInReach(foes[index], reach) {
            var damage = hero.gear.strikeDamage * edge
            if hero.gear.heroClass == .rogue, isFromBehind(foes[index]) {
                damage *= 2
                show(.slash(isMirrored: false), at: foes[index].position)
            }
            hurt(index, damage, push: 5, shieldBreaking: breaking)
        }
    }

    private func isInReach(_ foe: Foe, _ reach: Double) -> Bool {
        let distance = hero.position.distance(to: foe.position) - foe.radius(at: clock)
        let isInFront = hero.facing.agreement(with: hero.position.heading(to: foe.position)) > 0.1
        return distance < reach && (isInFront || distance < 2)
    }

    /// Somebody who looks the other way, or who can't do anything right now.
    private func isFromBehind(_ foe: Foe) -> Bool {
        let gaze = foe.gunfight?.isPeeking == true ? foe.gunfight!.aim : foe.velocity.heading
        return foe.isReeling(at: clock) || gaze.agreement(with: hero.position.heading(to: foe.position)) > 0.3
    }

    private mutating func slam() {
        show(.ring(radius: Self.slamReach), at: hero.position)
        for step in 0..<6 { show(.chips(Heading(angle: Double(step) * 1.05)), at: hero.position) }
        camera.shake(0.9)
        freeze(for: 0.05)
        play(.quake)
        let damage = hero.gear.secondDamage * hero.takeAdvantage(now: clock)
        for index in foes.indices where foes[index].position.distance(to: hero.position) < Self.slamReach + foes[index].radius(at: clock) {
            hurt(index, damage, push: 7, shieldBreaking: 1.5)
            stun(index, for: 1.3)
        }
    }

    // MARK: Mage

    private mutating func burstIntoFrost() {
        show(.frost, at: hero.position)
        show(.ring(radius: Self.frostReach), at: hero.position)
        play(.ice)
        let edge = hero.takeAdvantage(now: clock)
        for index in foes.indices where foes[index].position.distance(to: hero.position) < Self.frostReach + foes[index].radius(at: clock) {
            hurt(index, hero.gear.strikeDamage * edge, push: 9)
            foes[index].slowedUntil = clock + 2.2
        }
    }

    /// Hits the nearest enemy, then jumps from one to the next.
    private mutating func callLightning() {
        var source = hero.position
        var struck: Set<Int> = []
        camera.shake(0.5)
        play(.bolt)
        let edge = hero.takeAdvantage(now: clock)
        for _ in 0..<(3 + Int(hero.gear.secondDamage / 14)) {
            let targets = foes.indices.filter { !struck.contains(foes[$0].id) && foes[$0].canBeHurt(at: clock) }
            guard let nearest = targets.min(by: {
                foes[$0].position.distance(to: source) < foes[$1].position.distance(to: source)
            }), foes[nearest].position.distance(to: source) < 70 else { return }
            let position = foes[nearest].position
            show(.bolt(from: source, isFromSky: struck.isEmpty), at: position)
            struck.insert(foes[nearest].id)
            source = position
            hurt(nearest, hero.gear.secondDamage * edge, push: 0)
        }
    }

    private mutating func dropMeteor(on spot: Position) {
        show(.blast(radius: Self.meteorReach), at: spot)
        show(.ring(radius: Self.meteorReach + 8), at: spot)
        for step in 0..<8 { show(.chips(Heading(angle: Double(step) * 0.8)), at: spot) }
        for step in 0..<5 { show(.smoke, at: spot.moved(Heading(angle: Double(step) * 1.3), by: 9)) }
        camera.shake(1)
        freeze(for: 0.08)
        play(.quake)
        play(.fire)
        let damage = hero.gear.finaleDamage * 1.5 * hero.takeAdvantage(now: clock)
        for index in foes.indices where foes[index].position.distance(to: spot) < Self.meteorReach + foes[index].radius(at: clock) {
            hurt(index, damage, push: 9, shieldBreaking: 1.5)
        }
    }

    // MARK: Rogue

    private mutating func throwKnives() {
        hero.face(hero.aim)
        play(.knife)
        let damage = hero.gear.firstDamage * 0.6 * hero.takeAdvantage(now: clock)
        for number in -2...2 {
            let heading = hero.aim.turned(by: Double(number) * 0.13)
            fire(Shot(kind: .knife, heading: heading, damage: damage, position: hero.position.moved(heading, by: 6)))
        }
    }

    mutating func disappear(for seconds: Double) {
        hero.hide(until: clock + seconds)
        for step in 0..<7 { show(.smoke, at: hero.position.moved(Heading(angle: Double(step) * 0.9), by: step == 0 ? 0 : 5)) }
        show(.puff, at: hero.position)
        play(.away)
    }

    /// Runs on the clock on the wall, because the one in the game nearly stands still.
    mutating func aimAtEveryone(by seconds: Double) {
        guard var deadeye else { return }
        let shown = deadeye.marksShown
        deadeye.age += seconds
        if deadeye.marksShown > shown { play(.tick) }
        while !deadeye.isOver, deadeye.age >= deadeye.firstShotAt + Double(deadeye.shots) * Deadeye.shotTime {
            if let index = foes.firstIndex(where: { $0.id == deadeye.marks[deadeye.shots] && $0.health > 0 }) {
                hero.aim(hero.position.heading(to: foes[index].position))
                hero.face(hero.aim)
                show(.muzzle(hero.aim, isEvil: false), at: hero.position.moved(hero.aim, by: Hero.radius + 4))
                show(.impact, at: foes[index].position)
                hurt(index, hero.gear.revolverDamage * 1.3 * (hero.isFurious(at: clock) ? 1.5 : 1), push: 5)
                camera.shake(0.45)
                play(.shot)
            }
            deadeye.shots += 1
        }
        self.deadeye = deadeye.isOver ? nil : deadeye
        if deadeye.isOver { hero.reloadAtOnce() }
    }

    // MARK: What it does to them

    private mutating func push(_ index: Int, by strength: Double) {
        guard !foes[index].enemy.isBoss else { return }
        foes[index].velocity.kick(hero.position.heading(to: foes[index].position), by: strength)
    }

    /// Bosses shake it off sooner.
    private mutating func stun(_ index: Int, for seconds: Double) {
        foes[index].stunnedUntil = max(foes[index].stunnedUntil, clock + (foes[index].enemy.isBoss ? seconds * 0.4 : seconds))
    }
}
