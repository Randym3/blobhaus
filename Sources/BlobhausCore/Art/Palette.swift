/// The room comes in a dark and a light version.
public enum Lighting: String, Sendable {
    case night, day
}

/// The room is drawn in gray lines on one plain color. Only blobs, roaches, and calls for attention have a color.
public struct Palette: Sendable {
    /// Behind and around everything.
    public let background: Ink

    /// From the least to the most important lines.
    let faint: Ink, quiet: Ink, line: Ink, strong: Ink

    let alarm: Ink, good: Ink, roach: Ink, splat: Ink
    /// Pastel blobs would vanish on a light background, so there they get darker.
    private let blobShade: Double

    public static func of(_ lighting: Lighting) -> Palette { lighting == .night ? night : day }

    func blob(_ persona: Persona) -> Ink { persona.color.dimmed(to: blobShade) }

    private static let night = Palette(
        background: Ink(0x0E0E12),
        faint: Ink(0x2A2A32), quiet: Ink(0x5A5A66), line: Ink(0x9A9AA6), strong: Ink(0xEDEDF2),
        alarm: Ink(0xFFD23F), good: Ink(0x9AD8A8), roach: Ink(0xF07A3A), splat: Ink(0xB9D95A),
        blobShade: 1
    )

    private static let day = Palette(
        background: Ink(0xF3F1EC),
        faint: Ink(0xD8D5CD), quiet: Ink(0xA09D96), line: Ink(0x5E5C58), strong: Ink(0x1C1B1A),
        alarm: Ink(0xC25A00), good: Ink(0x2C7A43), roach: Ink(0xB8430F), splat: Ink(0x5F8A10),
        blobShade: 0.62
    )
}
