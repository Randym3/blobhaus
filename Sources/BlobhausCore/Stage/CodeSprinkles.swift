/// Bits of code that fly out of a laptop like water from a fountain.
enum CodeSprinkles {
    private static let snippets = [
        "{", "}", "</>", "=>", "( )", "0", "1", ";", "[ ]", "if", "let", "&&", "fn", "#", "++", "!=", "01", "::", "*",
    ]
    private static let count = 16
    private static let lifetime = 2.0
    private static let gravity = 70.0

    static func captions(above seat: Spot, desk: Int, color: Ink, lighting: Lighting, clock: Double) -> [Caption] {
        let laptop = Position(x: seat.position.x + 1.2, y: seat.position.y)
        let source = Projection.point(of: laptop, height: 1.0)
        // Pale letters would vanish against the light room.
        let colors = lighting == .night ? [color, .mint] : [.pine, .deepTeal]
        return (0..<count).map { index in
            let age = clock / lifetime + Double(index) / Double(count)
            let round = Int(age)
            let share = age - Double(round)
            // The same bit gets the same path in every frame of its life.
            var dice = Dice(seed: UInt64(desk * 1_000_003 + index * 7919 + round * 104_729))
            let drift = Double.random(in: -34...34, using: &dice)
            let speed = Double.random(in: 70...118, using: &dice)
            let seconds = share * lifetime
            return Caption(
                text: snippets.randomElement(using: &dice)!,
                color: colors.randomElement(using: &dice)!,
                place: source.moved(right: drift * seconds, up: speed * seconds - gravity / 2 * seconds * seconds),
                size: Double.random(in: 10...17, using: &dice),
                style: .glowing,
                opacity: min(1, share * 8, (1 - share) * 2.5)
            )
        }
    }
}
