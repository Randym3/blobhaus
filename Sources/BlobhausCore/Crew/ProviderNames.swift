extension Provider {
    /// The names people know each tool by, including the subscription behind it.
    private var nicknames: [String] {
        switch self {
        case .claude: return ["claude", "claudecode", "anthropic"]
        case .codex: return ["codex", "chatgpt", "openai", "gpt"]
        case .openCode: return ["opencode"]
        }
    }

    /// Finds the tools a person means by "ChatGPT", "claude cli", or "Codex, Open Code".
    /// Typing the start of a name is enough.
    public static func matching(_ text: String) -> [Provider] {
        let typed = text.lowercased().filter(\.isLetter)
        guard !typed.isEmpty else { return allCases }
        return allCases.filter { provider in
            provider.nicknames.contains { typed.contains($0) || $0.hasPrefix(typed) }
        }
    }
}
