import Foundation

/// How enemies move, fight, and fall.
extension Quest {
    mutating func moveFoes(by seconds: Double) {
        for index in foes.indices where foes[index].hasArrived(at: clock) {
            wakeIfClose(index)
            guard foes[index].isAwake else { continue }
            move(index, by: seconds)
            playTricks(of: index)
            touchHero(index)
        }
        keepFoesApart(by: seconds)
    }

    private mutating func wakeIfClose(_ index: Int) {
        if foes[index].position.distance(to: hero.position) < 22 { foes[index].isAwake = true }
    }

    private mutating func move(_ index: Int, by seconds: Double) {
        let foe = foes[index]
        let toHero = foe.position.heading(to: hero.position)
        let distance = foe.position.distance(to: hero.position)
        var heading = toHero
        var speed = foe.speed
        // How quickly it changes direction.
        var grip = 7.0

        switch foe.enemy.movement {
        case .chases, .lurks:
            break
        case .zigzags:
            let side = Int((clock + Double(foe.id)) / 0.45) % 2 == 0 ? 0.9 : -0.9
            heading = toHero.turned(by: distance > 12 ? side : 0)
        case .blinks:
            if clock >= foe.nextMoveAt { blink(index) }
        case .keepsDistance:
            if distance < 32 { heading = toHero.reversed } else if distance < 44 { heading = toHero.turned(by: .pi / 2) }
        case .circles:
            // Closes in for 2 seconds, then drifts out for 2.
            let isClosingIn = Int((clock + Double(foe.id)) / 2) % 2 == 0
            heading = toHero.turned(by: isClosingIn ? 1.05 : 1.75)
        case .sneaks:
            if hero.facing.agreement(with: hero.position.heading(to: foe.position)) > 0.2 { speed = 0 }
        case .charges:
            (heading, speed) = charge(index, toward: toHero)
            grip = 16
        case .takesCover:
            heading = planGunfight(index)
        }
        if foe.enemy.isBoss {
            crushCover(under: foe)
        } else if heading != .still, foe.enemy.movement != .takesCover, foe.enemy.movement != .charges {
            heading = way(to: foe.position.moved(heading, by: min(distance, 20)), from: foe.position, radius: foe.enemy.radius)
        }
        foes[index].velocity.approach(Velocity(heading, speed: speed), grip: grip, seconds: seconds)
        foes[index].position = pushedOutOfCover(foes[index].position.moved(foes[index].velocity, for: seconds), radius: footRadius(of: foe))
        leaveRipples(at: foe.position, velocity: foes[index].velocity, seconds: seconds)
    }

    /// Smaller than the body, so a crowd can still squeeze through.
    private func footRadius(of foe: Foe) -> Double { foe.enemy.isBoss ? 0 : foe.enemy.radius - 1 }

    private mutating func blink(_ index: Int) {
        let foe = foes[index]
        show(.puff, at: foe.position)
        let side = Heading(angle: .random(in: 0..<(2 * .pi), using: &dice))
        foes[index].position = pushedOutOfCover(hero.position.moved(side, by: 24), radius: foe.enemy.radius)
        foes[index].nextMoveAt = clock + 2.6
        show(.puff, at: foes[index].position)
    }

    /// Aims for a moment, dashes, and rests.
    private mutating func charge(_ index: Int, toward toHero: Heading) -> (Heading, speed: Double) {
        let dashTime = 0.55, restTime = 1.5
        if clock >= foes[index].nextMoveAt {
            foes[index].charge = toHero
            foes[index].nextMoveAt = clock + dashTime + restTime
        }
        let isDashing = foes[index].nextMoveAt - clock > restTime
        guard let charge = foes[index].charge, isDashing else { return (toHero, 3) }
        return (charge, 88)
    }

    private mutating func playTricks(of index: Int) {
        let foe = foes[index]
        for (number, trick) in foe.enemy.tricks.enumerated() where clock >= foe.nextTrickAt[number] {
            switch trick {
            case .summons(let id, let pause):
                foes[index].nextTrickAt[number] = clock + pause
                let side = Heading(angle: .random(in: 0..<(2 * .pi), using: &dice))
                summon(id, at: foe.position.moved(side, by: 20))
            case .shoots(let kind, let pause):
                foes[index].nextTrickAt[number] = clock + pause
                shoot(kind, from: foe)
            default:
                break
            }
        }
    }

    private mutating func shoot(_ kind: Shot.Kind, from foe: Foe) {
        let aim = foe.position.heading(to: hero.position)
        for number in 0..<kind.count {
            let turn = kind.isRing
                ? Double(number) / Double(kind.count) * 2 * .pi
                : (Double(number) - Double(kind.count - 1) / 2) * 0.35
            let heading = aim.turned(by: turn)
            fire(Shot(kind: kind, heading: heading, damage: foe.damage * 0.8, position: foe.position.moved(heading, by: foe.enemy.radius)))
        }
    }

