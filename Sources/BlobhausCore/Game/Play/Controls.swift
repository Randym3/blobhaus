/// What the player is holding down right now, and where the mouse points.
public struct Controls: Equatable, Sendable {
    public enum Key: Hashable, Sendable {
        case up, down, left, right
        case shoot, reload, dash
        /// What only your class can do.
        case strike, first, second, finale
        case potion
        /// For menus, the map, and scenes.
        case confirm, click, back, bag, swap, notebook
    }

    public private(set) var held: Set<Key> = []
    /// What went down since the last look, even if it is up again already. A tap on a trackpad is that short.
    private(set) var fresh: [Key] = []
    /// In cells of the screen. Nil until the mouse is used, and then the revolver aims by itself.
    private(set) var pointer: Position?

    public init() {}

    public mutating func press(_ key: Key) {
        if held.insert(key).inserted { fresh.append(key) }
    }
    /// Call this after the game has seen the controls.
    public mutating func forgetFreshPresses() { fresh = [] }
    public mutating func release(_ key: Key) { held.remove(key) }
    public mutating func releaseAll() {
        held = []
        fresh = []
    }
    public mutating func point(atColumn column: Double, row: Double) { pointer = Position(x: column, y: row) }

    /// The finger is gone, so the revolver aims by itself again.
    public mutating func stopPointing() { pointer = nil }

    var heading: Heading {
        func push(_ forward: Key, _ back: Key) -> Double {
            (held.contains(forward) ? 1 : 0) - (held.contains(back) ? 1 : 0)
        }
        return Heading(push(.right, .left), push(.down, .up))
    }
}
