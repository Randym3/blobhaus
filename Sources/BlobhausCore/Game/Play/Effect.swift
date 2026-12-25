/// Something that only looks good and disappears by itself.
struct Effect: Sendable {
    enum Kind: Sendable {
        case number(String, Tint)
        case swing(Heading, isMirrored: Bool)
        case blast(radius: Double)
        /// From whoever it hit before, or from above.
        case bolt(from: Position, isFromSky: Bool)
        /// Something hits a raised shield.
        case clang(Heading)
        case sparks(Ink)
        case puff
        /// The hammer of the revolver.
        case click
        /// Where a bullet goes in.
        case impact
        /// The fire that leaves the barrel.
        case muzzle(Heading, isEvil: Bool)
        case smoke
        /// Bits of cover that a shot knocks off.
        case chips(Heading)
        /// A shield that breaks.
        case shatter(radius: Double)
        /// An empty shell that hops away.
        case shell(toLeft: Bool)
        /// A ring on the water.
        case ripple
        case dust
        /// A cut across the body.
        case slash(isMirrored: Bool)
        case frost
        /// Rises around whoever feels better.
        case sparkle
        /// A wave along the ground.
        case ring(radius: Double)
    }

    enum Tint: Sendable { case damage, pain, gold, healing, shield, quiet }

    let kind: Kind
    let position: Position
    let startedAt: Double

    var lifetime: Double {
        switch kind {
        case .muzzle, .impact: return 0.16
        case .click, .slash: return 0.3
        case .swing, .clang: return 0.2
        case .bolt: return 0.28
        case .chips, .blast, .shatter: return 0.45
        case .sparks, .dust: return 0.45
        case .puff, .ring: return 0.5
        case .shell: return 0.7
        case .number, .frost, .sparkle: return 0.8
        case .smoke: return 1.1
        case .ripple: return 1.5
        }
    }

    /// From 0 at the start to 1 at the end.
    func age(at now: Double) -> Double { (now - startedAt) / lifetime }
}

extension Effect.Kind {
    /// What it sounds like, unless whoever makes it says so.
    var cue: Cue? {
        switch self {
        case .clang: return .block
        case .shatter: return .glass
        default: return nil
        }
    }
}
