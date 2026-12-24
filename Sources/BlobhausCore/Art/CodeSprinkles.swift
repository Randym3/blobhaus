/// Bits of code that fly out of a laptop like water from a fountain.
enum CodeSprinkles {
    private static let snippets = ["{", "}", "</>", "=>", "()", "0", "1", ";", "[]", "if", "let", "&&", "fn", "#", "++", "!=", "*", "::"]
    private static let count = 10
    private static let lifetime = 2.2

    static func paint(above desk: Cell, color: Ink, clock: Double, with brush: inout Brush) {
        for index in 0..<count {
            let age = clock / lifetime + Double(index) / Double(count)
            let round = Int(age)
            let share = age - Double(round)
            // The same bit gets the same path in every frame of its life.
            // Counted in 64 bits, because an Int in a browser only has 32.
            var dice = Dice(seed: UInt64(desk.column * 97 + desk.row) * 1_000_003 + UInt64(index * 7919) + UInt64(round) * 104_729)
            let drift = Double.random(in: -11...11, using: &dice)
            let peak = Double.random(in: 4...8.5, using: &dice)
            // Up fast, then slowly over the top.
            let up = peak * (1 - (1 - share) * (1 - share))
            brush.write(
                snippets.randomElement(using: &dice)!, x: Double(desk.column) + 13.5 + drift * share, y: Double(desk.row) + 0.5 - up,
                size: 0.9 + 0.5 * share, color, opacity: min(1, share * 8) * min(1, 1.5 * (1 - share))
            )
        }
    }
}
