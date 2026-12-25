/// Something flying through the air. Guns don't make these, because bullets are too fast to see. See Quest+Guns.
struct Shot: Sendable {
    enum Kind: Equatable, Sendable {
        case fireball, knife
        case invite, brick, venom, spam, minute

        var speed: Double {
            switch self {
            case .fireball: return 80
            case .knife: return 135
            case .invite: return 30
            case .brick: return 27
            case .venom, .minute: return 32
            case .spam: return 42
            }
        }

        /// Bosses throw a ring or a fan. Everyone else throws one at a time.
        var count: Int {
            switch self {
            case .brick: return 10
            case .minute: return 12
            case .venom: return 3
            case .fireball, .knife, .invite, .spam: return 1
            }
        }

        var isRing: Bool { self == .brick || self == .minute }
        var isFromHero: Bool { self == .fireball || self == .knife }
        var fliesOverCover: Bool { self == .knife }
    }

    static let radius = 2.5

    let kind: Kind
    private(set) var heading: Heading
    /// Above 1 is faster than usual.
    var pace = 1.0
    private(set) var damage: Double
    var position: Position
    var speed: Double { kind.speed * pace }
    /// Whoever leans out from behind cover shoots past it.
    var ignoredCover: Cover.ID?
    /// Bounced off the knight's shield, so now it is on your side.
    private(set) var isReturned = false
    var isFromHero: Bool { kind.isFromHero || isReturned }

    mutating func sendBack(toward heading: Heading, damage: Double) {
        self.heading = heading
        self.damage = damage
        pace *= 2
        isReturned = true
        position = position.moved(heading, by: 4)
    }
}
