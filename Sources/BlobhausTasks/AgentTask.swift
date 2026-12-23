import BlobhausCore
import Foundation

/// Something the person asked an agent to do, from the first word to the kept changes.
public struct AgentTask: Codable, Equatable, Identifiable, Sendable {
    public enum Stage: String, Codable, Sendable {
        case preparing, working
        /// Waits for the person to look at the changes or to answer.
        case waiting
        case keeping, kept
    }

    public struct Message: Codable, Equatable, Identifiable, Sendable {
        public enum Author: String, Codable, Sendable { case person, agent }

        public let id: UUID
        public let author: Author
        public let text: String

        init(_ author: Author, _ text: String) {
            id = UUID()
            self.author = author
            self.text = text
        }
    }

    public let id: UUID
    public let provider: Provider
    /// The folder the person chose.
    public let folder: URL
    /// Whether commands may download packages. Some tools don't support saying no.
    public let mayDownload: Bool
    public internal(set) var stage = Stage.preparing
    public internal(set) var messages: [Message]
    public internal(set) var changes: [FileChange] = []
    /// What went wrong last, if anything did.
    public internal(set) var problem: String?
    /// Files that the person and the agent both changed, found when trying to keep.
    public internal(set) var conflicts: [String] = []

    /// The conversation in the agent's own tool.
    var session: String?
    var project: Project?
    /// The project as the agent found it, and as the agent left it. Both are commits in the ledger.
    var start: String?
    var end: String?

    init(provider: Provider, folder: URL, words: String, mayDownload: Bool) {
        id = UUID()
        self.provider = provider
        self.folder = folder
        self.mayDownload = mayDownload
        messages = [Message(.person, words)]
    }

    public var isBusy: Bool { stage == .preparing || stage == .working || stage == .keeping }

    /// The first line of the request.
    public var title: String {
        messages.first?.text.split(whereSeparator: \.isNewline).first.map(String.init) ?? "Task"
    }

    /// Nil until the agent has said who it is.
    public var agent: AgentID? { session.map { AgentID(provider: provider, session: $0) } }

    /// One line for the sidebar.
    public var summary: String {
        switch stage {
        case .preparing: return "copying the project"
        case .working: return "working"
        case .keeping: return "saving to your project"
        case .kept: return "kept"
        case .waiting:
            if problem != nil { return "stopped early" }
            return changes.isEmpty ? "answered" : "\(Self.files(changes.count)) to review"
        }
    }

    static func files(_ count: Int) -> String { count == 1 ? "1 file" : "\(count) files" }
}
