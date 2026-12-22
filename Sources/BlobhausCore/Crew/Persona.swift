/// A blob's name and its shade of green. They travel together, so Pickle is always lime.
/// The blob pictures are rendered in these colors, so run Tools/art/bake.sh after a change.
public struct Persona: Equatable, Sendable {
    public let name: String
    public let color: Ink
    /// What the pictures of this blob start with.
    public let look: String

    private init(name: String, color: Ink, look: String? = nil) {
        self.name = name
        self.color = color
        self.look = look ?? name.lowercased()
    }

    public static let cast: [Persona] = [
        Persona(name: "Mochi", color: Ink(168, 255, 216)),
        Persona(name: "Pickle", color: Ink(155, 232, 74)),
        Persona(name: "Bloop", color: Ink(79, 216, 232)),
        Persona(name: "Nacho", color: Ink(216, 242, 90)),
        Persona(name: "Grimble", color: Ink(47, 168, 138)),
        Persona(name: "Minty", color: Ink(93, 255, 192)),
        Persona(name: "Chonk", color: Ink(76, 184, 94)),
        Persona(name: "Butters", color: Ink(234, 255, 176)),
        Persona(name: "Fizz", color: Ink(140, 245, 240)),
        Persona(name: "Beet", color: Ink(42, 157, 180)),
        Persona(name: "Dumpling", color: Ink(207, 239, 224)),
        Persona(name: "Ziggy", color: Ink(111, 224, 127)),
        Persona(name: "Moss", color: Ink(143, 176, 96)),
        Persona(name: "Pudge", color: Ink(141, 184, 164)),
        Persona(name: "Lilac", color: Ink(176, 228, 248)),
        Persona(name: "Ghost", color: Ink(244, 255, 251)),
    ]

    static func firstUnused(in taken: [Persona]) -> Persona {
        if let free = cast.first(where: { !taken.contains($0) }) { return free }
        let understudy = cast[taken.count % cast.count]
        return Persona(name: "\(understudy.name) \(taken.count / cast.count + 1)", color: understudy.color, look: understudy.look)
    }
}
