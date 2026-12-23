/// Which game waits outside.
public enum GameMode: String, CaseIterable, Identifiable, Sendable {
    /// Classes, levels, and fights in turns.
    case turns
    /// The revolver, the sword, and quick feet.
    case action

    public var id: String { rawValue }

    public var name: String { self == .turns ? "Turn-Based RPG" : "Gunfights" }

    public var summary: String {
        switch self {
        case .turns: return "Pick a class, cross two worlds, and fight in turns."
        case .action: return "Aim, shoot, and dodge in real time."
        }
    }
}
