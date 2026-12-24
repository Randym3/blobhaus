/// How much the world outside asks of you. Hard is how the game is meant to be played.
///
/// Hard changes what you have to do, not only the numbers: enemies are quicker, some carry shields, and bosses charge.
/// Every attack still shows itself first, so a hit is something you could have avoided.
public enum Difficulty: String, CaseIterable, Identifiable, Sendable {
    case hard, easy

    public var id: String { rawValue }

    public var name: String { self == .hard ? "Hard" : "Easy" }

    public var summary: String {
        switch self {
        case .hard: return "Quick enemies, shields to break, and bosses that charge. Pays half again as much gold."
        case .easy: return "Slower enemies, no shields, and bosses that only walk."
        }
    }

    private var isHard: Bool { self == .hard }

    // MARK: Enemies

    var speed: Double { isHard ? 1.3 : 1 }
    var damage: Double { isHard ? 1.25 : 1 }
    /// Only a little. Enemies that take forever to fall are dull, not hard.
    var health: Double { isHard ? 1.15 : 1 }
    /// Shortens the pauses between attacks.
    var pause: Double { isHard ? 0.7 : 1 }
    var shotSpeed: Double { isHard ? 1.25 : 1 }
    var hasShields: Bool { isHard }
    var hasReinforcements: Bool { isHard }
    /// Chasers run to where you will be, not to where you are.
    var cutsYouOff: Bool { isHard }

    // MARK: Hackers

    /// Long enough to see it coming and duck.
    var aimTime: Double { isHard ? 0.7 : 0.95 }
    /// The aim holds still this long before the shot, so a step aside works.
    var lockTime: Double { isHard ? 0.26 : 0.32 }

    // MARK: Bosses

    var bossesRush: Bool { isHard }
    /// At half health, a boss gets its shield back and rushes more often.
    var bossesRally: Bool { isHard }

    // MARK: Rewards

    var gold: Double { isHard ? 1.5 : 1 }
    /// Out of 100 fallen enemies.
    var hearts: Int { isHard ? 9 : 14 }
}

/// The turn-based game.
extension Difficulty {
    /// How long before a hit lands the hint shows. From then on you can press the button.
    /// People need about a quarter of a second to react, so much less than this can't be done.
    var timingWindow: Double { isHard ? 0.34 : 0.46 }
    /// What an enemy's hit is multiplied by.
    var foePower: Double { isHard ? 1.5 : 0.95 }
}
