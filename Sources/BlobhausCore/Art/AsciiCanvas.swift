/// A grid of colored characters on one plain background. The app only has to put these on screen.
public struct AsciiCanvas: Sendable {
    public struct Glyph: Equatable, Sendable {
        public var character: Character
        public var color: Ink
    }

    public let columns: Int
    public let background: Ink
    public private(set) var lines: [[Glyph]]

    init(columns: Int, rows: Int, background: Ink) {
        self.columns = columns
        self.background = background
        let empty = Glyph(character: " ", color: background)
        lines = Array(repeating: Array(repeating: empty, count: columns), count: rows)
    }

    public var rows: Int { lines.count }

    public var text: String {
        lines.map { line in String(line.map(\.character)) }.joined(separator: "\n")
    }

    mutating func put(_ character: Character, _ color: Ink, column: Int, row: Int) {
        guard lines.indices.contains(row), (0..<columns).contains(column) else { return }
        lines[row][column] = Glyph(character: character, color: color)
    }

    mutating func write(_ text: String, _ color: Ink, column: Int, row: Int) {
        for (offset, character) in text.enumerated() { put(character, color, column: column + offset, row: row) }
    }

    /// Spaces inside a drawing's outline cover what is behind it. Spaces outside the outline are see-through.
    mutating func stamp(_ drawing: Drawing, column: Int, row: Int) {
        for (down, line) in drawing.lines.enumerated() {
            guard let first = line.firstIndex(where: { $0 != " " }), let last = line.lastIndex(where: { $0 != " " }) else { continue }
            for across in first...last {
                put(line[across], drawing.color(across: across, down: down), column: column + across, row: row + down)
            }
        }
    }
}
