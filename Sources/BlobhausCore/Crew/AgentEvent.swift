public struct AgentEvent: Equatable, Sendable {
    public let agent: AgentID
    public let parent: AgentID?
    public let project: String
    public let happening: Happening

    public init(agent: AgentID, parent: AgentID? = nil, project: String, happening: Happening) {
        self.agent = agent
        self.parent = parent
        self.project = project
        self.happening = happening
    }
}

public enum Happening: Equatable, Sendable {
    case arrived
    case gotNewTask
    case resumedTask
    case startedTool(ToolUse)
    case finishedTool(ToolUse)
    case failedTool(ToolUse)
    case neededYou(String)
    case finishedTurn
    case brokeDown(String)
    case reportedBack
    case left

    /// Reports can arrive late. These never bring back an agent that is already gone.
    var isFarewell: Bool {
        switch self {
        case .finishedTool, .finishedTurn, .reportedBack, .left: return true
        case .arrived, .gotNewTask, .resumedTask, .startedTool, .failedTool, .neededYou, .brokeDown: return false
        }
    }
}

public struct ToolUse: Equatable, Sendable {
    public enum Kind: Sendable { case coding, running, researching, discussing, askingYou }

    public let kind: Kind
    /// Shown to the person, such as "Room.swift" or "npm test --watch".
    public let subject: String
    /// Identifies retries of the same thing, such as "npm test".
    public let check: String

    public init(kind: Kind, subject: String, check: String? = nil) {
        self.kind = kind
        self.subject = subject
        self.check = check ?? subject
    }

    var activity: Activity {
        switch kind {
        case .coding: return .coding(subject)
        case .running: return .running(subject)
        case .researching: return .researching(subject)
        case .discussing: return .discussing(subject)
        case .askingYou: return .askingYou(subject)
        }
    }

    var workplace: Station {
        switch kind {
        case .coding, .running: return .desk
        case .researching: return .bookshelf
        case .discussing, .askingYou: return .meetingTable
        }
    }
}
