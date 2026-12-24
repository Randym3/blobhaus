import Foundation

/// News from the workroom: a real agent finished a piece of work. It brings a spark along, which opens the locks that nothing else does.
public struct Letter: Codable, Equatable, Sendable {
    /// The name of the blob.
    let sender: String
    let project: String

    public init(sender: String, project: String) {
        self.sender = sender.plain
        self.project = project.plain
    }

    /// How many are kept.
    static let most = 8
    /// What a camp asks for a spark, for days on which nobody works.
    static let priceOfSpark = 45

    var text: String {
        let ends = [
            "Lamp's still on.", "The coffee machine is broken again.", "Nobody has seen the good chair.", "It was quiet afterward, in a good way.",
            "Somebody watered your plant.", "The room got brighter for a second.",
        ]
        let place = project.isEmpty ? "" : " in \(project.prefix(28))"
        // The same letter always reads the same.
        let mark = (sender + project).utf8.reduce(0) { $0 + Int($1) }
        return "\(sender) finished something\(place). \(ends[mark % ends.count])"
    }
}

extension Crew {
    /// The letter that goes out when somebody is done. Ask before the crew hears about it.
    /// Helpers don't write, because whoever sent for them does, and the pretend work day doesn't count.
    public func letter(about event: AgentEvent) -> Letter? {
        guard event.happening == .finishedTurn, !event.agent.session.hasPrefix("demo-"), let agent = self[event.agent] else { return nil }
        // Some tools say it twice.
        guard agent.parent == nil, agent.activity != .resting else { return nil }
        return Letter(sender: agent.persona.name, project: agent.project)
    }
}

private extension String {
    /// The game only has the letters of a typewriter.
    var plain: String { String(withoutAccents.unicodeScalars.map { (32..<127).contains($0.value) ? Character($0) : "?" }) }

    private var withoutAccents: String {
        #if os(WASI)
        // Too big for a web page, where no letters arrive anyway.
        return self
        #else
        return folding(options: .diacriticInsensitive, locale: nil)
        #endif
    }
}
