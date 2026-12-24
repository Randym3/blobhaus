/// The colors of one place, by night or by day.
struct Land: Sendable {
    let skyTop: Ink, skyLow: Ink
    /// Hills and trees get closer to the sky's color the further away they are.
    let farHill: Ink, nearHill: Ink
    /// The ground at the horizon and at your feet.
    let groundFar: Ink, groundNear: Ink
    let slab: Ink
    let grass: Ink
    let water: Ink, shine: Ink
    /// What the light in the sky, or in the cave, looks like.
    let light: Ink

    static func of(_ place: Place, _ lighting: Lighting) -> Land { lighting == .night ? night(place) : day(place) }

    private static func night(_ place: Place) -> Land {
        switch place {
        case .backlogFields:
            return Land(
                skyTop: Ink(0x0B1030), skyLow: Ink(0x39508F), farHill: Ink(0x273A70), nearHill: Ink(0x18284E), groundFar: Ink(0x1E3A44), groundNear: Ink(0x0F1D29),
                slab: Ink(0x2A4652), grass: Ink(0x3C8A74), water: Ink(0x17456B), shine: Ink(0x9CD8F2), light: Ink(0xE9F0FF)
            )
        case .legacyWoods:
            return Land(
                skyTop: Ink(0x061A1C), skyLow: Ink(0x2B6A5E), farHill: Ink(0x1B4A44), nearHill: Ink(0x10302E), groundFar: Ink(0x20382C), groundNear: Ink(0x0F1D19),
                slab: Ink(0x34493C), grass: Ink(0x4F9455), water: Ink(0x124A4C), shine: Ink(0x8FE8CF), light: Ink(0xE4F7D8)
            )
        case .dependencySwamp:
            return Land(
                skyTop: Ink(0x170B30), skyLow: Ink(0x70407F), farHill: Ink(0x44286A), nearHill: Ink(0x2A1A48), groundFar: Ink(0x322549), groundNear: Ink(0x171126),
                slab: Ink(0x44355E), grass: Ink(0x7D5AA6), water: Ink(0x23406A), shine: Ink(0xC6A6FF), light: Ink(0xFFD9F0)
            )
        case .productionCave:
            return Land(
                skyTop: Ink(0x140B0D), skyLow: Ink(0x4A2118), farHill: Ink(0x3A1D1A), nearHill: Ink(0x241416), groundFar: Ink(0x3A2422), groundNear: Ink(0x170E11),
                slab: Ink(0x4C3330), grass: Ink(0x6B4038), water: Ink(0xB03A12), shine: Ink(0xFFC94F), light: Ink(0xFF9A3D)
            )
        }
    }

    private static func day(_ place: Place) -> Land {
        switch place {
        case .backlogFields:
            return Land(
                skyTop: Ink(0x8CC6F0), skyLow: Ink(0xE6F3F2), farHill: Ink(0xA9C9D6), nearHill: Ink(0x86B39C), groundFar: Ink(0xC6DDAE), groundNear: Ink(0xA3C48C),
                slab: Ink(0xDDE6C4), grass: Ink(0x5E9A55), water: Ink(0x5FAED6), shine: Ink(0xFFFFFF), light: Ink(0xFFF3C4)
            )
        case .legacyWoods:
            return Land(
                skyTop: Ink(0x9CCFC4), skyLow: Ink(0xEAF3DC), farHill: Ink(0xA3C7AE), nearHill: Ink(0x74A483), groundFar: Ink(0xB9CE9C), groundNear: Ink(0x93B078),
                slab: Ink(0xD2DBB6), grass: Ink(0x4B8447), water: Ink(0x5BAAA6), shine: Ink(0xFFFFFF), light: Ink(0xFFF3C4)
            )
        case .dependencySwamp:
            return Land(
                skyTop: Ink(0xC0ACDE), skyLow: Ink(0xF6E6EE), farHill: Ink(0xC3AED2), nearHill: Ink(0x9C86B4), groundFar: Ink(0xD0C2D8), groundNear: Ink(0xAE9CBC),
                slab: Ink(0xE0D6E4), grass: Ink(0x7D5E9C), water: Ink(0x7C93C8), shine: Ink(0xFFFFFF), light: Ink(0xFFE9F4)
            )
        case .productionCave:
            return Land(
                skyTop: Ink(0x9C7B70), skyLow: Ink(0xE4C3A8), farHill: Ink(0xB98F7E), nearHill: Ink(0x94705F), groundFar: Ink(0xD8BFAE), groundNear: Ink(0xB3968A),
                slab: Ink(0xE6D3C4), grass: Ink(0x9A6A54), water: Ink(0xE8642A), shine: Ink(0xFFE08A), light: Ink(0xFFB25E)
            )
        }
    }
}
