/// The pest that acts out one bug.
struct Roach: Identifiable, Sendable {
    enum State: Equatable, Sendable {
        case loose
        /// Its bug is fixed, so the next blob to reach it wins.
        case cornered
        case squashed(at: Double)
    }

    let id: Int
    let owner: AgentID
    var state: State = .loose
    var position: Position
    var target: Position
    var pausedUntil = 0.0
    var facing = Direction.south
}
