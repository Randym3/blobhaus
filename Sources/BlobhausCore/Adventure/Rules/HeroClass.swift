/// What kind of blob you are in the turn-based game.
public enum HeroClass: String, CaseIterable, Codable, Sendable {
    case knight, mage, rogue

    var name: String {
        switch self {
        case .knight: return "Knight"
        case .mage: return "Mage"
        case .rogue: return "Rogue"
        }
    }

    var summary: String {
        switch self {
        case .knight: return "Sword and shield. Lots of health, and the best at blocking."
        case .mage: return "Fire, ice, and lightning. Hits hard, but can't take much."
        case .rogue: return "Two daggers. Quick, so it gets more turns, and lucky."
        }
    }

    /// How often a well-timed block stops everything. Otherwise it stops half.
    var fullBlockChance: Double {
        switch self {
        case .knight: return 0.5
        case .mage: return 0.35
        case .rogue: return 0.4
        }
    }

    var criticalChance: Double { self == .rogue ? 0.18 : 0.06 }

    /// The mage throws sparks, so its plain attack counts as magic.
    var attack: Action {
        switch self {
        case .knight: return Action(name: "Attack", style: .slash)
        case .mage: return Action(name: "Attack", style: .spell(nil), power: 0.75, school: .magic)
        case .rogue: return Action(name: "Attack", style: .slash, power: 0.55, hits: 2)
        }
    }

    func stats(at level: Int) -> Stats {
        let steps = Double(level - 1)
        switch self {
        case .knight:
            return Stats(health: 78 + 15 * steps, mana: 20 + 2 * steps, attack: 12 + 2.6 * steps, magic: 7 + steps, defense: 12 + 2.4 * steps, speed: 10 + 0.5 * steps)
        case .mage:
            return Stats(health: 58 + 11 * steps, mana: 40 + 5 * steps, attack: 8 + 1.2 * steps, magic: 14 + 2.9 * steps, defense: 9 + 1.7 * steps, speed: 10.5 + 0.55 * steps)
        case .rogue:
            return Stats(health: 65 + 12.5 * steps, mana: 24 + 3 * steps, attack: 11.5 + 2.45 * steps, magic: 8 + 1.2 * steps, defense: 10 + 1.9 * steps, speed: 13 + 0.7 * steps)
        }
    }

    // MARK: Gear

    func weaponName(tier: Int) -> String {
        let materials = ["Wooden", "Iron", "Steel", "Silver", "Star"]
        let weapon = self == .knight ? "sword" : (self == .mage ? "staff" : "daggers")
        return "\(materials[tier - 1]) \(weapon)"
    }

    static func armorName(tier: Int) -> String { ["Cloth", "Leather", "Chain", "Plate", "Star"][tier - 1] + " armor" }
}

/// The numbers a fight is decided by.
struct Stats: Equatable, Sendable {
    var health: Double
    var mana: Double
    var attack: Double
    var magic: Double
    var defense: Double
    var speed: Double

    /// Energy is the same for everyone at every level.
    static let energy = 100.0
}

/// Going from level 1 to level 20.
enum Level {
    static let top = 20

    /// All the experience it takes to be at this level.
    static func experience(for level: Int) -> Int {
        (1..<max(1, min(level, top))).reduce(0) { $0 + step(from: $1) }
    }

    static func reached(with experience: Int) -> Int {
        (1...top).last { self.experience(for: $0) <= experience } ?? 1
    }

    /// From 0 to 1 on the way to the next level. Always 1 at the top.
    static func progress(with experience: Int) -> Double {
        let level = reached(with: experience)
        guard level < top else { return 1 }
        return Double(experience - self.experience(for: level)) / Double(step(from: level))
    }

    private static func step(from level: Int) -> Int { 12 + 14 * level + 2 * level * level }
}
