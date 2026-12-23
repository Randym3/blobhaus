/// A blob's name and color. They travel together, so Mochi is always pink.
public struct Persona: Equatable, Sendable {
    public let name: String
    public let color: Ink

    static let cast: [Persona] = [
        Persona(name: "Mochi", color: Ink(0xFF8AB8)),
        Persona(name: "Pickle", color: Ink(0x8EE05C)),
        Persona(name: "Bloop", color: Ink(0x5CBEFF)),
        Persona(name: "Nacho", color: Ink(0xFFB040)),
        Persona(name: "Grimble", color: Ink(0xBA8CFF)),
        Persona(name: "Minty", color: Ink(0x5EEAC8)),
        Persona(name: "Chonk", color: Ink(0xFF7060)),
        Persona(name: "Butters", color: Ink(0xFAE264)),
        Persona(name: "Fizz", color: Ink(0x78ECFA)),
        Persona(name: "Beet", color: Ink(0xE85CA8)),
        Persona(name: "Dumpling", color: Ink(0xF0D6B8)),
        Persona(name: "Ziggy", color: Ink(0x8C9CFF)),
        Persona(name: "Moss", color: Ink(0x78BE82)),
        Persona(name: "Pudge", color: Ink(0xD69C6E)),
        Persona(name: "Lilac", color: Ink(0xDCB0FA)),
        Persona(name: "Ghost", color: Ink(0xDEE6F0)),
    ]

    static func firstUnused(in taken: [Persona]) -> Persona {
        if let free = cast.first(where: { !taken.contains($0) }) { return free }
        let understudy = cast[taken.count % cast.count]
        return Persona(name: "\(understudy.name) \(taken.count / cast.count + 1)", color: understudy.color)
    }
}
