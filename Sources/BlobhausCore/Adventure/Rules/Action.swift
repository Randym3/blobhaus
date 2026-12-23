/// What spells are made of. Some enemies can't stand one of them.
enum Force: String, Sendable {
    case fire, ice, lightning
}

/// Something that lasts a few turns.
enum Ailment: String, CaseIterable, Sendable {
    case stunned, slowed, poisoned, strong, tough, quick, elusive
    /// Gathered power, spent by the next attack.
    case charged

    var isGood: Bool {
        switch self {
        case .stunned, .slowed, .poisoned: return false
        case .strong, .tough, .quick, .elusive, .charged: return true
        }
    }
}

/// One thing a fighter can do with its turn. Heroes and enemies use the same kind.
struct Action: Equatable, Sendable {
    enum Reach: Sendable {
        case one, everyone, me
        /// Picks somebody new for every hit.
        case anyone
    }

    enum School: Sendable { case weapon, magic }

    /// How it looks, and with that, how it is timed.
    enum Style: Equatable, Sendable {
        /// Runs up and swings.
        case slash
        /// Jumps up and comes down on the target.
        case smash
        case spell(Force?)
        /// Rocks from the sky.
        case meteor
        case knives
        /// Stands still and glows.
        case gather
        /// Something made of these letters flies over.
        case hurl(String)
        /// The revolver of the evil blobs: a red line, a click, and a bang.
        case shoot
        /// Hits the ground so that everybody feels it.
        case quake
    }

    struct Lasting: Equatable, Sendable {
        let ailment: Ailment
        let turns: Int
    }

    let name: String
    let style: Style
    var reach = Reach.one
    var power = 1.0
    var hits = 1
    var school = School.weapon
    var lasting: Lasting?
    /// As a share of full health.
    var healing = 0.0
    /// Gives half of the damage back as health.
    var drains = false
    var steals = false
    /// Calls a friend.
    var summons: Enemy.ID?
    /// Takes the attacker down with it.
    var isLastAct = false

    var isAttack: Bool { reach != .me }

    var force: Force? {
        switch style {
        case .spell(let force): return force
        case .meteor: return .fire
        default: return nil
        }
    }
}
