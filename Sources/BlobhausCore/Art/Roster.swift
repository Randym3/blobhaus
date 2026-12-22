/// The strip under the room that says who is doing what, in words.
enum Roster {
    static let rows = 6
    private static let entriesPerColumn = 5
    private static let entryWidth = 68

    static func paint(_ crew: Crew, on canvas: inout AsciiCanvas, firstRow: Int) {
        guard !crew.agents.isEmpty else {
            canvas.write("Nobody is at work yet. Start an agent and a blob walks in.", .mist, column: 3, row: firstRow + 2)
            return
        }
        let capacity = entriesPerColumn * 2
        for (index, agent) in crew.agents.prefix(capacity).enumerated() {
            let column = 3 + index / entriesPerColumn * entryWidth
            paint(agent, activity: crew.activity(of: agent), on: &canvas, column: column, row: firstRow + index % entriesPerColumn)
        }
        let hidden = crew.agents.count - capacity
        if hidden > 0 { canvas.write("and \(hidden) more", .mist, column: 3, row: firstRow + entriesPerColumn) }
    }

    private static func paint(_ agent: Agent, activity: Activity, on canvas: inout AsciiCanvas, column: Int, row: Int) {
        canvas.write("(oo) " + agent.persona.name, agent.persona.color, column: column, row: row)
        canvas.write(agent.id.provider.displayName, .shadow, column: column + 17, row: row)
        let isStuck = !agent.bugs.isEmpty
        let words = isStuck && activity.isWorking ? "chasing a bug: \(agent.bugs[0].check)" : describe(activity)
        let line = "\(agent.project): \(words)".map { $0.isASCII && !$0.isNewline ? $0 : "?" }
        canvas.write(String(line.prefix(entryWidth - 31)), isStuck ? .roach : .mist, column: column + 29, row: row)
    }

    private static func describe(_ activity: Activity) -> String {
        switch activity {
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
