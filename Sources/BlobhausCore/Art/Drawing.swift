/// ASCII art plus its colors. `paint` has the same shape as `art`, with one letter per character
/// that picks from `colors`. Characters without a letter use `base`.
struct Drawing: Sendable {
    let lines: [[Character]]
    private let letters: [[Character]]
    private let base: Ink
    private let colors: [Character: Ink]

    init(_ art: String, paint: String = "", base: Ink, colors: [Character: Ink] = [:]) {
        lines = Self.split(art)
        letters = Self.split(paint)
        self.base = base
        self.colors = colors
    }

    var height: Int { lines.count }

    func color(across: Int, down: Int) -> Ink {
        guard letters.indices.contains(down), letters[down].indices.contains(across) else { return base }
        return colors[letters[down][across]] ?? base
    }

    private static func split(_ text: String) -> [[Character]] {
        text.split(separator: "\n", omittingEmptySubsequences: false).map(Array.init)
    }
}
