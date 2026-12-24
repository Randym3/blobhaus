/// The room comes in a dark and a light version.
public enum Lighting: String, Sendable {
    case night, day
}

/// The room itself is quiet: slate, a little wood, and warm lamps. Blobs, roaches, and calls for attention have the strong colors.
public struct Palette: Sendable {
    let wall: Ink, floor: Ink, trim: Ink
    let wood: Ink, metal: Ink, cloth: Ink, leaf: Ink
    /// Words on the wall and over heads, from the least to the most important.
    let quiet: Ink, line: Ink, strong: Ink
    let lamp: Ink
    /// How much light the lamps give.
    let lampStrength: Double
    let screen: Ink

    let alarm: Ink, good: Ink, roach: Ink, splat: Ink
    /// Pastel words would vanish on a light background, so there they get darker.
    private let nameShade: Double
    /// What stands behind a name, so it can be read on top of anything.
    let halo: Ink

    public static func of(_ lighting: Lighting) -> Palette { lighting == .night ? night : day }

    func name(_ persona: Persona) -> Ink { persona.color.dimmed(to: nameShade) }

    private static let night = Palette(
        wall: Ink(0x333A52), floor: Ink(0x3A323C), trim: Ink(0x4A5270),
        wood: Ink(0x7A5F55), metal: Ink(0x8D97B0), cloth: Ink(0x4C5680), leaf: Ink(0x4C8F6C),
        quiet: Ink(0x6B7390), line: Ink(0xB4BCD2), strong: Ink(0xF4F4F8),
        lamp: Ink(0xFFC98A), lampStrength: 1, screen: Ink(0x10131D),
        alarm: Ink(0xFFD23F), good: Ink(0x9AD8A8), roach: Ink(0xC9622E), splat: Ink(0xB9D95A),
        nameShade: 1, halo: Ink(0x020308)
    )

    private static let day = Palette(
        wall: Ink(0xD5D3CE), floor: Ink(0xCDB79E), trim: Ink(0xEDEBE6),
        wood: Ink(0xB08D74), metal: Ink(0xA9B0C0), cloth: Ink(0x7C88B4), leaf: Ink(0x5AA57A),
        quiet: Ink(0x8E8A84), line: Ink(0x4E4C4A), strong: Ink(0x1C1B1A),
        lamp: Ink(0xFFF2D0), lampStrength: 0.7, screen: Ink(0x1B1F2C),
        alarm: Ink(0xC25A00), good: Ink(0x2C7A43), roach: Ink(0xB8541F), splat: Ink(0x7FA82A),
        nameShade: 0.55, halo: Ink(0xFBFAF6)
    )
}
