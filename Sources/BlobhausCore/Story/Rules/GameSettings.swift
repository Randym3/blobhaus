/// How the player likes the game. Saved together with it.
public struct GameSettings: Codable, Equatable, Sendable {
    public enum Pace: String, CaseIterable, Codable, Sendable {
        case slow, normal, quick, atOnce

        var name: String {
            switch self {
            case .slow: return "Slow"
            case .normal: return "Normal"
            case .quick: return "Quick"
            case .atOnce: return "All at once"
            }
        }

        var lettersPerSecond: Double {
            switch self {
            case .slow: return 24
            case .normal: return 42
            case .quick: return 80
            case .atOnce: return .infinity
            }
        }
    }

    /// From 0, off, to 10.
    public var music = 7
    public var sounds = 8
    public var pace = Pace.normal
    /// Scenes go on by themselves after there was time to read. Otherwise they wait for you.
    public var movesOnByItself = false
    public var showsScenes = true
    /// The screen shakes when something heavy lands.
    public var shakes = true

    public static let loudest = 10

    public init() {}

    /// Settings that a saved game doesn't know yet keep their usual value.
    public init(from decoder: Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        music = try saved.decodeIfPresent(Int.self, forKey: .music) ?? music
        sounds = try saved.decodeIfPresent(Int.self, forKey: .sounds) ?? sounds
        pace = try saved.decodeIfPresent(Pace.self, forKey: .pace) ?? pace
        movesOnByItself = try saved.decodeIfPresent(Bool.self, forKey: .movesOnByItself) ?? movesOnByItself
        showsScenes = try saved.decodeIfPresent(Bool.self, forKey: .showsScenes) ?? showsScenes
        shakes = try saved.decodeIfPresent(Bool.self, forKey: .shakes) ?? shakes
    }
}
