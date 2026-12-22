/// ASCII art plus its colors. `paint` has the same shape as `art`, with one letter per character
/// that picks a color from `colors`. Characters without a letter use `base`.
struct Drawing: Sendable {
    let lines: [[Character]]
    private let paint: [[Character]]
    private let base: Color
    private let colors: [Character: Color]

    init(_ art: String, paint: String = "", base: Color, colors: [Character: Color] = [:]) {
        lines = Self.split(art)
        self.paint = Self.split(paint)
        self.base = base
        self.colors = colors
    }

    var height: Int { lines.count }

    func color(across: Int, down: Int) -> Color {
        guard paint.indices.contains(down), paint[down].indices.contains(across) else { return base }
        return colors[paint[down][across]] ?? base
    }

    private static func split(_ text: String) -> [[Character]] {
        text.split(separator: "\n", omittingEmptySubsequences: false).map(Array.init)
    }
}
