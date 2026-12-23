import Foundation

/// The blob you play.
struct Hero: Sendable {
    enum Spell { case fireball, lightning }

    static let radius = 5.0
    static let swordReach = 17.0
    private static let speed = 38.0
    private static let dashSpeed = 120.0

    let gear: Gear
    var position: Position
    private(set) var facing = Heading.right
    private(set) var isMoving = false
    private(set) var health: Double
    private(set) var focus: Double
    private(set) var hurtAt = -10.0
    private(set) var swungAt = -10.0
    private(set) var dashedAt = -10.0
    private(set) var castAt = -10.0
    private var slowUntil = 0.0

    init(gear: Gear, position: Position) {
        self.gear = gear
        self.position = position
        health = gear.health
        focus = gear.focus
    }

    var hasFainted: Bool { health <= 0 }
    var facesLeft: Bool { facing.x < 0 }

    func isDashing(at now: Double) -> Bool { now - dashedAt < 0.16 }
    func isSlow(at now: Double) -> Bool { now < slowUntil }
    /// Just after a hit or during a dash, nothing hurts.
    func isSafe(at now: Double) -> Bool { now - hurtAt < 0.7 || isDashing(at: now) }

    mutating func move(_ heading: Heading, by seconds: Double, now: Double) {
        isMoving = heading != .still
        if isMoving { facing = heading }
        guard isMoving || isDashing(at: now) else { return }
        let speed = isDashing(at: now) ? Self.dashSpeed : Self.speed * (isSlow(at: now) ? 0.5 : 1)
        position = Quest.arena.keepInside(position.moved(facing, by: speed * seconds))
    }

    mutating func recover(by seconds: Double) {
        focus = min(gear.focus, focus + gear.focusPerSecond * seconds)
    }

    mutating func swing(now: Double) -> Bool {
        guard now - swungAt >= 0.34 else { return false }
        swungAt = now
        return true
    }

    mutating func dash(now: Double) {
        if now - dashedAt >= 0.9 { dashedAt = now }
    }

    static func cost(of spell: Spell) -> Double { spell == .fireball ? 16 : 38 }

    mutating func cast(_ spell: Spell, now: Double) -> Bool {
        guard focus >= Self.cost(of: spell), now - castAt >= 0.4 else { return false }
        focus -= Self.cost(of: spell)
        castAt = now
        return true
    }

    mutating func face(_ target: Position) { facing = position.heading(to: target) }
    mutating func hurt(_ damage: Double, now: Double) {
        health = max(0, health - damage)
        hurtAt = now
    }
    mutating func slowDown(until time: Double) { slowUntil = time }
    mutating func heal(_ amount: Double) { health = min(gear.health, health + amount) }
    mutating func refocus(_ amount: Double) { focus = min(gear.focus, focus + amount) }
}
