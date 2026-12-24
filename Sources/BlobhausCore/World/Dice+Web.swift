#if os(WASI)
// In a browser, Swift 6.1's own version of these now and then throws again and again and never stops, which freezes the game.
// It happens in the step that makes every number exactly as likely as the others. A game doesn't need that step, so these leave it out.
// Swift picks them by itself wherever `using: &dice` is a `Dice`.

private extension Dice {
    /// From 0 up to, but not including, 1.
    mutating func share() -> Double { Double(next() >> 11) / 9_007_199_254_740_992 }
    mutating func number(below count: Int) -> Int { Int(next() % UInt64(count)) }
}

extension Double {
    static func random(in range: ClosedRange<Double>, using dice: inout Dice) -> Double { range.lowerBound + dice.share() * (range.upperBound - range.lowerBound) }
    static func random(in range: Range<Double>, using dice: inout Dice) -> Double { range.lowerBound + dice.share() * (range.upperBound - range.lowerBound) }
}

extension Int {
    static func random(in range: ClosedRange<Int>, using dice: inout Dice) -> Int { range.lowerBound + dice.number(below: range.count) }
    static func random(in range: Range<Int>, using dice: inout Dice) -> Int { range.lowerBound + dice.number(below: range.count) }
}

extension Bool {
    static func random(using dice: inout Dice) -> Bool { dice.next() >> 63 == 1 }
}

extension Collection {
    func randomElement(using dice: inout Dice) -> Element? { isEmpty ? nil : self[index(startIndex, offsetBy: dice.number(below: count))] }
}
#endif
