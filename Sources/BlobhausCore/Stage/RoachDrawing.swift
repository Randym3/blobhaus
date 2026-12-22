enum RoachDrawing {
    static func layers(for roach: Roach, clock: Double) -> [Layer] {
        let picture = Picture(name: "roach-\(look(of: roach, clock: clock))", place: Projection.point(of: roach.position))
        return [Layer(depth: Projection.depth(of: roach.position), picture: picture)]
    }

    private static func look(of roach: Roach, clock: Double) -> String {
        let step = Int(clock * 14) % 2
        switch roach.state {
        case .loose: return "\(roach.facing)-\(roach.position == roach.target ? 0 : step)"
        case .cornered: return "flipped-\(step)"
        case .squashed: return "splat"
        }
    }
}
