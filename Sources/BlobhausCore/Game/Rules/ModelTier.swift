/// The coding models a player can use. The first tier is free and stays free.
public enum ModelTier: String, CaseIterable, Codable, Identifiable, Sendable {
    case everyday, strong, best

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .everyday: return "Everyday"
        case .strong: return "Strong"
        case .best: return "Best"
        }
    }

    public var explanation: String {
        switch self {
        case .everyday: return "Small, quick models. Always free."
        case .strong: return "Bigger models for harder work."
        case .best: return "The top models for the hardest work."
        }
    }

    /// Credits for one pass of `Prices.minutesPerPass`.
    public var price: Int? {
        switch self {
        case .everyday: return nil
        case .strong: return 60
        case .best: return 300
        }
    }
}

/// Placeholders until real ad income and real model bills are known.
public enum Prices {
    public static let creditsPerAd = 10
    public static let adsPerDay = 10
    public static let goldPerTrade = 100
    public static let creditsPerTrade = 5
    public static let creditsFromGoldPerDay = 20
    public static let minutesPerPass = 30
}
