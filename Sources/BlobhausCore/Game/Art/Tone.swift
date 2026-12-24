/// The colors that mean the same everywhere: fire for you, green for hackers, blue for shields, red for danger.
/// The colors of each place are in Land.swift.
struct Tone: Sendable {
    let background: Ink
    private let ink: Ink
    private let isDark: Bool
    /// Few steps, because letters of one color are drawn together.
    private let grays: [Ink]
    private static let steps = 12

    static func of(_ lighting: Lighting) -> Tone { lighting == .night ? night : day }

    private static let night = Tone(background: Ink(0x0C0D14), ink: Ink(0xF4F4F6), isDark: true)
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

    var name: String { isDark ? "night" : "day" }

    /// The line around solid things.
    var edge: Ink { isDark ? Ink(0x07080F) : Ink(0x2B2A33) }
    var shadow: Ink { isDark ? Ink(0x020308) : Ink(0x2A2838) }
    /// How dark shadows are.
    var shade: Double { isDark ? 0.85 : 0.5 }
    /// Boxes with words in them.
    var panel: Ink { isDark ? Ink(0x1B1E2B) : Ink(0xFBFAF6) }
    var panelEdge: Ink { isDark ? Ink(0x565D78) : Ink(0x9C988C) }
}
