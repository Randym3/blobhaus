/// A blob's name and color. They travel together, so Mochi is always pink.
public struct Persona: Equatable, Sendable {
    public let name: String
    public let color: Ink

    static let cast: [Persona] = [
        Persona(name: "Mochi", color: Ink(255, 138, 184)),
        Persona(name: "Pickle", color: Ink(142, 224, 92)),
        Persona(name: "Bloop", color: Ink(92, 190, 255)),
        Persona(name: "Nacho", color: Ink(255, 176, 64)),
        Persona(name: "Grimble", color: Ink(186, 140, 255)),
        Persona(name: "Minty", color: Ink(94, 234, 200)),
        Persona(name: "Chonk", color: Ink(255, 112, 96)),
        Persona(name: "Butters", color: Ink(250, 226, 100)),
        Persona(name: "Fizz", color: Ink(120, 236, 250)),
        Persona(name: "Beet", color: Ink(232, 92, 168)),
        Persona(name: "Dumpling", color: Ink(240, 214, 184)),
        Persona(name: "Ziggy", color: Ink(140, 156, 255)),
        Persona(name: "Moss", color: Ink(120, 190, 130)),
        Persona(name: "Pudge", color: Ink(214, 156, 110)),
        Persona(name: "Lilac", color: Ink(220, 176, 250)),
        Persona(name: "Ghost", color: Ink(222, 230, 240)),
    ]

    static func firstUnused(in taken: [Persona]) -> Persona {
        if let free = cast.first(where: { !taken.contains($0) }) { return free }
        let understudy = cast[taken.count % cast.count]
        return Persona(name: "\(understudy.name) \(taken.count / cast.count + 1)", color: understudy.color)
    }
}
