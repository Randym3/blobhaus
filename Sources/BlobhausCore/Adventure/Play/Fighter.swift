import Foundation

/// The hero or an enemy in a fight.
struct Fighter: Identifiable, Sendable {
    enum Kind: Sendable {
        case hero(HeroClass)
        case foe(Enemy)
    }

    let id: Int
    let kind: Kind
    let level: Int
    let stats: Stats
    /// Where it stands when it isn't doing anything.
    let home: Position
    let arrivedAt: Double

    var health: Double
    var mana: Double
    var energy: Double
    /// Fills up with time. At 1 it is this fighter's turn.
    var gauge = 0.0
    private(set) var ailments: [Ailment: Int] = [:]
    var hurtAt = -10.0
    var blockedAt = -10.0
    var isGuarding = false
    /// When its health ran out.
    var fellAt: Double?
    var hasStoodUp = false
    /// The next one of its moves.
    var nextMove = 0

    init(id: Int, kind: Kind, level: Int, stats: Stats, home: Position, health: Double? = nil, mana: Double? = nil, energy: Double = 0, now: Double = 0) {
        self.id = id
        self.kind = kind
        self.level = level
        self.stats = stats
        self.home = home
        self.health = health ?? stats.health
        self.mana = mana ?? stats.mana
        self.energy = energy
        arrivedAt = now
    }

    var enemy: Enemy? {
        if case .foe(let enemy) = kind { return enemy }
        return nil
    }
    var isHero: Bool { enemy == nil }
    var isBoss: Bool { enemy?.isBoss ?? false }
    var isStanding: Bool { fellAt == nil }

    /// How far from its middle an attacker stops, in columns.
    var girth: Double { isBoss ? 17 : 8 }

    // MARK: Ailments

    func has(_ ailment: Ailment) -> Bool { ailments[ailment] != nil }

    mutating func suffer(_ lasting: Action.Lasting) {
        // Bosses shake off a stun, or you could hold them still forever.
        if isBoss && lasting.ailment == .stunned {
            gauge = max(0, gauge - 0.4)
            return
        }
        // The turn that is going on doesn't count.
        ailments[lasting.ailment] = max(ailments[lasting.ailment] ?? 0, lasting.turns)
    }

    mutating func cure(_ ailment: Ailment) { ailments[ailment] = nil }

    /// Everything that lasts gets one turn shorter.
    mutating func countDownAilments(except fresh: Ailment? = nil) {
        for (ailment, turns) in ailments where ailment != fresh { ailments[ailment] = turns > 1 ? turns - 1 : nil }
    }

    // MARK: Numbers in this moment

    var speed: Double { stats.speed * (has(.slowed) ? 0.6 : 1) * (has(.quick) ? 1.5 : 1) }

    func force(of school: Action.School) -> Double {
        (school == .weapon ? stats.attack : stats.magic) * (has(.strong) ? 1.4 : 1) * (has(.charged) ? 1.7 : 1)
    }

    /// What an attack takes away before luck and timing.
    func damage(of action: Action, to target: Fighter) -> Double {
        let force = force(of: action.school)
        var damage = force * action.power * 2 * force / (force + target.stats.defense)
        if target.has(.tough) { damage *= 0.65 }
        if let force = action.force, target.enemy?.book.weakness == force { damage *= 1.5 }
        return damage
    }

    mutating func gain(energy: Double) { self.energy = min(Stats.energy, self.energy + energy) }
    mutating func gain(mana: Double) { self.mana = min(stats.mana, self.mana + mana) }
    mutating func heal(_ amount: Double) { health = min(stats.health, health + amount) }
}
