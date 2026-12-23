/// Loot on the ground.
struct Drop: Sendable {
    enum Kind: Equatable, Sendable {
        case gold(Int)
        /// Restores health.
        case heart
        /// Restores focus.
        case coffee
    }

    static let lifetime = 14.0

    let kind: Kind
    let droppedAt: Double
    var position: Position
}
