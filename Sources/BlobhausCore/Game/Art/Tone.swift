/// The colors that mean the same everywhere: fire for you, green for hackers, blue for shields, red for danger.
/// It is always night, like in a terminal.
struct Tone: Sendable {
    static let night = Tone()

    let background = Ink(0x0A0B10)
    private let ink = Ink(0xF4F4F6)

    /// From 0, invisible, to 1, as clear as it gets.
    func gray(_ strength: Double) -> Ink { background.mixed(with: ink, min(1, max(0, strength))) }
    func tint(_ color: Ink, _ strength: Double = 1) -> Ink { background.mixed(with: color, min(1, max(0, strength))) }

    let fire = Ink(0xFFC45C), ember = Ink(0xF2701D), hacker = Ink(0x4DF08A), shield = Ink(0x7CC4FF), danger = Ink(0xFF4B4B)
    let good = Ink(0x8FE0A4)
    let panelEdge = Ink(0x666D86)
}
