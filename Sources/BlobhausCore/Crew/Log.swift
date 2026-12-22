import Foundation

/// What happened lately, in words. Newest first.
public struct Log: Equatable, Sendable {
    public struct Entry: Identifiable, Equatable, Sendable {
        public let id: Int
        public let agent: AgentID
        public let persona: Persona
        public let words: String
        public let isTrouble: Bool
        public let date: Date
    }

    public private(set) var entries: [Entry] = []
    private var entriesSoFar = 0

    static let mostEntries = 200

    mutating func write(_ event: AgentEvent, by agent: Agent, on date: Date) {
        guard let words = event.happening.words(for: agent) else { return }
        if entries.first(where: { $0.agent == agent.id })?.words == words { return }
        entriesSoFar += 1
        entries.insert(
            Entry(
                id: entriesSoFar, agent: agent.id, persona: agent.persona, words: words,
                isTrouble: event.happening.isTrouble, date: date
            ),
            at: 0
        )
        if entries.count > Self.mostEntries { entries.removeLast() }
    }
}

private extension Happening {
    var isTrouble: Bool {
        switch self {
        case .failedTool, .brokeDown: return true
        default: return false
        }
    }

    /// Nothing for steps that aren't news, such as a file that was read without a problem.
    func words(for agent: Agent) -> String? {
        switch self {
        case .arrived: return "came in"
        case .gotNewTask: return "got a new task"
        case .resumedTask: return "went back to work"
        case .startedTool(let tool): return tool.activity.words
        case .finishedTool(let tool): return agent.bugs.contains { $0.check == tool.check } ? "fixed \(tool.check)" : nil
        case .failedTool(let tool): return "\(tool.subject) failed"
        case .neededYou(let question): return Activity.askingYou(question).words
        case .finishedTurn: return "finished"
        case .brokeDown(let reason): return "stopped: \(reason)"
        case .reportedBack: return "reported back"
        case .left: return "went home"
        }
    }
}

extension Activity {
    /// Such as "editing Room.swift".
    public var words: String {
        switch self {
        case .thinking: return "thinking"
        case .coding(let file): return "editing \(file)"
        case .running(let command): return "running \(command)"
        case .researching(let subject): return "reading \(subject)"
        case .discussing(let topic): return topic
        case .askingYou(let question): return "needs you: \(question)"
        case .reportingBack: return "reporting back"
        case .resting: return "done, waiting for you"
        }
    }
}
