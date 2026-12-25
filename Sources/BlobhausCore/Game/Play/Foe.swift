import Foundation

/// One enemy on the field.
struct Foe: Identifiable, Sendable {
    static let arrivalTime = 0.8

    let id: Int
    let enemy: Enemy
    let arrivedAt: Double
    let difficulty: Difficulty
    let maxHealth: Double
    let damage: Double
    var position: Position
    var velocity = Velocity.still
    var health: Double
    var shield: Shield
    var hurtAt = -10.0
    var isAwake = true
    /// Can't do anything until then.
    var stunnedUntil = -10.0
    /// Walks through something thick until then.
    var slowedUntil = -10.0
    var hasStoodUpAgain = false
    /// The direction of the current dash.
    var charge: Heading?
    /// When the movement changes next: a new hop, a blink, or a dash.
    var nextMoveAt: Double
    /// One per trick, in the order of `enemy.tricks`.
    var nextTrickAt: [Double]
    /// Only bosses do these.
    var rush: Rush?
    var nextRushAt: Double
    var hasRallied = false
    /// Only hackers have one.
    var gunfight: Gunfight?

    init(id: Int, enemy: Enemy, position: Position, toughness: Double = 1, bite: Double = 1, difficulty: Difficulty = .hard, now: Double) {
        self.id = id
        self.enemy = enemy
        self.position = position
        arrivedAt = now
        self.difficulty = difficulty
        maxHealth = enemy.health * toughness * difficulty.health
        shield = Shield(difficulty.hasShields ? enemy.shield * toughness : 0)
        health = maxHealth
        damage = enemy.damage * bite * difficulty.damage
        isAwake = enemy.movement != .lurks
        gunfight = enemy.movement == .takesCover ? Gunfight(phase: .running(since: now)) : nil
        nextRushAt = now + Self.arrivalTime + 2.5
        // Different ids act at different moments, so a crowd doesn't move as one.
        let offset = Double(id % 5) * 0.23
        nextMoveAt = now + Self.arrivalTime + offset
        nextTrickAt = enemy.tricks.map { trick in
            switch trick {
            case .summons(_, let pause), .shoots(_, let pause): return now + pause * difficulty.pause * 0.6 + offset
            default: return now
            }
        }
    }

    func hasArrived(at now: Double) -> Bool { now - arrivedAt >= Self.arrivalTime }

    /// How much bigger it is than when it showed up.
    func growth(at now: Double) -> Double {
        enemy.tricks.contains(.grows) ? min(1.6, 1 + (now - arrivedAt) * 0.03) : 1
    }

    func radius(at now: Double) -> Double { enemy.radius * growth(at: now) }

    func isReeling(at now: Double) -> Bool { shield.isOwnerStunned(at: now) || now < stunnedUntil }

    var speed: Double {
        let usual = enemy.speed * difficulty.speed
        guard enemy.tricks.contains(.speedsUpWhenHurt) else { return usual }
        return usual * (1 + 1.4 * (1 - health / maxHealth))
    }

    /// A Flaky Test takes turns between passing and failing.
    func isPassing(at now: Double) -> Bool {
        enemy.tricks.contains(.flickers) && Int((now + Double(id) * 0.4) / 0.9) % 2 == 0
    }

    func canBeHurt(at now: Double) -> Bool { hasArrived(at: now) && !isPassing(at: now) }
}
