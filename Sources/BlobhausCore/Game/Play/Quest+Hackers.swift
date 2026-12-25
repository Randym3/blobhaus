import Foundation

/// How hackers fight. They play by the same rules as you: cover hides them, and leaning out exposes them.
extension Quest {
    /// Where it wants to go right now.
    mutating func planGunfight(_ index: Int) -> Heading {
        guard var gunfight = foes[index].gunfight else { return .still }
        let foe = foes[index]
        defer { foes[index].gunfight = gunfight }

        switch gunfight.phase {
        case .running(let start):
            guard let cover = covers.first(where: { $0.id == gunfight.cover }) ?? bestCover(for: foe) else {
                return planWithoutCover(foe, &gunfight)
            }
            gunfight.cover = cover.id
            let spot = hidingSpot(behind: cover, radius: foe.enemy.radius)
            if clock - start > Gunfight.longestRun {
                gunfight.phase = .aiming(since: clock)
                return .still
            }
            guard foe.position.distance(to: spot) < 3 else { return way(to: spot, from: foe.position, radius: foe.enemy.radius) }
            gunfight.phase = .hiding(until: clock + .random(in: 0.5...1.4, using: &dice) * difficulty.pause)
            return .still

        case .hiding(let end):
            let isFlanked = !covers.contains { $0.id == gunfight.cover } || hero.position.distance(to: foe.position) < 24
            if clock >= end || isFlanked { gunfight.phase = .aiming(since: clock) }
            // Keeps the cover between itself and the hero.
            guard !isFlanked, let cover = covers.first(where: { $0.id == gunfight.cover }) else { return .still }
            let spot = hidingSpot(behind: cover, radius: foe.enemy.radius)
            return foe.position.distance(to: spot) > 2 ? way(to: spot, from: foe.position, radius: foe.enemy.radius) : .still

        case .aiming(let start):
            let toHero = foe.position.heading(to: quarry)
            if clock - start < difficulty.aimTime - difficulty.lockTime { gunfight.aim = toHero }
            guard clock - start >= difficulty.aimTime else { return .still }
            if canSeeHero(from: foe) {
                gunfight.phase = .shooting(left: foe.enemy.shotsInARow, nextAt: clock)
            } else if clock - start > difficulty.aimTime + 0.6 {
                // Nobody to shoot at from here. Try another side.
                gunfight.cover = bestCover(for: foe, except: gunfight.cover)?.id
                gunfight.phase = .running(since: clock)
            }
            return .still

        case .shooting(let left, let next):
            guard clock >= next else { return .still }
            guard left > 0 else {
                gunfight.phase = .hiding(until: clock + .random(in: 0.9...1.9, using: &dice) * difficulty.pause)
                return .still
            }
            shootHack(from: foe, gunfight)
            gunfight.phase = .shooting(left: left - 1, nextAt: clock + 0.24)
            foes[index].velocity.kick(gunfight.aim.reversed, by: 22)
            return .still
        }
    }

    private mutating func shootHack(from foe: Foe, _ gunfight: Gunfight) {
        let muzzle = foe.position.moved(gunfight.aim, by: foe.enemy.radius + 4)
        show(.muzzle(gunfight.aim, isEvil: true), at: muzzle)
        camera.shake(0.2)
        play(.shot)
        switch gunshot(from: muzzle, gunfight.aim, at: .hero, ignoring: gunfight.cover) {
        case .hero(let spot):
            show(.impact, at: spot)
            // A good shield sends it right back.
            if hurtHero(foe.damage, from: muzzle) == .bounced, let index = foes.firstIndex(where: { $0.id == foe.id }) {
                hurt(index, hero.gear.revolverDamage, push: 4)
            }
        case .cover(let spot): show(.chips(gunfight.aim.reversed), at: spot)
        case .foe, .nothing: break
        }
    }

    /// With nothing left to hide behind, it circles at a distance and shoots from there.
    private func planWithoutCover(_ foe: Foe, _ gunfight: inout Gunfight) -> Heading {
        gunfight.cover = nil
        if clock >= foe.nextMoveAt + Double(foe.id % 3) * 0.4, Int(clock * 0.6 + Double(foe.id)) % 2 == 0 {
            gunfight.phase = .aiming(since: clock)
        }
        let toHero = foe.position.heading(to: hero.position)
        let distance = foe.position.distance(to: hero.position)
        return distance < 34 ? toHero.reversed : toHero.turned(by: 1.4)
    }

    /// The side that faces away from the hero.
    func hidingSpot(behind cover: Cover, radius: Double) -> Position {
        let away = hero.position.heading(to: cover.position)
        return Self.arena.keepInside(cover.position.moved(away, by: cover.radius + radius + 1))
    }

    /// Close by, not right next to the hero, and not taken by another hacker.
    private func bestCover(for foe: Foe, except avoided: Cover.ID? = nil) -> Cover? {
        let taken = Set(foes.filter { $0.id != foe.id }.compactMap { $0.gunfight?.cover })
        func cost(_ cover: Cover) -> Double {
            let toHero = cover.position.distance(to: hero.position)
            return cover.position.distance(to: foe.position) + (toHero < 28 ? 60 : 0) + max(0, toHero - 60) * 2
        }
        return covers.filter { !taken.contains($0.id) && $0.id != avoided }.min { cost($0) < cost($1) }
    }
}
