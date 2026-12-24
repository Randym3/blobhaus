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

    /// On the hills behind the glass, and on the sill.
    private static let mountain = Position(x: 7.6, y: 11.6), sill = Position(x: 9.4, y: 16)

    func paint(clock: Double, sinceSomebodyFinished age: Double, with brush: inout Brush) {
        brush.with(colorfulness: Calm.lamplight) { brush in
            switch self {
            case .none: break
            case .farAway: StoryPainter.paintStar(at: Self.mountain, Signal.repeating(at: clock), size: 0.45, with: &brush)
            case .crooked, .byHand:
                // The whole room gets a little brighter for a moment when somebody finishes.
                let thanks = max(0, 1 - age / 3)
                let flame = self == .crooked ? 0.45 + 0.55 * Signal.repeating(at: clock) : (clock.truncatingRemainder(dividingBy: 40) < Signal.length ? 0.3 + 0.7 * Signal.brightness(at: clock.truncatingRemainder(dividingBy: 40)) : 0.85)
                LanternArt(position: Self.sill, clock: clock, flame: min(1, flame + thanks), size: 0.62).paint(with: &brush)
                guard thanks > 0 else { return }
                brush.glow(x: Self.sill.x, y: Self.sill.y - 1, radius: 30, brush.tone.ember, 0.6 * thanks)
                brush.box(left: 0, top: 0, right: Camera.columns, bottom: Camera.rows, .flat(Ink(0xFFD98A), 0.05 * thanks))
            }
        }
    }
}
