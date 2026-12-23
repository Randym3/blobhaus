/// What fits in the bag.
public enum Item: String, CaseIterable, Codable, Sendable {
    case potion, ether, tonic, bomb, smokeBall, spareHeart

    /// Of each kind.
    static let most = 9

    var name: String {
        switch self {
        case .potion: return "Potion"
        case .ether: return "Ether"
        case .tonic: return "Tonic"
        case .bomb: return "Bomb"
        case .smokeBall: return "Smoke Ball"
        case .spareHeart: return "Spare Heart"
        }
    }

    var summary: String {
        switch self {
        case .potion: return "Half of your health back."
        case .ether: return "Half of your mana back."
        case .tonic: return "60 energy."
        case .bomb: return "Hurts every enemy."
        case .smokeBall: return "Run away for sure. Not from bosses."
        case .spareHeart: return "Works by itself: gets you up once when you fall."
        }
    }

    var price: Int {
        switch self {
        case .potion: return 20
        case .ether: return 25
        case .tonic: return 25
        case .bomb: return 35
        case .smokeBall: return 15
        case .spareHeart: return 120
        }
    }

    /// Whether it does anything outside of a fight.
    var worksOnTheRoad: Bool { self == .potion || self == .ether || self == .tonic }
}
