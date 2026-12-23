/// What the player is holding down right now.
public struct Controls: Equatable, Sendable {
    public enum Key: Hashable, Sendable {
        case up, down, left, right
        case sword, fireball, lightning, dash
    }

    public private(set) var held: Set<Key> = []

    public init() {}

    public mutating func press(_ key: Key) { held.insert(key) }
    public mutating func release(_ key: Key) { held.remove(key) }
    public mutating func releaseAll() { held = [] }

    var heading: Heading {
        func push(_ forward: Key, _ back: Key) -> Double {
            (held.contains(forward) ? 1 : 0) - (held.contains(back) ? 1 : 0)
        }
        return Heading(push(.right, .left), push(.down, .up))
    }
}
