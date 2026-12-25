/// Something only one class can do. Everyone carries the revolver, so this is what sets them apart.
enum Power: CaseIterable, Sendable {
    // Knight
    case sweep, guardUp, slam, warCry
    // Mage
    case frostRing, fireball, chainLightning, meteor
    // Rogue
    case daggers, knives, vanish, deadeye

    /// Every class has one for each key.
    enum Slot: Int, CaseIterable, Sendable {
        /// Up close, and free.
        case strike
        case first, second
        /// The big one.
        case finale

        /// The level it comes with.
        var level: Int { [1, 1, 3, 6][rawValue] }
        var key: String { ["SPACE", "F", "E", "Q"][rawValue] }
    }

    var name: String {
        switch self {
        case .sweep: return "Sword"
        case .guardUp: return "Shield"
        case .slam: return "Leap"
        case .warCry: return "War Cry"
        case .frostRing: return "Frost"
        case .fireball: return "Fireball"
        case .chainLightning: return "Lightning"
        case .meteor: return "Meteor"
        case .daggers: return "Daggers"
        case .knives: return "Knives"
        case .vanish: return "Vanish"
        case .deadeye: return "Deadeye"
        }
    }

    var summary: String {
        switch self {
        case .sweep: return "A wide swing. Breaks shields twice as fast."
        case .guardUp: return "Raise your shield. Shots bounce back to whoever sent them."
        case .slam: return "Jump to the crosshair and stun everyone where you land."
        case .warCry: return "Get health back and hit half again as hard for 7 seconds."
        case .frostRing: return "Ice bursts out around you. It pushes and slows."
        case .fireball: return "Explodes on whatever it touches."
        case .chainLightning: return "Jumps from one enemy to the next."
        case .meteor: return "Falls on the crosshair, and nothing there stays standing."
        case .daggers: return "Two quick cuts. Twice as deep from behind."
        case .knives: return "A fan of five. They fly over cover."
        case .vanish: return "Nobody sees you for 3 seconds, and the next hit counts double."
        case .deadeye: return "Time slows down. Then you shoot everyone, once each."
        }
    }

    /// In focus.
    var cost: Double {
        switch self {
        case .sweep, .frostRing, .daggers: return 0
        case .fireball: return 16
        case .knives: return 18
        case .guardUp: return 20
        case .slam, .vanish: return 28
        case .chainLightning: return 36
        case .warCry: return 50
        case .deadeye, .meteor: return 60
        }
    }

    /// Seconds before you can do it again.
    var pause: Double {
        switch self {
        case .sweep, .daggers: return 0
        case .frostRing: return 0.75
        case .fireball: return 0.5
        case .knives: return 0.8
        case .chainLightning: return 1.5
        case .guardUp: return 3.5
        case .slam: return 3
        case .vanish: return 7
        case .warCry: return 16
        case .deadeye, .meteor: return 12
        }
    }

    var windUp: Double {
        switch self {
        case .daggers: return 0.05
        case .sweep: return 0.07
        case .guardUp: return 0.05
        case .frostRing, .vanish: return 0.12
        case .knives: return 0.14
        case .fireball, .deadeye: return 0.22
        case .chainLightning, .warCry: return 0.3
        case .slam: return 0.45
        case .meteor: return 0.8
        }
    }

    var recovery: Double {
        switch self {
        case .daggers: return 0.13
        case .sweep: return 0.24
        case .guardUp: return 0.05
        default: return 0.2
        }
    }
}

extension HeroClass {
    func power(in slot: Power.Slot) -> Power {
        switch self {
        case .knight: return [.sweep, .guardUp, .slam, .warCry][slot.rawValue]
        case .mage: return [.frostRing, .fireball, .chainLightning, .meteor][slot.rawValue]
        case .rogue: return [.daggers, .knives, .vanish, .deadeye][slot.rawValue]
        }
    }

    func slot(of power: Power) -> Power.Slot { Power.Slot.allCases.first { self.power(in: $0) == power } ?? .strike }
}
