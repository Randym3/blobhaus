import Foundation

/// Where everybody is at this moment. The rules only know homes, and this is what you see in between.
extension Battle {
    struct Stance {
        var position: Position
        /// Height above the ground.
        var up = 0.0
        var velocity = Velocity.still
        /// From 0 to 1 while holding back before a hit.
        var windUp = 0.0
        /// Seconds since its last hit.
        var sinceStrike = 10.0
    }

    // MARK: The camera

    static let zoom = 1.6
    /// The part of a place that fights happen in.
    private static let corner = Position(x: 28, y: 6.4)

    var offset: Position {
        let shake = shaking * shaking
        return Position(
            x: -Self.corner.x * Self.zoom + sin(clock * 0.35) * 1.5 + sin(clock * 71) * shake * 1.8,
            y: -Self.corner.y * Self.zoom + cos(clock * 0.27) * 0.4 + cos(clock * 83) * shake * 0.9
        )
    }

    /// The spot in the place under a spot on screen.
    func place(under screen: Position) -> Position {
        Position(x: (screen.x - offset.x) / Self.zoom, y: (screen.y - offset.y) / Self.zoom)
    }

    // MARK: Stances

    func stance(of fighter: Fighter) -> Stance {
        switch phase {
        case .acting(let performance) where performance.actor == fighter.id: return stance(of: fighter, in: performance)
        case .running(let succeeds) where fighter.isHero: return runningStance(of: fighter, succeeds: succeeds)
        case .fled where fighter.isHero: return Stance(position: Position(x: -20, y: fighter.home.y))
        default: break
        }
        var stance = Stance(position: fighter.home)
        // Knocked back a little by every hit.
        stance.position.x += (fighter.isHero ? -4 : 4) * exp(-(clock - fighter.hurtAt) * 9)
        return stance
    }

    private func runningStance(of fighter: Fighter, succeeds: Bool) -> Stance {
        let age = clock - phaseBeganAt
        var stance = Stance(position: fighter.home, velocity: Velocity(Heading(-1, 0), speed: 45))
        // Gets nowhere and turns back when it doesn't work.
        let distance = succeeds ? max(0, age - 0.25) * 90 : sin(min(1, age / 0.9) * .pi) * 14
        stance.position.x -= distance
        if !succeeds, age > 0.45 { stance.velocity = Velocity(.right, speed: 40) }
        return stance
    }

    private func stance(of fighter: Fighter, in performance: Performance) -> Stance {
        var stance = Stance(position: fighter.home)
        if let last = performance.last { stance.sinceStrike = clock - last.time }
        let age = clock - performance.startedAt
        guard let first = performance.strikes.first, let final = performance.strikes.last else { return stance }
        let before = performance.landed == 0 ? first.time - performance.startedAt : performance.strikes[performance.landed - 1].time
        if let next = performance.next {
            let start = performance.landed == 0 ? performance.startedAt + min(Performance.approach, before) : before
            stance.windUp = max(0, min(1, (clock - start) / max(0.1, next.time - start - 0.12)))
        }
        guard performance.action.style == .slash || performance.action.style == .smash else { return stance }

        let target = self[(performance.next ?? final).targets.first ?? Self.heroID]
        let side = fighter.isHero ? -1.0 : 1
        let front = Position(x: target.home.x + side * (target.girth + (fighter.isBoss ? 16 : 7)), y: target.home.y + 0.3)
        if performance.next == nil {
            let share = Self.ease((clock - final.time - 0.1) / Performance.retreat)
            stance.position = Self.between(front, fighter.home, share)
            stance.up = sin(share * .pi) * 4
            return stance
        }
        if performance.action.style == .smash {
            // Up slowly, down fast.
            let share = min(1, age / (first.time - performance.startedAt))
            stance.position = Self.between(fighter.home, Position(x: target.home.x, y: target.home.y + 0.3), Self.ease(min(1, share * 1.25)))
            stance.up = share < 0.8 ? sin(share / 0.8 * .pi / 2) * 24 : 24 * (1 - pow((share - 0.8) / 0.2, 2))
            return stance
        }
        if age < Performance.approach {
            stance.position = Self.between(fighter.home, front, Self.ease(age / Performance.approach))
            stance.velocity = Velocity(Heading(-side, 0), speed: 60)
        } else {
            // Leans back, then jumps at the target.
            let untilHit = performance.untilNext(at: clock) ?? 0
            let lunge = untilHit < 0.12 ? 1 - untilHit / 0.12 : 0
            stance.position = front
            stance.position.x += side * (stance.windUp * 3.5 * (1 - lunge) - lunge * 5)
            stance.velocity = Velocity(Heading(-side, 0), speed: lunge * 40)
        }
        return stance
    }

    private static func ease(_ share: Double) -> Double {
        let share = min(1, max(0, share))
        return share * share * (3 - 2 * share)
    }

    private static func between(_ start: Position, _ end: Position, _ share: Double) -> Position {
        Position(x: start.x + (end.x - start.x) * share, y: start.y + (end.y - start.y) * share)
    }
}
