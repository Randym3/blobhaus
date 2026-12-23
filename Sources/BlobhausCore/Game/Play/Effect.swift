/// Something that only looks good and disappears by itself.
struct Effect: Sendable {
    enum Kind: Sendable {
        case number(String, Tint)
        case swing(Heading)
        case blast(radius: Double)
        case bolt(from: Position)
        case sparks(Ink)
        case puff
    }

    enum Tint: Sendable { case damage, pain, gold, healing, quiet }

    let kind: Kind
    let position: Position
    let startedAt: Double

    var lifetime: Double {
        switch kind {
        case .swing: return 0.18
        case .bolt: return 0.28
        case .blast: return 0.4
        case .sparks: return 0.45
        case .puff: return 0.5
        case .number: return 0.8
        }
    }

    /// From 0 at the start to 1 at the end.
    func age(at now: Double) -> Double { (now - startedAt) / lifetime }
}
