/// One attack, or a reload. Nothing happens at once: first a wind-up, then the act lands, then a moment to recover.
struct Act: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case shoot, reload
        case power(Power)
    }

    /// The hammer clicks into place first. The bang follows when the act lands.
    static let hammerTime = 0.13

    let kind: Kind
    let startedAt: Double
    /// Where the crosshair was. Leaps and meteors go there.
    var target = Position(x: 0, y: 0)
    /// Where the hero was.
    var origin = Position(x: 0, y: 0)
    /// Below 1 is quicker.
    var pace = 1.0
    var hasClicked = false
    var hasLanded = false

    var power: Power? {
        if case .power(let power) = kind { return power }
        return nil
    }

    var windUp: Double {
        switch kind {
        case .shoot: return 0.36
        case .reload: return 1.1 * pace
        case .power(let power): return power.windUp
        }
    }

    var recovery: Double {
        switch kind {
        case .shoot: return 0.26 * pace
        case .reload: return 0.1
        case .power(let power): return power.recovery
        }
    }

    /// From 0 at the start to 1 when it lands.
    func progress(at now: Double) -> Double { min(1, (now - startedAt) / windUp) }

    func isOver(at now: Double) -> Bool { now - startedAt >= windUp + recovery }
}
