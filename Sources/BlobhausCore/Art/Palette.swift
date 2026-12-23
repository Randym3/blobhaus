/// The room comes in a dark and a light version.
public enum Lighting: String, Sendable {
    case night, day
}

/// Every color in the room, apart from the blobs.
public struct Palette: Sendable {
    /// Around the room, and behind anything without a color of its own.
    public let backdrop: Ink

    let floor: Ink, floorTile: Ink, floorMark: Ink
    let wallTop: Ink, wallBottom: Ink, mortar: Ink, trim: Ink, trimFill: Ink
    let sign: Ink, signTail: Ink, signFill: Ink
    let text: Ink, quietText: Ink, alarm: Ink, good: Ink, label: Ink
    let wood: Ink, woodFill: Ink, woodDark: Ink, woodDarkFill: Ink
    let metal: Ink, metalFill: Ink, screen: Ink, screenOff: Ink
    let leaf: Ink, leafDark: Ink, pot: Ink, potFill: Ink
    let couch: Ink, couchFill: Ink, rug: Ink, rugFill: Ink, loungeRug: Ink, loungeRugFill: Ink
    let sky: Ink, star: Ink, moon: Ink
    let paper: Ink, paperFill: Ink, coffee: Ink
    let books: [Ink]
    let code: [Ink]
    let roach: Ink, roachFill: Ink, roachLeg: Ink, splat: Ink
    /// How strongly lamps and screens color what is around them.
    let glow: Double
    let shadow: Double

    public static func of(_ lighting: Lighting) -> Palette { lighting == .night ? night : day }

    private static let night = Palette(
        backdrop: Ink(0x0B0D1A),
        floor: Ink(0x171B33), floorTile: Ink(0x1B203B), floorMark: Ink(0x2F3760),
        wallTop: Ink(0x1C1838), wallBottom: Ink(0x352A5E), mortar: Ink(0x4A3D7C), trim: Ink(0x8E7BD8), trimFill: Ink(0x2A2250),
        sign: Ink(0xFF8AD0), signTail: Ink(0x7CE8FF), signFill: Ink(0x130E28),
        text: Ink(0xEEF0FF), quietText: Ink(0x9AA3D0), alarm: Ink(0xFFC857), good: Ink(0x7CF5B0), label: Ink(0x0F1226),
        wood: Ink(0xF0B27A), woodFill: Ink(0x8A5236), woodDark: Ink(0xB07A56), woodDarkFill: Ink(0x4E2F2C),
        metal: Ink(0xD5DCF5), metalFill: Ink(0x7C86AE), screen: Ink(0x0C1830), screenOff: Ink(0x20243C),
        leaf: Ink(0x7BE58A), leafDark: Ink(0x2F9A6A), pot: Ink(0xF59A72), potFill: Ink(0x9C4A3C),
        couch: Ink(0x5CC8C8), couchFill: Ink(0x1F6474), rug: Ink(0xC76BD0), rugFill: Ink(0x4A2560),
        loungeRug: Ink(0xE08A6A), loungeRugFill: Ink(0x4A2A44),
        sky: Ink(0x141B4A), star: Ink(0xFFF3C4), moon: Ink(0xFFE9A8),
        paper: Ink(0x39406B), paperFill: Ink(0xDDE3F7), coffee: Ink(0xE8B98A),
        books: [Ink(0xFF7A85), Ink(0x5CC8F2), Ink(0xFFC46B), Ink(0x7BE58A), Ink(0xB48CFF), Ink(0xFF8AC9)],
        code: [Ink(0x7CF5B0), Ink(0x63E2FF), Ink(0xFF9BD6), Ink(0xFFD479), Ink(0xB9A5FF)],
        roach: Ink(0xFFB26B), roachFill: Ink(0xA8431B), roachLeg: Ink(0xE0773A), splat: Ink(0xC6F24E),
        glow: 1, shadow: 0.55
    )

    private static let day = Palette(
        backdrop: Ink(0xF3EBDD),
        floor: Ink(0xE9D9BF), floorTile: Ink(0xE3D0B2), floorMark: Ink(0xCDB591),
        wallTop: Ink(0xBFE0E2), wallBottom: Ink(0xD8EEEA), mortar: Ink(0xA5CDD0), trim: Ink(0x3F7C86), trimFill: Ink(0x9CC9CB),
        sign: Ink(0xE8457F), signTail: Ink(0x2E7FD0), signFill: Ink(0xFFFDF7),
        text: Ink(0x26304A), quietText: Ink(0x6A7390), alarm: Ink(0xD9480F), good: Ink(0x15803D), label: Ink(0xFFFDF7),
        wood: Ink(0x8A4F26), woodFill: Ink(0xD79A62), woodDark: Ink(0x5E3418), woodDarkFill: Ink(0xA66E42),
        metal: Ink(0x5A6684), metalFill: Ink(0xC3CBDD), screen: Ink(0x1B2747), screenOff: Ink(0x7A86A6),
        leaf: Ink(0x2E9E55), leafDark: Ink(0x1D7343), pot: Ink(0xFFE0CC), potFill: Ink(0xD9714E),
        couch: Ink(0x1E6E7A), couchFill: Ink(0x6CC3C4), rug: Ink(0xB04A8C), rugFill: Ink(0xF0C3DC),
        loungeRug: Ink(0xC2643E), loungeRugFill: Ink(0xF5C9A8),
        sky: Ink(0x7CC7F2), star: Ink(0xFFFFFF), moon: Ink(0xFFD23F),
        paper: Ink(0x3E4A70), paperFill: Ink(0xFFFFFF), coffee: Ink(0x7A4A28),
        books: [Ink(0xD8434E), Ink(0x2D86C8), Ink(0xE0951F), Ink(0x35984E), Ink(0x7D54D0), Ink(0xD24C97)],
        code: [Ink(0x0F8A4C), Ink(0x1667C4), Ink(0xC02673), Ink(0xB45309), Ink(0x6D3FD1)],
        roach: Ink(0xFFD0A0), roachFill: Ink(0x8E3512), roachLeg: Ink(0x7A2E10), splat: Ink(0x6FA81A),
        glow: 0.28, shadow: 0.82
    )
}
