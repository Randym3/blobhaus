/// Plays the game by itself, with the same keys a person has. Used for the gameplay video and to test that every place can be won.
public struct AutoPilot: Sendable {
    public init() {}

    public func controls(for quest: Quest) -> Controls {
        var controls = Controls()
        let hero = quest.hero
        guard let target = target(in: quest) else {
            let loot = quest.drops.min { $0.position.distance(to: hero.position) < $1.position.distance(to: hero.position) }
            walk(hero.position.heading(to: loot?.position ?? Position(x: 150, y: hero.position.y)), &controls)
            return controls
        }

        let toTarget = hero.position.heading(to: target.position)
        let distance = hero.position.distance(to: target.position) - target.radius(at: quest.clock)
        let crowd = quest.foes.filter { $0.position.distance(to: hero.position) < 50 }.count
        let isRecovering = quest.clock - hero.hurtAt < 0.5
        let mustDodge = quest.shots.contains { shot in
            shot.kind != .fireball && shot.position.distance(to: hero.position) < 13
                && shot.heading.agreement(with: shot.position.heading(to: hero.position)) > 0.7
        }

        // In and out: step in while the sword is ready, back off while it isn't.
        let swordIsReady = quest.clock - hero.swungAt > 0.28
        if mustDodge {
            walk(toTarget.turned(by: 1.4), &controls)
            controls.press(.dash)
        } else if distance > Hero.swordReach - 3 {
            walk(toTarget, &controls)
        } else if isRecovering || !swordIsReady || target.isPassing(at: quest.clock) {
            walk(toTarget.turned(by: 2.3), &controls)
        } else {
            walk(toTarget, &controls)
            controls.press(.sword)
        }
        if crowd >= 3 || target.enemy.isBoss { controls.press(.lightning) }
        let isWorthAFireball = hero.focus > 55 && distance > 12 && distance < 60
        if isWorthAFireball { controls.press(.fireball) }
        return controls
    }

    /// Helpers first, then the boss.
    private func target(in quest: Quest) -> Foe? {
        func cost(_ foe: Foe) -> Double { quest.hero.position.distance(to: foe.position) + (foe.enemy.isBoss ? 25 : 0) }
        return quest.foes.min { cost($0) < cost($1) }
    }

    private func walk(_ heading: Heading, _ controls: inout Controls) {
        if heading.x > 0.38 { controls.press(.right) }
        if heading.x < -0.38 { controls.press(.left) }
        if heading.y > 0.38 { controls.press(.down) }
        if heading.y < -0.38 { controls.press(.up) }
    }
}
