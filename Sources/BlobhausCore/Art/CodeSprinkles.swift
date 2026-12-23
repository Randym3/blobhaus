/// Bits of code that fly out of a laptop like water from a fountain.
enum CodeSprinkles {
    private static let snippets = ["{", "}", "</>", "=>", "()", "0", "1", ";", "[]", "if", "let", "&&", "fn", "#", "++", "!=", "*", "::"]
    private static let count = 13
    private static let lifetime = 2.2

    static func paint(above desk: Cell, clock: Double, palette: Palette, on canvas: inout AsciiCanvas) {
        for index in 0..<count {
            let age = clock / lifetime + Double(index) / Double(count)
            let round = Int(age)
            let share = age - Double(round)
            // The same bit gets the same path in every frame of its life.
            var dice = Dice(seed: UInt64((desk.column * 97 + desk.row) * 1_000_003 + index * 7919 + round * 104_729))
            let drift = Double.random(in: -11...11, using: &dice)
            let peak = Double.random(in: 4...8.5, using: &dice)
            // Up fast, then slowly over the top.
            let up = peak * (1 - (1 - share) * (1 - share))
            let column = desk.column + 14 + Int((drift * share).rounded()), row = desk.row - Int(up.rounded())
            let color = palette.code.randomElement(using: &dice)!
            for (offset, character) in snippets.randomElement(using: &dice)!.enumerated() {
                canvas.recolor(column: column + offset, row: row) { glyph in
                    glyph.character = character
                    glyph.color = color.mixed(with: glyph.background, max(0, share * 1.6 - 0.7))
                }
            }
        }
    }
}
