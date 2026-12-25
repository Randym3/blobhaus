/// Plays the game by itself, with the same keys a person has. Used for the gameplay video and to test that every place can be won.
public struct AutoPilot: Sendable {
    /// How long it takes to notice danger, in seconds. People need about a fifth of a second.
    private let reaction: Double

    public init(reaction: Double = 0) { self.reaction = reaction }

    public func controls(for quest: Quest) -> Controls {
        var controls = Controls()
        let hero = quest.hero
        guard let target = target(in: quest) else {
            let loot = quest.drops.min { $0.position.distance(to: hero.position) < $1.position.distance(to: hero.position) }
            walk(hero.position.heading(to: loot?.position ?? (quest.mission == nil ? Position(x: 150, y: hero.position.y) : Quest.flag)), quest, &controls)
            if hero.rounds < 4 { controls.press(.reload) }
            return controls
        }
        let crowd = quest.foes.filter { $0.position.distance(to: hero.position) < 50 }.count
        usePowers(against: target, crowd: crowd, quest, &controls)

        if let threat = settledThreat(in: quest) {
            // Off the line, toward the middle, where there is room.
            let line = threat.position.heading(to: hero.position)
            let toMiddle = hero.position.heading(to: Position(x: 75, y: 28))
            walk(line.turned(by: line.turned(by: 1.57).agreement(with: toMiddle) > 0 ? 1.57 : -1.57), quest, &controls)
            controls.press(.dash)
        } else if mustDodge(quest) {
            walk(hero.position.heading(to: target.position).turned(by: 1.4), quest, &controls)
            controls.press(.dash)
        } else if hero.health < hero.gear.health * 0.6, let heart = nearestHeart(in: quest) {
            walk(hero.position.heading(to: heart.position), quest, &controls)
            if quest.canShoot(target) { controls.press(.shoot) }
        } else if target.enemy.isHacker {
            shootOut(with: target, quest, &controls)
        } else if let boss = quest.foes.first(where: \.enemy.isBoss), target.enemy.isBoss || isTooClose(boss, quest) {
            circle(around: boss, quest, &controls)
        } else {
            fence(with: target, quest, &controls)
        }
        return controls
    }

    private func usePowers(against target: Foe, crowd: Int, _ quest: Quest, _ controls: inout Controls) {
        let hero = quest.hero, distance = hero.position.distance(to: target.position)
        let isWorthIt = crowd >= 3 || target.enemy.isBoss, isHurt = hero.health < hero.gear.health * 0.6
        switch hero.gear.heroClass {
        case .knight:
            let isUnderFire = quest.foes.contains { $0.gunfight?.isPeeking == true && quest.canSeeHero(from: $0) } || quest.shots.contains { !$0.isFromHero }
            if isUnderFire { controls.press(.first) }
            if isWorthIt, distance < Hero.leapReach { controls.press(.second) }
            if isHurt || target.enemy.isBoss { controls.press(.finale) }
        case .mage:
            if isWorthIt { controls.press(.finale) }
            if crowd >= 2 || target.enemy.isBoss { controls.press(.second) }
            if distance < 70 { controls.press(.first) }
        case .rogue:
            if isWorthIt { controls.press(.finale) }
            if isHurt { controls.press(.second) }
            if distance < 60 { controls.press(.first) }
        }
    }

    /// Duck while they aim or while the revolver is empty. Lean out and shoot when they can be hit.
    private func shootOut(with hacker: Foe, _ quest: Quest, _ controls: inout Controls) {
        let hero = quest.hero
        let toHacker = hero.position.heading(to: hacker.position)
        let isUnderFire = quest.foes.contains { $0.gunfight?.isPeeking == true && quest.canSeeHero(from: $0) }
        let mustDuck = hero.rounds == 0 || hero.act?.kind == .reload || (isUnderFire && hero.health < hero.gear.health * 0.6)
        if hero.rounds == 0 { controls.press(.reload) }

        if mustDuck, let spot = nearestHidingSpot(from: hacker, quest) {
            if hero.position.distance(to: spot) > 2 { walk(hero.position.heading(to: spot), quest, &controls) }
        } else if quest.canShoot(hacker), hero.position.distance(to: hacker.position) < 75 {
            controls.press(.shoot)
            if quest.heroCover == nil { walk(toHacker.turned(by: 1.5), quest, &controls) }
        } else {
            // Come around the side of its cover.
            walk(toHacker.turned(by: 0.5), quest, &controls)
        }
    }

