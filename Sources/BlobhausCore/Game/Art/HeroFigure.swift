import Foundation

/// Mochi on every screen that isn't a fight: the map, the camp, the bag, and the scenes of the story.
struct HeroFigure {
    enum Pose: Equatable, Sendable { case standing, walking, sitting, cheering }

    /// Nil for the days before there was a coat to put on.
    let heroClass: HeroClass?
    let clock: Double
    var pose = Pose.standing
    /// Only for the class that is being looked at. From 0 to 1 during a blow.
    var strike = 1.0

    static let plain = Ink(0xFF8AB8)

    func add(to world: inout Diorama, at spot: Vector, facing heading: Heading = Heading(0, 1), size: Double = 1) {
        let hop: Double
        switch pose {
        case .standing, .sitting: hop = 0
        case .walking: hop = abs(sin(clock * 9)) * 1.4
        case .cheering: hop = abs(sin(clock * 6)) * 4
        }
        let stretch = pose == .sitting ? 0.84 : 1 + sin(clock * 2.6) * 0.02 + (hop > 0 ? (abs(sin(clock * 9)) - 0.5) * 0.08 : 0)
        let lifted = spot + Vector(0, Float(hop * size), 0)
        world.add(model, at: lifted, facing: heading, size: size, stretch: stretch)
        world.shade(at: lifted, halfWidth: 5.4 * size)
    }

    private var model: Model {
        var blob = BlobModel(color: heroClass?.color ?? Self.plain, word: .mochi)
        blob.stride = pose == .walking ? clock * 9 : nil
        if (clock + 0.5).truncatingRemainder(dividingBy: 3.7) < 0.11 { blob.eyes = .closed }
        var model = blob.model()
        guard let heroClass else { return model }
        heroClass.dress(&model, blob, strike: strike)
        // The scarf, wound around once.
        let cloth = Material(Ink(0xD9A25A), 0.7, edge: Ink(0xFFC45C))
        model.cone(0, blob.middle - 2.2, 0, blob.radius * 1.02, top: 1, 0.8, cloth)
        model.rod(Vector(2.4, 2.4, 4.4), Vector(3.4, 0.6, 5.4), 1.6, end: 1.1, cloth)
        return model
    }
}
