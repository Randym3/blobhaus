/// Something flying through the air. Guns don't make these, because bullets are too fast to see. See Quest+Guns.
struct Shot: Sendable {
    enum Kind: Equatable, Sendable {
        case fireball
        case invite, brick, venom, spam, minute

        var speed: Double {
            switch self {
            case .fireball: return 80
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
            case .fireball, .invite, .spam: return 1
            }
        }

        var isRing: Bool { self == .brick || self == .minute }
        var isFromHero: Bool { self == .fireball }
    }

    static let radius = 2.5

    let kind: Kind
    let heading: Heading
    /// Above 1 is faster than usual.
    var pace = 1.0
    let damage: Double
    var position: Position
    var speed: Double { kind.speed * pace }
    /// Whoever leans out from behind cover shoots past it.
    var ignoredCover: Cover.ID?
}
