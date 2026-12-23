/// Something flying through the air.
struct Shot: Sendable {
    enum Kind: Equatable, Sendable {
        case bullet, fireball
        case invite, brick, venom, spam, minute, hack

        var speed: Double {
            switch self {
            case .bullet: return 170
            case .fireball: return 80
            case .hack: return 62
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
            case .bullet, .fireball, .invite, .spam, .hack: return 1
            }
        }

        var isRing: Bool { self == .brick || self == .minute }
        var isFromHero: Bool { self == .bullet || self == .fireball }
    }

    static let radius = 2.5

    let kind: Kind
    let heading: Heading
    let damage: Double
    var position: Position
    /// Whoever leans out from behind cover shoots past it.
    var ignoredCover: Cover.ID?
}
