/// A grid of characters, each with its own color and background. The app only has to put these on screen.
public struct AsciiCanvas: Sendable {
    public struct Glyph: Equatable, Sendable {
        public var character: Character
        public var color: Ink
        public var background: Ink
    }

    public let columns: Int
    public private(set) var lines: [[Glyph]]

    init(columns: Int, rows: Int, background: Ink) {
        self.columns = columns
        let empty = Glyph(character: " ", color: background, background: background)
        lines = Array(repeating: Array(repeating: empty, count: columns), count: rows)
    }

    public var rows: Int { lines.count }

    public var text: String {
        lines.map { line in String(line.map(\.character)) }.joined(separator: "\n")
    }

    /// Without a background, the character goes on top of whatever color is there.
    mutating func put(_ character: Character, _ color: Ink, on background: Ink? = nil, column: Int, row: Int) {
        recolor(column: column, row: row) { glyph in
            glyph = Glyph(character: character, color: color, background: background ?? glyph.background)
        }
    }

    mutating func write(_ text: String, _ color: Ink, on background: Ink? = nil, column: Int, row: Int) {
        for (offset, character) in text.enumerated() {
            put(character, color, on: background, column: column + offset, row: row)
        }
    }

    mutating func recolor(column: Int, row: Int, _ change: (inout Glyph) -> Void) {
        guard lines.indices.contains(row), (0..<columns).contains(column) else { return }
        change(&lines[row][column])
    }

    /// Spaces inside a drawing's outline cover what is behind it. Spaces outside the outline are see-through.
    mutating func stamp(_ drawing: Drawing, column: Int, row: Int) {
        for (down, line) in drawing.lines.enumerated() {
            guard let first = line.firstIndex(where: { $0 != " " }), let last = line.lastIndex(where: { $0 != " " }) else { continue }
            for across in first...last {
                let paint = drawing.paint(across: across, down: down)
                put(line[across], paint.ink, on: paint.fill, column: column + across, row: row + down)
            }
        }
    }

    /// A round pool of light that fades toward its edge. A character cell is about twice as tall as it is wide.
    mutating func shine(_ light: Ink, strength: Double, column: Int, row: Int, radius: Double) {
        let reach = Int(radius)
        for down in -(reach / 2)...(reach / 2) {
            for across in -reach...reach {
                let distance = Double(across * across + 4 * down * down).squareRoot() / radius
                guard distance < 1 else { continue }
                let share = strength * (1 - distance) * (1 - distance)
                recolor(column: column + across, row: row + down) { glyph in
                    glyph.background = glyph.background.lit(by: light, share)
                    glyph.color = glyph.color.lit(by: light, share * 0.8)
                }
            }
        }
    }

    mutating func darken(to brightness: Double, columns: ClosedRange<Int>, row: Int) {
        for column in columns {
            recolor(column: column, row: row) { glyph in
                glyph.background = glyph.background.dimmed(to: brightness)
                glyph.color = glyph.color.dimmed(to: brightness)
            }
        }
    }
}
