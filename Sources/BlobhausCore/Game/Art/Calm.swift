/// How much of their color things keep. One place to make everything quieter or louder.
/// Places and bodies are almost gray. Characters show their color in their outline, their eyes, and the glow around them.
/// Depth comes from light and dark, not from color.
enum Calm {
    static let places = 0.1
    static let bodies = 0.08
    static let outlines = 0.75
    /// Abilities, loot, and menus.
    static let things = 0.5
    /// The code and the names of the agents in the office. Their colors tell them apart.
    static let blobs = 0.62
    /// The health bar, and red warnings you have to see in time.
    static let alarms = 0.92
    /// The light that the story is about. It should be the warmest thing on screen.
    static let lamplight = 0.85
}

extension Picture.Mark {
    func calmed(to colorfulness: Double) -> Picture.Mark {
        switch self {
        case .letters(let letters):
            return .letters(letters.map { Picture.Letter(code: $0.code, x: $0.x, y: $0.y, size: $0.size, color: $0.color.calmed(to: colorfulness), opacity: $0.opacity) })
        case .shapes(let outlines, let fill):
            return .shapes(outlines, fill.calmed(to: colorfulness))
        case .lines(let outlines, let width, let color, let opacity, let isClosed):
            return .lines(outlines, width: width, color: color.calmed(to: colorfulness), opacity: opacity, isClosed: isClosed)
        case .glow(let middle, let radius, let squash, let color, let strength):
            return .glow(middle: middle, radius: radius, squash: squash, color: color.calmed(to: colorfulness), strength: strength)
        case .stamp:
            // Already calmed on the inside.
            return self
        }
    }
}

private extension Picture.Fill {
    func calmed(to colorfulness: Double) -> Picture.Fill {
        func calm(_ stops: [Picture.Stop]) -> [Picture.Stop] {
            stops.map { Picture.Stop(color: $0.color.calmed(to: colorfulness), opacity: $0.opacity, share: $0.share) }
        }
        switch self {
        case .flat(let color, let opacity): return .flat(color.calmed(to: colorfulness), opacity: opacity)
        case .fade(let stops, let start, let end): return .fade(calm(stops), from: start, to: end)
        case .round(let stops, let middle, let radius, let squash): return .round(calm(stops), middle: middle, radius: radius, squash: squash)
        }
    }
}
