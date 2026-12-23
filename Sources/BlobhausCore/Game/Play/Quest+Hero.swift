import Foundation

/// What the player does, and what flies or lies around.
extension Quest {
    mutating func moveHero(_ controls: Controls, by seconds: Double) {
        if controls.held.contains(.dash) { hero.dash(now: clock) }
        hero.move(controls.heading, by: seconds, now: clock)
        hero.recover(by: seconds)
        if controls.held.contains(.sword) { swingSword() }
        if controls.held.contains(.fireball) { throwFireball() }
        if controls.held.contains(.lightning) { callLightning() }
    }

    private mutating func swingSword() {
        guard hero.swing(now: clock) else { return }
        faceNearestFoe(within: Hero.swordReach + 6)
        show(.swing(hero.facing), at: hero.position)
        for index in foes.indices where isInReach(foes[index]) {
            hurt(index, hero.gear.swordDamage, push: 5)
        }
    }

    private func isInReach(_ foe: Foe) -> Bool {
        let distance = hero.position.distance(to: foe.position) - foe.radius(at: clock)
        let isInFront = hero.facing.agreement(with: hero.position.heading(to: foe.position)) > 0.1
        return distance < Hero.swordReach && (isInFront || distance < 2)
    }

    private mutating func throwFireball() {
        guard hero.cast(.fireball, now: clock) else { return }
        faceNearestFoe(within: 90)
        fire(Shot(kind: .fireball, heading: hero.facing, damage: hero.gear.fireballDamage, position: hero.position.moved(hero.facing, by: 6)))
    }

    /// Hits the nearest enemy, then jumps from one to the next.
    private mutating func callLightning() {
        let isAnyoneNear = foes.contains { $0.position.distance(to: hero.position) < 70 && $0.canBeHurt(at: clock) }
        guard isAnyoneNear, hero.cast(.lightning, now: clock) else { return }
        var source = hero.position
        var struck: Set<Int> = []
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

    /// Keyboards only point eight ways, so attacks lean toward an enemy that is roughly ahead.
    private mutating func faceNearestFoe(within distance: Double) {
        let ahead = foes.filter { foe in
            foe.position.distance(to: hero.position) < distance + foe.radius(at: clock)
                && hero.facing.agreement(with: hero.position.heading(to: foe.position)) > 0.55
        }
        if let nearest = ahead.min(by: { $0.position.distance(to: hero.position) < $1.position.distance(to: hero.position) }) {
            hero.face(nearest.position)
        }
    }

    // MARK: Shots

    mutating func moveShots(by seconds: Double) {
        for index in shots.indices {
            shots[index].position = shots[index].position.moved(shots[index].heading, by: shots[index].kind.speed * seconds)
        }
        var landed: Set<Int> = []
        for (index, shot) in shots.enumerated() {
            if shot.kind == .fireball {
                let isHit = foes.contains {
                    $0.hasArrived(at: clock) && $0.position.distance(to: shot.position) < $0.radius(at: clock) + Shot.radius
                }
                if isHit || !isInArena(shot) {
                    explode(shot)
                    landed.insert(index)
                }
            } else if shot.position.distance(to: hero.position) < Hero.radius + Shot.radius - 1.5, !hero.isDashing(at: clock) {
                hurtHero(shot.damage)
                if shot.kind == .invite { hero.slowDown(until: clock + 1.5) }
                landed.insert(index)
            } else if !isInArena(shot) {
                landed.insert(index)
            }
        }
        shots = shots.enumerated().filter { !landed.contains($0.offset) }.map(\.element)
    }

    private func isInArena(_ shot: Shot) -> Bool { Self.arena.keepInside(shot.position) == shot.position }

    private mutating func explode(_ shot: Shot) {
        let blast = hero.gear.fireballBlast
        show(.blast(radius: blast), at: shot.position)
        for index in foes.indices where foes[index].position.distance(to: shot.position) < blast + foes[index].radius(at: clock) {
            hurt(index, shot.damage, push: 3)
        }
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
        show(.number("-\(Int(damage))", .pain), at: Position(x: hero.position.x, y: hero.position.y - 6))
    }
}