    private mutating func touchHero(_ index: Int) {
        let foe = foes[index]
        let isTouching = foe.position.distance(to: hero.position) < foe.radius(at: clock) + Hero.radius - 1
        guard isTouching, !hero.isSafe(at: clock) else { return }
        hurtHero(foe.damage)
        for trick in foe.enemy.tricks {
            switch trick {
            case .slowsYou:
                hero.slowDown(until: clock + 1.5)
            case .takesGold(let amount):
                let taken = min(haul.gold, amount)
                haul.gold -= taken
                if taken > 0 { show(.number("-\(taken)g", .gold), at: foe.position) }
            case .blowsUp:
                show(.blast(radius: 11), at: foe.position)
                foes[index].health = 0
            default:
                break
            }
        }
    }

    /// A crowd pushes each other aside, so it never becomes one pile.
    private mutating func keepFoesApart(by seconds: Double) {
        for one in foes.indices {
            for other in foes.indices where other > one {
                let gap = foes[one].position.distance(to: foes[other].position)
                guard gap < (foes[one].enemy.radius + foes[other].enemy.radius) else { continue }
                // Two in the same spot need some direction to part in.
                let away = gap > 0.01 ? foes[one].position.heading(to: foes[other].position) : Heading(angle: Double(other))
                let push = 14 * seconds
                if !foes[one].enemy.isBoss { foes[one].position = Self.arena.keepInside(foes[one].position.moved(away.reversed, by: push)) }
                if !foes[other].enemy.isBoss { foes[other].position = Self.arena.keepInside(foes[other].position.moved(away, by: push)) }
            }
        }
    }

    mutating func hurt(_ index: Int, _ damage: Double, push: Double) {
        let foe = foes[index]
        let above = Position(x: foe.position.x, y: foe.position.y - 5)
        guard foe.canBeHurt(at: clock) else {
            if foe.isPassing(at: clock) { show(.number("passed", .quiet), at: above) }
            return
        }
        foes[index].health -= damage
        foes[index].hurtAt = clock
        foes[index].isAwake = true
        show(.number("\(Int(damage))", .damage), at: above)
        show(.sparks(foe.enemy.color), at: Position(x: foe.position.x, y: foe.position.y - 2))
        if !foe.enemy.isBoss {
            foes[index].velocity.kick(hero.position.heading(to: foe.position), by: push * 12)
        }
    }

    mutating func buryFoes() {
        for index in foes.indices where foes[index].health <= 0 {
            let canStandUp = foes[index].enemy.tricks.contains(.standsUpAgain) && !foes[index].hasStoodUpAgain
            guard canStandUp else { continue }
            foes[index].hasStoodUpAgain = true
            foes[index].health = foes[index].maxHealth / 2
            show(.number("still running", .quiet), at: Position(x: foes[index].position.x, y: foes[index].position.y - 5))
        }
        let fallen = foes.filter { $0.health <= 0 }
        foes.removeAll { $0.health <= 0 }
        for foe in fallen { bury(foe) }
    }

    private mutating func bury(_ foe: Foe) {
        haul.defeated[foe.enemy.id, default: 0] += 1
        show(.puff, at: foe.position)
        for case .fallsApart(let id, let count) in foe.enemy.tricks {
            for number in 0..<count { summon(id, at: foe.position.moved(.right, by: number == 0 ? -8 : 8)) }
        }
        dropLoot(of: foe)
        // A fallen boss takes its helpers along, so a won fight feels won.
        if foe.enemy.isBoss && !foes.contains(where: \.enemy.isBoss) {
            for helper in foes { show(.puff, at: helper.position) }
            foes = []
            shots.removeAll { !$0.kind.isFromHero }
        }
    }

    private mutating func dropLoot(of foe: Foe) {
        let gold = Int.random(in: foe.enemy.gold, using: &dice)
        let piles = foe.enemy.isBoss ? 8 : 1
        for pile in 0..<piles {
            let side = Heading(angle: Double(pile) / Double(piles) * 2 * .pi)
            leave(.gold(gold / piles), at: foe.position.moved(side, by: foe.enemy.isBoss ? 14 : 0))
        }
        let beside = foe.position.moved(.right, by: 5)
        switch Int.random(in: 0..<100, using: &dice) {
        case ..<14: leave(.heart, at: beside)
        case ..<32: leave(.coffee, at: beside)
        default: break
        }
    }
}
