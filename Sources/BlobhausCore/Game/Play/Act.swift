/// One attack, or a reload. Nothing happens at once: first a wind-up, then the act lands, then a moment to recover.
struct Act: Equatable, Sendable {
    enum Kind: Sendable { case sword, shoot, reload, fireball, lightning }

    let kind: Kind
    let startedAt: Double
    var hasLanded = false

    var windUp: Double {
        switch kind {
        case .sword: return 0.07
        case .shoot: return 0.3
        case .reload: return 1.1
        case .fireball: return 0.22
        case .lightning: return 0.3
        }
    }

    var recovery: Double {
        switch kind {
        case .sword: return 0.24
        case .shoot: return 0.26
        case .reload: return 0.1
        case .fireball, .lightning: return 0.2
        }
    }

    /// From 0 at the start to 1 when it lands.
    func progress(at now: Double) -> Double { min(1, (now - startedAt) / windUp) }

    func isOver(at now: Double) -> Bool { now - startedAt >= windUp + recovery }
}
