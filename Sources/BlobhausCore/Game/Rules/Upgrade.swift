import Foundation

/// What gold buys. Every upgrade has the same number of levels and starts at level 1.
public enum Upgrade: String, CaseIterable, Codable, Identifiable, Sendable {
    case revolver, sword, fireball, lightning, health, focus

    public static let topLevel = 5

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .revolver: return "Revolver"
        case .sword: return "Sword"
        case .fireball: return "Fireball"
        case .lightning: return "Lightning"
        case .health: return "Health"
        case .focus: return "Focus"
        }
    }

    public func title(at level: Int) -> String {
        switch self {
        case .revolver: return ["Print Statement", "Breakpoint", "Stack Trace", "Root Cause", "Rollback"][level - 1]
        case .sword: return ["Butter Knife", "Linter", "Refactorer", "Code Reviewer", "Banhammer"][level - 1]
        case .fireball: return ["Hot Take", "Hotfix", "Burn Rate", "Firewall", "Scorched Repo"][level - 1]
        case .lightning: return ["Static", "Short Circuit", "Power Surge", "Force Push", "sudo"][level - 1]
        case .health: return ["Coffee", "Second Coffee", "Actual Sleep", "Unlimited Vacation", "Work-Life Balance"][level - 1]
        case .focus: return ["Open Office", "Headphones", "Closed Door", "No-Meeting Day", "Deep Work"][level - 1]
        }
    }

    public func effect(at level: Int) -> String {
        let gear = Gear(levels: [self: level])
        switch self {
        case .revolver: return "\(Int(gear.revolverDamage)) damage a shot"
        case .sword: return "\(Int(gear.swordDamage)) damage a swing"
        case .fireball: return "\(Int(gear.fireballDamage)) damage and a wider blast"
        case .lightning: return "\(Int(gear.lightningDamage)) damage to \(gear.lightningTargets) enemies"
        case .health: return "\(Int(gear.health)) health"
        case .focus: return "\(Int(gear.focus)) focus for spells"
        }
    }

    /// The price of going from this level to the next one.
    public func price(from level: Int) -> Int? {
        level < Self.topLevel ? [60, 160, 380, 800][level - 1] : nil
    }
}

/// The player's numbers, worked out from their upgrades.
public struct Gear: Equatable, Sendable {
    private let levels: [Upgrade: Int]

    public init(levels: [Upgrade: Int] = [:]) { self.levels = levels }

    private func steps(_ upgrade: Upgrade) -> Double { Double((levels[upgrade] ?? 1) - 1) }

    var revolverDamage: Double { 18 + 8 * steps(.revolver) }
    var swordDamage: Double { 12 + 6 * steps(.sword) }
    var fireballDamage: Double { 20 + 9 * steps(.fireball) }
    var fireballBlast: Double { 11 + 1.5 * steps(.fireball) }
    var lightningDamage: Double { 26 + 11 * steps(.lightning) }
    var lightningTargets: Int { 3 + Int(steps(.lightning)) }
    var health: Double { 100 + 30 * steps(.health) }
    var focus: Double { 100 + 25 * steps(.focus) }
    var focusPerSecond: Double { 7 + 2 * steps(.focus) }
}
