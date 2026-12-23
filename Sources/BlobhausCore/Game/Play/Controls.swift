/// What the player is holding down right now, and where the mouse points.
public struct Controls: Equatable, Sendable {
    public enum Key: Hashable, Sendable {
        case up, down, left, right
        case shoot, reload, sword, fireball, lightning, dash
    }

    public private(set) var held: Set<Key> = []
    /// In cells of the screen. Nil until the mouse is used, and then the revolver aims by itself.
    private(set) var pointer: Position?

    public init() {}

    public mutating func press(_ key: Key) { held.insert(key) }
    public mutating func release(_ key: Key) { held.remove(key) }
    public mutating func releaseAll() { held = [] }
    public mutating func point(atColumn column: Double, row: Double) { pointer = Position(x: column, y: row) }

    var heading: Heading {
        func push(_ forward: Key, _ back: Key) -> Double {
            (held.contains(forward) ? 1 : 0) - (held.contains(back) ? 1 : 0)
        }
        return Heading(push(.right, .left), push(.down, .up))
    }
}
