/// Everything you can hear once. Each has a file of the same name in Resources/Sounds, made by Tools/make_sounds.py.
public enum Cue: String, CaseIterable, Sendable {
    // Menus
    case move, pick, back, refuse, buy, page
    // The story
    case murmurMochi, murmurWick, murmurSorrel, murmurClock
    case signal, paper, door, wind, glass, flare, blaze, blowOut, waves, drip, growl, rumble, flutter, toll, tick, shimmer, scribble
    /// A spark from home, or in a scene.
    case spark
    // On the road
    case step, chest, lid, item, pinHit, pinMiss, blinkLong, blinkShort, flag, met, away
    // Fights
    case slash, smash, bolt, fire, ice, hurl, knife, hammer, shot, quake, charge, heal
    case hurt, block, halfBlock, critical, miss, fall, won, levelUp, fainted
}

/// What plays underneath. Each has a file of the same name in Resources/Music.
public enum Track: String, CaseIterable, Sendable {
    /// The title, and the map.
    case title
    case home, camp
    case fields, woods, shore, cave
    /// Before something big.
    case shadow
    case battle, boss
    /// Wick, and the dark.
    case farewell
    /// The mountain, and the way home.
    case light

    static func of(_ place: Place) -> Track {
        switch place {
        case .backlogFields: return .fields
        case .legacyWoods: return .woods
        case .dependencySwamp: return .shore
        case .productionCave: return .cave
        }
    }
}
