/// Takes the damage until it breaks. Then its owner is stunned for a moment. Left alone, it comes back.
struct Shield: Sendable {
    /// How long its owner can't do anything after it breaks.
    static let stunTime = 0.9
    private static let restTime = 6.0
    /// The share that comes back each second.
    private static let recovery = 0.5

    let full: Double
    private(set) var left: Double
    private(set) var hurtAt = -10.0
    private(set) var brokenAt = -10.0

    init(_ full: Double) {
        self.full = full
        left = full
    }

    var isUp: Bool { left > 0 }

    func isOwnerStunned(at now: Double) -> Bool { now - brokenAt < Self.stunTime }

    /// Returns true when this hit breaks it.
    mutating func hurt(_ damage: Double, now: Double) -> Bool {
        left = max(0, left - damage)
        hurtAt = now
        if !isUp { brokenAt = now }
        return !isUp
    }

    mutating func recover(by seconds: Double, now: Double) {
        guard left < full, now - hurtAt > Self.restTime else { return }
        left = min(full, left + full * Self.recovery * seconds)
    }

    mutating func restore() { left = full }
}
