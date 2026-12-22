/// A blob's name and color. They travel together, so Mochi is always pink.
public struct Persona: Equatable, Sendable {
    public let name: String
    public let color: Color

    static let cast: [Persona] = [
        Persona(name: "Mochi", color: Color(255, 138, 184)),
        Persona(name: "Pickle", color: Color(142, 224, 92)),
        Persona(name: "Bloop", color: Color(92, 190, 255)),
        Persona(name: "Nacho", color: Color(255, 176, 64)),
        Persona(name: "Grimble", color: Color(186, 140, 255)),
        Persona(name: "Minty", color: Color(94, 234, 200)),
        Persona(name: "Chonk", color: Color(255, 112, 96)),
        Persona(name: "Butters", color: Color(250, 226, 100)),
        Persona(name: "Fizz", color: Color(120, 236, 250)),
        Persona(name: "Beet", color: Color(232, 92, 168)),
        Persona(name: "Dumpling", color: Color(240, 214, 184)),
        Persona(name: "Ziggy", color: Color(140, 156, 255)),
        Persona(name: "Moss", color: Color(120, 190, 130)),
        Persona(name: "Pudge", color: Color(214, 156, 110)),
        Persona(name: "Lilac", color: Color(220, 176, 250)),
        Persona(name: "Ghost", color: Color(222, 230, 240)),
    ]

    static func firstUnused(in taken: [Persona]) -> Persona {
        if let free = cast.first(where: { !taken.contains($0) }) { return free }
        let understudy = cast[taken.count % cast.count]
        return Persona(name: "\(understudy.name) \(taken.count / cast.count + 1)", color: understudy.color)
    }
}
