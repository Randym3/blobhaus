/// The colors of the world outside: chalk on black by night, pencil on paper by day. Color is saved for what matters:
/// fire for you, green for hackers, blue for shields, red for danger.
struct Tone: Sendable {
    let background: Ink
    private let ink: Ink
    private let isDark: Bool
    /// Few steps, because letters of one color are drawn together.
    private let grays: [Ink]
    private static let steps = 12

    static func of(_ lighting: Lighting) -> Tone { lighting == .night ? night : day }

    private static let night = Tone(background: Ink(0x0B0B0D), ink: Ink(0xF4F4F6), isDark: true)
    private static let day = Tone(background: Ink(0xF1EFE9), ink: Ink(0x17171A), isDark: false)

    private init(background: Ink, ink: Ink, isDark: Bool) {
        self.background = background
        self.ink = ink
        self.isDark = isDark
        grays = (0...Self.steps).map { background.mixed(with: ink, Double($0) / Double(Self.steps)) }
    }

    /// From 0, invisible, to 1, as clear as it gets.
    func gray(_ strength: Double) -> Ink { grays[Self.step(strength)] }

    func tint(_ color: Ink, _ strength: Double = 1) -> Ink {
        let seen = isDark ? color : color.dimmed(to: 0.68)
        return background.mixed(with: seen, Double(Self.step(strength)) / Double(Self.steps))
    }

    private static func step(_ strength: Double) -> Int { Int((min(1, max(0, strength)) * Double(steps)).rounded()) }

    var fire: Ink { tint(Ink(0xFFD23F)) }
    var ember: Ink { tint(Ink(0xF2701D)) }
    var hacker: Ink { tint(Ink(0x4DF08A)) }
    var shield: Ink { tint(Ink(0x7CC4FF)) }
    var danger: Ink { tint(Ink(0xFF4B4B)) }
    var glow: Double { isDark ? 1 : 0.35 }
}
