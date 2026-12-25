/// Which game waits outside.
public enum GameMode: String, CaseIterable, Identifiable, Sendable {
    /// A map, a class that grows, and a reason to go.
    case story
    /// Fight after fight, for gold.
    case gunfights

    public var id: String { rawValue }

    public var name: String { self == .story ? "Story" : "Quick Gunfights" }

    public var summary: String {
        switch self {
        case .story: return "Pick a class and cross two worlds, one gunfight at a time."
        case .gunfights: return "Straight into the fight, with every power."
        }
    }
}
