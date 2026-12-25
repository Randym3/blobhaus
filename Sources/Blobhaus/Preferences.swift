import AppKit

/// The names under which the person's choices are saved.
enum Preference {
    static let appearance = "appearance"
    static let showsNames = "showsNames"
    static let showsCode = "showsCode"
    static let difficulty = "difficulty"
    static let gameMode = "gameMode"
    /// For the quick gunfights. In the story, you choose on the way.
    static let heroClass = "heroClass"
    static let remembers = "remembers"
    static let showsChat = "showsChat"
    static let lead = "chatLead"
    static let letsOpenCodeWork = "letsOpenCodeWork"
    static let models = "chatModels"
}

enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "Match my Mac"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    /// Changes every window at once, sheets and settings included.
    @MainActor
    func apply() {
        switch self {
        case .system: NSApplication.shared.appearance = nil
        case .light: NSApplication.shared.appearance = NSAppearance(named: .aqua)
        case .dark: NSApplication.shared.appearance = NSAppearance(named: .darkAqua)
        }
    }
}
