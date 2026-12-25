/// Hiding behind things, bumping into them, and walking around them.
extension Quest {
    /// The thing someone is pressed up against.
    func cover(besides position: Position, radius: Double) -> Cover? {
        covers
            .filter { $0.position.distance(to: position) < $0.radius + radius + 3 }
            .min { $0.position.distance(to: position) < $1.position.distance(to: position) }
    }

    var heroCover: Cover? { cover(besides: hero.position, radius: Hero.radius) }

    /// Ducked behind something and not leaning out.
    var isHeroHiding: Bool { heroCover != nil && !hero.isPeeking(at: clock) }

    /// Solid things between two spots. Cover that somebody leans out from doesn't count.
    func isBlocked(from start: Position, to end: Position, ignoring ignored: Set<Cover.ID> = []) -> Bool {
        covers.contains { !ignored.contains($0.id) && $0.isBetween(start, end) }
    }

    /// Whether a foe could hit the hero from where it stands.
    func canSeeHero(from foe: Foe) -> Bool {
        guard !hero.isHidden(at: clock) else { return false }
        var ignored: Set<Cover.ID> = []
        if let own = foe.gunfight?.cover { ignored.insert(own) }
        if hero.isPeeking(at: clock), let heroCover { ignored.insert(heroCover.id) }
        return !isBlocked(from: foe.position, to: hero.position, ignoring: ignored)
    }

    enum Target { case hero, foes }

    /// Whether cover stops something at this spot on its way to `target`.
    func isCovered(_ position: Position, from target: Target, ignoring ignored: Cover.ID?) -> Bool {
        covers.contains { cover in
            cover.id != ignored && cover.position.distance(to: position) < cover.radius && !isLeanedOutFrom(cover, target: target)
        }
    }

    /// Whoever leans out to shoot can be shot.
    private func isLeanedOutFrom(_ cover: Cover, target: Target) -> Bool {
        switch target {
        case .hero: return hero.isPeeking(at: clock) && heroCover?.id == cover.id
        case .foes: return foes.contains { $0.gunfight?.cover == cover.id && $0.gunfight?.isPeeking == true }
        }
    }

    /// Nobody can stand inside a boulder.
    func pushedOutOfCover(_ position: Position, radius: Double) -> Position { covers.pushOut(position, radius: radius) }

    func way(to goal: Position, from position: Position, radius: Double) -> Heading { covers.way(to: goal, from: position, radius: radius) }

    /// Bosses are too big to walk around things, so they walk through them.
    mutating func crushCover(under foe: Foe) {
        let crushed = covers.filter { $0.position.distance(to: foe.position) < $0.radius + foe.radius(at: clock) - 1 }
        for cover in crushed {
            covers.removeAll { $0.id == cover.id }
            for step in 0..<4 { show(.chips(Heading(angle: Double(step) * 1.6)), at: cover.position) }
            show(.puff, at: cover.position)
            camera.shake(0.6)
        }
    }
}

/// Walking among solid things works the same in both games.
extension [Cover] {
    func pushOut(_ position: Position, radius: Double) -> Position {
        var position = position
        for cover in self {
            let room = cover.radius + radius - cover.position.distance(to: position)
            guard room > 0 else { continue }
            let away = cover.position.heading(to: position)
            position = position.moved(away == .still ? .right : away, by: room)
        }
        return Quest.arena.keepInside(position)
    }

    /// The way to `goal`, or along the side of whatever stands in between.
    func way(to goal: Position, from position: Position, radius: Double) -> Heading {
        let straight = position.heading(to: goal)
        let obstacle = filter { $0.isBetween(position, goal, margin: radius - 1) && $0.position.distance(to: position) < $0.radius + radius + 6 }
            .min { $0.position.distance(to: position) < $1.position.distance(to: position) }
        guard let obstacle else { return straight }
        let toObstacle = position.heading(to: obstacle.position)
        let left = toObstacle.turned(by: -1.45), right = toObstacle.turned(by: 1.45)
        return left.agreement(with: straight) > right.agreement(with: straight) ? left : right
    }
}

private extension Cover {
    /// `margin` makes room for the width of whoever wants to pass.
    func isBetween(_ start: Position, _ end: Position, margin: Double = -1) -> Bool {
        let length = start.distance(to: end)
        guard length > 0 else { return false }
        let ahead = start.heading(to: end)
        let along = ahead.agreement(with: start.heading(to: position)) * start.distance(to: position)
        guard along > 0, along < length else { return false }
        return start.moved(ahead, by: along).distance(to: position) < radius + margin
    }
}
