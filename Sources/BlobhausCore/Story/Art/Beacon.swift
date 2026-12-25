/// The part of the story that reaches into the real workroom: a light in its window.
public enum Beacon: Equatable, Sendable {
    /// Before the story has begun.
    case none
    /// On the mountain, for as long as Mochi is on the way.
    case farAway
    /// The lantern is back on the sill. It gives the signal because of a bad wire.
    case crooked
    /// It burns steadily, and gives the signal by hand, once in a while.
    case byHand

}
