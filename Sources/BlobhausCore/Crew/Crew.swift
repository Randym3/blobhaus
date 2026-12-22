import Foundation

/// Everyone at work right now, and what each of them is doing. Knows nothing about the room.
public struct Crew: Equatable, Sendable {
    public private(set) var agents: [Agent] = []
    public private(set) var log = Log()
    private var bugsSoFar = 0

    public init() {}

    static let mostBugsPerCheck = 3
    static let silenceBeforeLeaving = 30.0 * 60

    public subscript(id: AgentID) -> Agent? { agents.first { $0.id == id } }

    mutating func hear(_ event: AgentEvent, at now: Double, on date: Date) {
        let known = agents.firstIndex { $0.id == event.agent }
        if known == nil && event.happening.isFarewell { return }
        let index = known ?? hire(event, at: now)
        agents[index].project = event.project
        agents[index].lastHeardFrom = now
        log.write(event, by: agents[index], on: date)

        switch event.happening {
        case .arrived:
            let isHelper = event.parent != nil
            assign(index, to: isHelper ? .thinking : .resting, at: isHelper ? .desk : .lounge)
        case .gotNewTask:
            agents[index].bugs = []
            assign(index, to: .thinking, at: .desk)
        case .resumedTask:
            assign(index, to: .thinking, at: .desk)
        case .startedTool(let tool):
            assign(index, to: tool.activity, at: tool.workplace)
        case .finishedTool(let tool):
            agents[index].bugs.removeAll { $0.check == tool.check }
            let isMeetingOver = agents[index].workplace == .meetingTable
            assign(index, to: .thinking, at: isMeetingOver ? .desk : agents[index].workplace)
        case .failedTool(let tool):
            addBug(check: tool.check, to: index)
            assign(index, to: .thinking, at: .desk)
        case .neededYou(let question):
            assign(index, to: .askingYou(question), at: .meetingTable)
        case .finishedTurn:
            assign(index, to: .resting, at: .lounge)
        case .brokeDown(let reason):
            addBug(check: reason, to: index)
            assign(index, to: .resting, at: .lounge)
        case .reportedBack:
            assign(index, to: .reportingBack, at: .meetingTable)
        case .left:
            dismiss(event.agent)
        }
    }

    /// An agent leaves with every helper it started.
    mutating func dismiss(_ id: AgentID) {
        for helper in agents where helper.parent == id { dismiss(helper.id) }
        agents.removeAll { $0.id == id }
    }

    /// A closed terminal window never says goodbye, so long silence counts as leaving.
    mutating func dismissSilentAgents(at now: Double) {
        let silent = agents.filter { now - $0.lastHeardFrom > Self.silenceBeforeLeaving }
        for agent in silent { dismiss(agent.id) }
    }

    private mutating func hire(_ event: AgentEvent, at now: Double) -> Int {
        let persona = Persona.firstUnused(in: agents.map(\.persona))
        agents.append(Agent(
            id: event.agent, parent: event.parent, persona: persona, project: event.project, lastHeardFrom: now
        ))
        return agents.count - 1
    }

    private mutating func assign(_ index: Int, to activity: Activity, at workplace: Station) {
        agents[index].activity = activity
        agents[index].workplace = workplace
    }

    private mutating func addBug(check: String, to index: Int) {
        let repeats = agents[index].bugs.filter { $0.check == check }.count
        guard repeats < Self.mostBugsPerCheck else { return }
        bugsSoFar += 1
        agents[index].bugs.append(Bug(id: bugsSoFar, check: check))
    }
}

extension Crew {
    /// What to show for an agent. One that has stopped while its helpers work is waiting to talk to them.
    public func activity(of agent: Agent) -> Activity {
        guard agent.activity == .resting, let helper = busyHelper(of: agent) else { return agent.activity }
        return .discussing("waiting for \(helper.persona.name)")
    }

    func workplace(of agent: Agent) -> Station {
        guard agent.activity == .resting, busyHelper(of: agent) != nil else { return agent.workplace }
        return .meetingTable
    }

    private func busyHelper(of agent: Agent) -> Agent? {
        agents.first { $0.parent == agent.id && $0.activity != .reportingBack }
    }
}