    private func nearestHidingSpot(from hacker: Foe, _ quest: Quest) -> Position? {
        quest.covers
            .filter { $0.id != hacker.gunfight?.cover }
            .map { cover in
                cover.position.moved(hacker.position.heading(to: cover.position), by: cover.radius + Hero.radius + 1)
            }
            .filter { Quest.arena.keepInside($0) == $0 }
            .min { $0.distance(to: quest.hero.position) < $1.distance(to: quest.hero.position) }
    }

    /// Bosses hit hard up close. Stay away, shoot, and reload on the move.
    private func circle(around boss: Foe, _ quest: Quest, _ controls: inout Controls) {
        let hero = quest.hero
        let toBoss = hero.position.heading(to: boss.position)
        let distance = hero.position.distance(to: boss.position) - boss.radius(at: quest.clock)
        // Away from the edge as well, or it ends in a corner.
        let toMiddle = hero.position.heading(to: Position(x: 75, y: 28))
        let side = toBoss.turned(by: 1.7).agreement(with: toMiddle) > 0 ? 1.0 : -1
        walk(toBoss.turned(by: side * (distance > 45 ? 0.8 : (distance > 20 ? 1.7 : 2.3))), quest, &controls)
        controls.press(hero.rounds > 0 ? .shoot : .reload)
        if distance < 9 { controls.press(.dash) }
    }

    private func isTooClose(_ boss: Foe, _ quest: Quest) -> Bool {
        quest.hero.position.distance(to: boss.position) - boss.radius(at: quest.clock) < 22
    }

    /// In and out: step in while the sword is ready, back off while it isn't. Shoot whoever is still far away.
    private func fence(with target: Foe, _ quest: Quest, _ controls: inout Controls) {
        let hero = quest.hero
        let toTarget = hero.position.heading(to: target.position)
        let distance = hero.position.distance(to: target.position) - target.radius(at: quest.clock)
        let isRecovering = quest.clock - hero.hurtAt < 0.5
        if distance > 26, distance < 70, hero.rounds > 0, quest.canShoot(target), !target.isPassing(at: quest.clock) {
            controls.press(.shoot)
            walk(toTarget.turned(by: 1.2), quest, &controls)
        } else if distance > 14 {
            walk(toTarget, quest, &controls)
            if hero.rounds == 0, distance > 30 { controls.press(.reload) }
        } else if isRecovering || hero.act != nil || target.isPassing(at: quest.clock) {
            walk(toTarget.turned(by: 2.3), quest, &controls)
        } else {
            walk(toTarget, quest, &controls)
            controls.press(.strike)
        }
    }

    private func mustDodge(_ quest: Quest) -> Bool {
        quest.shots.contains { shot in
            !shot.isFromHero && shot.position.distance(to: quest.hero.position) < 15 - reaction * shot.speed
                && shot.heading.agreement(with: shot.position.heading(to: quest.hero.position)) > 0.7
        }
    }

    private func nearestHeart(in quest: Quest) -> Drop? {
        quest.drops.filter { $0.kind == .heart }.min { $0.position.distance(to: quest.hero.position) < $1.position.distance(to: quest.hero.position) }
    }

    /// Somebody has settled on a line, and the hero stands on it.
    private func settledThreat(in quest: Quest) -> Foe? {
        let hero = quest.hero
        return quest.foes.first { foe in
            let ahead = foe.position.heading(to: hero.position)
            if let rush = foe.rush, rush.isLocked(at: quest.clock - reaction) { return rush.heading.agreement(with: ahead) > 0.5 }
            guard let gunfight = foe.gunfight, case .aiming(let start) = gunfight.phase, quest.canSeeHero(from: foe) else { return false }
            return quest.clock - start > quest.difficulty.aimTime - min(0.1, quest.difficulty.lockTime - reaction) && gunfight.aim.agreement(with: ahead) > 0.95
        }
    }

    /// Helpers first, then the boss.
    private func target(in quest: Quest) -> Foe? {
        func cost(_ foe: Foe) -> Double { quest.hero.position.distance(to: foe.position) + (foe.enemy.isBoss ? 25 : 0) }
        return quest.foes.min { cost($0) < cost($1) }
    }

    func walk(to goal: Position, _ quest: Quest, _ controls: inout Controls) {
        walk(quest.way(to: goal, from: quest.hero.position, radius: Hero.radius), quest, &controls)
    }

    private func walk(_ wish: Heading, _ quest: Quest, _ controls: inout Controls) {
        let position = quest.hero.position
        let heading = quest.way(to: position.moved(wish, by: 22), from: position, radius: Hero.radius)
        if heading.x > 0.38 { controls.press(.right) }
        if heading.x < -0.38 { controls.press(.left) }
        if heading.y > 0.38 { controls.press(.down) }
        if heading.y < -0.38 { controls.press(.up) }
    }
}
