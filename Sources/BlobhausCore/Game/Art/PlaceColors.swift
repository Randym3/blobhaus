/// The colors of one outside place, by night and by day.
struct PlaceColors: Sendable {
    let skyTop: Ink, skyBottom: Ink, hill: Ink
    let ground: Ink, groundTile: Ink, mark: Ink, flower: Ink
    let leaf: Ink, trunk: Ink
    let water: Ink, foam: Ink
    let lamp: Ink

    static func of(_ place: Place, _ lighting: Lighting) -> PlaceColors {
        switch (place, lighting) {
        case (.backlogFields, .night):
            return PlaceColors(
                skyTop: Ink(0x0E1238), skyBottom: Ink(0x3A2C6B), hill: Ink(0x1D2A4E),
                ground: Ink(0x14322F), groundTile: Ink(0x173832), mark: Ink(0x3F8F5F), flower: Ink(0xFFB3D9),
                leaf: Ink(0x3FBF7A), trunk: Ink(0x8A5A44), water: Ink(0x1C4F8C), foam: Ink(0x8FD8FF), lamp: Ink(0xFFC46B)
            )
        case (.backlogFields, .day):
            return PlaceColors(
                skyTop: Ink(0x7CC7F2), skyBottom: Ink(0xDDF2F5), hill: Ink(0x9CCB9A),
                ground: Ink(0xB9DD8F), groundTile: Ink(0xB0D685), mark: Ink(0x5E9A45), flower: Ink(0xE8457F),
                leaf: Ink(0x4FAF5A), trunk: Ink(0x8A5A34), water: Ink(0x58B4E8), foam: Ink(0xFFFFFF), lamp: Ink(0xFFD23F)
            )
        case (.legacyWoods, .night):
            return PlaceColors(
                skyTop: Ink(0x0A1420), skyBottom: Ink(0x1B3A3A), hill: Ink(0x10262A),
                ground: Ink(0x1E2620), groundTile: Ink(0x232B22), mark: Ink(0x6B7F4A), flower: Ink(0xFF8A5C),
                leaf: Ink(0x2C8A5A), trunk: Ink(0x6E4B3A), water: Ink(0x1F4C5C), foam: Ink(0x7CE8D0), lamp: Ink(0xC6F24E)
            )
        case (.legacyWoods, .day):
            return PlaceColors(
                skyTop: Ink(0xA9D8C0), skyBottom: Ink(0xE6F0CF), hill: Ink(0x7FB08A),
                ground: Ink(0xD2C99A), groundTile: Ink(0xCAC090), mark: Ink(0x7E8440), flower: Ink(0xD9480F),
                leaf: Ink(0x3E8F52), trunk: Ink(0x74492E), water: Ink(0x5FB3B0), foam: Ink(0xF4FFFB), lamp: Ink(0xF2B705)
            )
        case (.dependencySwamp, .night):
            return PlaceColors(
                skyTop: Ink(0x1A0F2E), skyBottom: Ink(0x4A2458), hill: Ink(0x2A1840),
                ground: Ink(0x26203A), groundTile: Ink(0x2B2440), mark: Ink(0x7A6AA8), flower: Ink(0x9CF06B),
                leaf: Ink(0x7A5AC0), trunk: Ink(0x5A3F5E), water: Ink(0x1E6B5C), foam: Ink(0x9CF06B), lamp: Ink(0xB6FF6B)
            )
        case (.dependencySwamp, .day):
            return PlaceColors(
                skyTop: Ink(0xD9B8E8), skyBottom: Ink(0xFBE6EE), hill: Ink(0xB79ACB),
                ground: Ink(0xD9CCE0), groundTile: Ink(0xD1C3DA), mark: Ink(0x8A72A8), flower: Ink(0x4E9A1E),
                leaf: Ink(0x9A78C8), trunk: Ink(0x6E4B6E), water: Ink(0x7CCB9A), foam: Ink(0xF7FFE8), lamp: Ink(0xA6D92E)
            )
        case (.productionCave, .night):
            return PlaceColors(
                skyTop: Ink(0x0B0A12), skyBottom: Ink(0x2A1622), hill: Ink(0x3A2430),
                ground: Ink(0x221B26), groundTile: Ink(0x271F2B), mark: Ink(0x6A4A58), flower: Ink(0xFF7A4D),
                leaf: Ink(0x5A4656), trunk: Ink(0x4A3642), water: Ink(0xB8401F), foam: Ink(0xFFD479), lamp: Ink(0xFF8A3D)
            )
        case (.productionCave, .day):
            return PlaceColors(
                skyTop: Ink(0xA08C8C), skyBottom: Ink(0xD9C2B4), hill: Ink(0x8A7272),
                ground: Ink(0xDCCABB), groundTile: Ink(0xD4C0B0), mark: Ink(0xA08070), flower: Ink(0xC2410C),
                leaf: Ink(0x9A8480), trunk: Ink(0x7A6260), water: Ink(0xF07A3C), foam: Ink(0xFFF0B8), lamp: Ink(0xFFB46B)
            )
        }
    }
}
