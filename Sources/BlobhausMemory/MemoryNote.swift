import Foundation

/// A line such as "Remember (decision, replaces M12): Prices are stored in cents." in what someone wrote.
/// Agents save memories this way because it works in every tool, needs no permission, and the person can see it.
struct MemoryNote: Equatable {
    let kind: Memory.Kind
    let text: String
    let replaces: Int?
    let holdsEverywhere: Bool

    private static let mostPerMessage = 8
    static let mostCharacters = 500

    private static let line = try! NSRegularExpression(
        pattern: #"^[ \t]*(?:[-*>][ \t]+)?[*_`]{0,3}remember[ \t]*(?:\(([^)\n]*)\))?[*_]{0,2}:[*_]{0,2}[ \t]*(.+)$"#,
        options: [.caseInsensitive, .anchorsMatchLines]
    )

    /// An agent has to name the kind, because "Remember: restart the server" is often just advice to the person.
    static func notes(in message: String, fromPerson: Bool) -> [MemoryNote] {
        let text = withoutCodeBlocks(message)
        let matches = line.matches(in: text, range: NSRange(text.startIndex..., in: text))
        let notes = matches.compactMap { match -> MemoryNote? in
            let details = Range(match.range(at: 1), in: text).map { String(text[$0]) }
            guard let body = Range(match.range(at: 2), in: text) else { return nil }
            return MemoryNote(details: details, body: String(text[body]), fromPerson: fromPerson)
        }
        return Array(notes.prefix(mostPerMessage))
    }

    /// For showing a message next to the memories that came from it.
    static func removed(from message: String) -> String {
        line.stringByReplacingMatches(in: message, range: NSRange(message.startIndex..., in: message), withTemplate: "")
    }

    private init?(details: String?, body: String, fromPerson: Bool) {
        let words = (details ?? "").lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        let kind = words.lazy.compactMap(Memory.Kind.init(rawValue:)).first
        guard let kind = kind ?? (fromPerson ? .fact : nil) else { return nil }
        let text = body.trimmingCharacters(in: CharacterSet(charactersIn: " \t\r*_`"))
        guard !text.isEmpty else { return nil }
        self.kind = kind
        self.text = String(text.prefix(Self.mostCharacters))
        replaces = words.lazy.filter { $0.hasPrefix("m") }.compactMap { Int($0.dropFirst()) }.first
        holdsEverywhere = kind == .preference || words.contains("everywhere")
    }

    init(kind: Memory.Kind, text: String, replaces: Int? = nil, holdsEverywhere: Bool = false) {
        self.kind = kind
        self.text = text
        self.replaces = replaces
        self.holdsEverywhere = holdsEverywhere
    }

    /// A code block that shows the format is an example, not a memory.
    private static func withoutCodeBlocks(_ message: String) -> String {
        message.components(separatedBy: "```").enumerated().filter { $0.offset.isMultiple(of: 2) }.map(\.element).joined(separator: "\n")
    }
}
