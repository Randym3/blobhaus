import BlobhausCore

/// How much thinking a piece of work needs. The lead picks one of these, and the menu knows the model for it,
/// because model names change every few months and the lead may not know the new ones.
public enum Level: String, CaseIterable, Codable, Sendable {
    case light, standard, deep

    /// Tells the lead, and the person in Settings, when to use it.
    public var purpose: String {
        switch self {
        case .light: return "small, clear changes: renames, text, simple tests, looking something up"
        case .standard: return "everyday coding with a clear goal"
        case .deep: return "hard problems: tricky bugs, design, many files, security"
        }
    }
}

/// Which model each tool uses for each level. An empty entry leaves the choice to the tool.
public struct ModelMenu: Codable, Equatable, Sendable {
    private var models: [String: [String: String]]

    /// Claude's names always mean the newest model of their kind. Fable is left out, because some plans bill it separately.
    /// OpenCode uses whatever the person set up there, so nothing can be known.
    public static let usual = ModelMenu(models: [
        Provider.claude.rawValue: ["light": "haiku", "standard": "sonnet", "deep": "opus"],
        Provider.codex.rawValue: ["light": "gpt-6-luna", "standard": "gpt-6.2-sol", "deep": "gpt-6.3-astra"],
    ])

    public subscript(provider: Provider, level: Level) -> String? {
        get { models[provider.rawValue]?[level.rawValue].flatMap { $0.isEmpty ? nil : $0 } }
        set { models[provider.rawValue, default: [:]][level.rawValue] = newValue }
    }
}
