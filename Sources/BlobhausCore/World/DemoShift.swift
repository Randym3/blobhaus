/// A scripted minute at the office, for trying the app without starting a real agent.
public struct DemoShift: Sendable {
    private var remaining = script
    private var elapsed = 0.0

    public init() {}

    public var isOver: Bool { remaining.isEmpty }

    /// The events that come due as `seconds` pass.
    public mutating func advance(by seconds: Double) -> [AgentEvent] {
        elapsed += seconds
        let due = remaining.prefix { $0.time <= elapsed }
        remaining.removeFirst(due.count)
        return due.map(\.event)
    }

    private static let script: [(time: Double, event: AgentEvent)] = {
        let builder = AgentID(provider: .claude, session: "demo-builder")
        let helper = AgentID(provider: .claude, session: "demo-helper")
        let tester = AgentID(provider: .codex, session: "demo-tester")
        let reader = AgentID(provider: .openCode, session: "demo-reader")
        let tests = ToolUse(kind: .running, subject: "npm test")

        func event(_ time: Double, _ agent: AgentID, _ happening: Happening) -> (Double, AgentEvent) {
            let parent = agent == helper ? builder : nil
            return (time, AgentEvent(agent: agent, parent: parent, project: "demo", happening: happening))
        }

        return [
            event(0, builder, .gotNewTask),
            event(1, tester, .gotNewTask),
            event(2, reader, .gotNewTask),
            event(3, builder, .startedTool(ToolUse(kind: .coding, subject: "Room.swift"))),
            event(4, reader, .startedTool(ToolUse(kind: .researching, subject: "README.md"))),
            event(6, tester, .startedTool(tests)),
            event(13, tester, .failedTool(tests)),
            event(14, tester, .failedTool(tests)),
            event(16, helper, .arrived),
            event(17, helper, .startedTool(ToolUse(kind: .coding, subject: "Blob.swift"))),
            event(18, builder, .finishedTurn),
            event(24, reader, .neededYou("run git push?")),
            event(30, tester, .finishedTool(tests)),
            event(34, helper, .reportedBack),
            event(36, tester, .startedTool(ToolUse(kind: .coding, subject: "roach.test.js"))),
            event(40, reader, .finishedTurn),
            event(44, builder, .resumedTask),
            event(50, builder, .finishedTurn),
            event(52, tester, .finishedTurn),
            event(62, reader, .left),
            event(64, tester, .left),
            event(66, builder, .left),
        ]
    }()
}
