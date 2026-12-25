import Foundation

/// What gold buys. Every upgrade has the same number of levels and starts at level 1.
public enum Upgrade: String, CaseIterable, Codable, Identifiable, Sendable {
    case revolver, sword, fireball, lightning, health, focus

    public static let topLevel = 5

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .revolver: return "Revolver"
        case .sword: return "Close combat"
        case .fireball: return "First power"
        case .lightning: return "Second power"
        case .health: return "Health"
        case .focus: return "Focus"
        }
    }

    public func effect(at level: Int) -> String {
        let gear = Gear(levels: [self: level])
        switch self {
        case .revolver: return "\(Int(gear.revolverDamage)) damage a shot"
        case .sword: return "\(Int(gear.strikeDamage)) damage up close"
        case .fireball: return "\(Int(gear.firstDamage)) damage with F"
        case .lightning: return "\(Int(gear.secondDamage)) damage with E"
        case .health: return "\(Int(gear.health)) health"
        case .focus: return "\(Int(gear.focus)) focus for powers"
        }
    }

    /// The price of going from this level to the next one.
    public func price(from level: Int) -> Int? {
        level < Self.topLevel ? [60, 160, 380, 800][level - 1] : nil
    }
}
