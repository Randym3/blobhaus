/// What kind of blob you are.
public enum HeroClass: String, CaseIterable, Codable, Identifiable, Sendable {
    case knight, mage, rogue

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .knight: return "Knight"
        case .mage: return "Mage"
        case .rogue: return "Rogue"
        }
    }

    public var summary: String {
        switch self {
        case .knight: return "Takes the most hits, and sends shots back with a shield."
        case .mage: return "Fire, ice, and lightning. Strong from far away, fragile up close."
        case .rogue: return "The quickest. Knives, smoke, and the best with the revolver."
        }
    }

    /// What everybody else is measured against.
    struct Build: Sendable {
        let health: Double, focus: Double, speed: Double
        /// What the revolver and the strike are multiplied by.
        let aim: Double, strike: Double
    }

    var build: Build {
        switch self {
        case .knight: return Build(health: 125, focus: 90, speed: 0.95, aim: 1, strike: 1.25)
        case .mage: return Build(health: 118, focus: 130, speed: 1, aim: 0.9, strike: 0.75)
        case .rogue: return Build(health: 92, focus: 100, speed: 1.14, aim: 1.12, strike: 0.7)
        }
    }

    // MARK: Gear

    func weaponName(tier: Int) -> String {
        let materials = ["Worn", "Iron", "Steel", "Silver", "Star"]
        let weapon = self == .knight ? "sword" : (self == .mage ? "staff" : "daggers")
        return "\(materials[tier - 1]) \(weapon)"
    }

    static func armorName(tier: Int) -> String { ["Cloth", "Leather", "Chain", "Plate", "Star"][tier - 1] + " armor" }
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
