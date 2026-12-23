public enum Provider: String, CaseIterable, Codable, Sendable {
    case claude, codex, openCode

    public var displayName: String {
        switch self {
        case .claude: return "Claude Code"
        case .codex: return "Codex"
        case .openCode: return "OpenCode"
        }
    }
}

public struct AgentID: Hashable, Sendable {
    public let provider: Provider
    public let session: String

    public init(provider: Provider, session: String) {
        self.provider = provider
        self.session = session
    }
}

public enum Activity: Equatable, Sendable {
    case thinking
    case coding(String)
    case running(String)
    case researching(String)
    case discussing(String)
    case askingYou(String)
    case reportingBack
    case resting

    var isWorking: Bool {
        switch self {
        case .thinking, .coding, .running, .researching: return true
        case .discussing, .askingYou, .reportingBack, .resting: return false
        }
    }
}

/// One failure. In the room, each bug is one roach.
public struct Bug: Identifiable, Equatable, Sendable {
    public let id: Int
    /// What has to succeed before this bug counts as fixed, such as "npm test".
    public let check: String
}

public struct Agent: Identifiable, Equatable, Sendable {
    public let id: AgentID
    public let parent: AgentID?
    public let persona: Persona
    public internal(set) var project: String
    public internal(set) var activity: Activity = .thinking
    /// Outlives short tool calls, so an agent thinking between two file reads stays at the bookshelf.
    public internal(set) var workplace: Station = .desk
    public internal(set) var bugs: [Bug] = []
    var lastHeardFrom: Double
}
