/// ASCII art plus its colors. `paint` has the same shape as `art`, with one letter per character
/// that picks from `colors`. Characters without a letter use `base`.
struct Drawing: Sendable {
    struct Paint: Sendable {
        let ink: Ink
        /// The color behind the character. Without one, the character is see-through.
        var fill: Ink?
    }

    let lines: [[Character]]
    private let letters: [[Character]]
    private let base: Paint
    private let colors: [Character: Paint]

    init(_ art: String, paint: String = "", base: Paint, colors: [Character: Paint] = [:]) {
        lines = Self.split(art)
        letters = Self.split(paint)
        self.base = base
        self.colors = colors
    }

    var height: Int { lines.count }

    func paint(across: Int, down: Int) -> Paint {
        guard letters.indices.contains(down), letters[down].indices.contains(across) else { return base }
        return colors[letters[down][across]] ?? base
    }

    private static func split(_ text: String) -> [[Character]] {
        text.split(separator: "\n", omittingEmptySubsequences: false).map(Array.init)
    }
}
