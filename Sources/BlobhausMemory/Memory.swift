import Foundation

/// One thing worth knowing in a later session. A newer memory can replace it, and then it is kept as history.
public struct Memory: Identifiable, Equatable, Sendable {
    public enum Kind: String, CaseIterable, Sendable {
        case preference, decision, fix, fact
    }

    public let id: Int
    public let kind: Kind
    public let text: String
    /// The project's folder. Nil means it holds everywhere.
    public let project: String?
    /// The tool that wrote it, such as "Codex". Nil means the person did.
    public let agent: String?
    public let isPinned: Bool
    public let date: Date

    /// How agents refer to it, such as "M12".
    public var label: String { "M\(id)" }
}

/// A request from the person and how the agent's turn ended, word for word.
public struct Exchange: Identifiable, Equatable, Sendable {
    public let id: Int
    public let asked: String
    public let answered: String
    public let project: String
    public let agent: String
    public let date: Date

    /// How agents refer to it, such as "E40".
    public var label: String { "E\(id)" }
}

/// Where something was said.
public struct Conversation: Equatable, Sendable {
    public let session: String
    public let project: String
    public let agent: String

    public init(session: String, project: String, agent: String) {
        self.session = session
        self.project = project
        self.agent = agent
    }
}
