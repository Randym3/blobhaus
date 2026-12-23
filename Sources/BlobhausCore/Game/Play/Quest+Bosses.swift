/// A boss stops, shows where it will go, and charges.
struct Rush: Sendable {
    static let windUp = 0.8
    /// The direction is settled this long before it goes, so you can step out of the way.
    static let lockTime = 0.35
    static let length = 0.6
    static let speed = 82.0

    let startedAt: Double
    var heading: Heading

    func isWindingUp(at now: Double) -> Bool { now - startedAt < Self.windUp }
    func isLocked(at now: Double) -> Bool { now - startedAt > Self.windUp - Self.lockTime }
    func isOver(at now: Double) -> Bool { now - startedAt > Self.windUp + Self.length }
}

extension Quest {
    /// Where a rushing boss goes, or nil while it just walks.
    mutating func planRush(_ index: Int, toward toHero: Heading) -> (Heading, speed: Double)? {
        guard difficulty.bossesRush else { return nil }
        if foes[index].rush == nil, clock >= foes[index].nextRushAt {
            foes[index].rush = Rush(startedAt: clock, heading: toHero)
        }
        guard let rush = foes[index].rush else { return nil }
        if rush.isOver(at: clock) {
            foes[index].rush = nil
            foes[index].nextRushAt = clock + (foes[index].hasRallied ? 2.2 : 3.6)
            return nil
        }
        if !rush.isLocked(at: clock) { foes[index].rush?.heading = toHero }
        return (rush.heading, rush.isWindingUp(at: clock) ? 0 : Rush.speed)
    }

    /// Halfway through the fight, a boss pulls itself together once.
    mutating func rallyIfHalfDown(_ index: Int) {
        let foe = foes[index]
        guard difficulty.bossesRally, foe.enemy.isBoss, !foe.hasRallied, foe.health > 0, foe.health < foe.maxHealth / 2 else { return }
        foes[index].hasRallied = true
        foes[index].shield.restore()
        show(.number("not done yet", .pain), at: Position(x: foe.position.x, y: foe.position.y - 12))
        camera.shake(0.7)
    }
}
