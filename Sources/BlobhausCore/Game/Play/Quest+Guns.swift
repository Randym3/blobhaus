/// Bullets are too fast to see. A shot hits at the same moment as the bang.
extension Quest {
    enum GunshotEnd: Equatable {
        case foe(Int, at: Position)
        case hero(at: Position)
        case cover(at: Position)
        case nothing
    }

    /// The first thing in a straight line from the barrel.
    func gunshot(from muzzle: Position, _ heading: Heading, at target: Target, ignoring ownCover: Cover.ID?) -> GunshotEnd {
        var spot = muzzle
        while Self.arena.keepInside(spot) == spot {
            if isCovered(spot, from: target, ignoring: ownCover) { return .cover(at: spot) }
            switch target {
            case .hero:
                if spot.distance(to: hero.position) < Hero.radius { return .hero(at: spot) }
            case .foes:
                // A little wider than the body, so a near miss with the mouse counts.
                if let index = foes.firstIndex(where: { $0.hasArrived(at: clock) && $0.position.distance(to: spot) < $0.radius(at: clock) + 1.5 }) {
                    return .foe(index, at: spot)
                }
            }
            spot = spot.moved(heading, by: 1)
        }
        return .nothing
    }
}
