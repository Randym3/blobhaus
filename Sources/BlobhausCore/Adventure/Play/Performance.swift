import Foundation

/// One action being carried out, from the first step to the last hit and back.
struct Performance: Sendable {
    struct Strike: Sendable {
        let time: Double
        let targets: [Fighter.ID]
        /// Whether the player pressed the button at the right moment.
        var isTimed = false
        /// Pressed too soon. There is one try for each hit, so hammering the button doesn't help.
        var isSpoiled = false
    }

    let actor: Fighter.ID
    let action: Action
    let startedAt: Double
    var strikes: [Strike]
    /// How many strikes have landed.
    var landed = 0
    let endsAt: Double
    /// When something thrown leaves the hand.
    var flight = 0.42

    static let approach = 0.34
    static let retreat = 0.42

    var next: Strike? { strikes.indices.contains(landed) ? strikes[landed] : nil }
    var last: Strike? { landed > 0 ? strikes[landed - 1] : nil }

    /// `pause` is how long the actor holds back before the first hit. Enemies vary it, so you have to watch them.
    init(actor: Fighter.ID, action: Action, targets: [[Fighter.ID]], pause: Double, beat: Double, now: Double) {
        self.actor = actor
        self.action = action
        startedAt = now
        let first: Double
        switch action.style {
        case .slash, .smash: first = Self.approach + pause
        case .gather: first = 0.55
        case .spell, .meteor: first = 0.55 + pause
        case .hurl, .knives, .shoot, .quake: first = 0.45 + pause
        }
        strikes = targets.enumerated().map { Strike(time: now + first + Double($0) * beat, targets: $1) }
        endsAt = (strikes.last?.time ?? now) + (action.style == .meteor || action.style == .quake ? 0.75 : 0.5)
    }

    /// Seconds until the next hit.
    func untilNext(at now: Double) -> Double? { next.map { $0.time - now } }

    /// Takes one press of the button. Returns true when it was at the right moment.
    mutating func press(at now: Double, window: Double) -> Bool {
        guard let next, !next.isTimed, !next.isSpoiled, now - startedAt > 0.2 else { return false }
        if next.time - now <= window {
            strikes[landed].isTimed = true
        } else {
            strikes[landed].isSpoiled = true
        }
        return strikes[landed].isTimed
    }
}
