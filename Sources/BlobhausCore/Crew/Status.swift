/// How the sidebar groups agents.
public enum Status: CaseIterable, Sendable {
    case needsYou, working, resting
}

extension Crew {
    public func agents(_ status: Status) -> [Agent] { agents.filter { self.status(of: $0) == status } }

    private func status(of agent: Agent) -> Status {
        switch activity(of: agent) {
        case .askingYou: return .needsYou
        case .resting: return .resting
        case .thinking, .coding, .running, .researching, .discussing, .reportingBack: return .working
        }
    }

    /// One line about an agent, such as "editing Room.swift". An open bug matters more than the step at hand.
    public func summary(of agent: Agent) -> String {
        let activity = activity(of: agent)
        guard activity.isWorking, let bug = agent.bugs.first else { return activity.words }
        return "chasing a bug: \(bug.check)"
    }
}
