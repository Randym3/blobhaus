import BlobhausConnections
import BlobhausCore
import Foundation

/// One endless conversation about one project. There is no need to start a new one, because old talk moves to the memory
/// and comes back when it matters.
public struct Chat: Codable, Equatable, Identifiable, Sendable {
    public struct Message: Codable, Equatable, Identifiable, Sendable {
        public enum Author: Codable, Equatable, Sendable {
            case person
            case lead(Provider)
            /// Blobhaus itself, when something went wrong.
            case app
        }

        public let id: UUID
        public let author: Author
        public let date: Date
        public internal(set) var text: String
        /// What the lead handed out with this message.
        public internal(set) var pieces: [Piece] = []

        init(_ author: Author, _ text: String, pieces: [Piece] = []) {
            id = UUID()
            date = Date()
            self.author = author
            self.text = text
            self.pieces = pieces
        }
    }

    public let id: UUID
    public let folder: URL
    public internal(set) var messages: [Message] = []
    /// The team whose result is being made or waits for the person.
    public internal(set) var team: UUID?

    init(folder: URL) {
        id = UUID()
        self.folder = folder
    }

    /// The person's requests, newest first.
    var requests: [String] { messages.reversed().filter { $0.author == .person }.map(\.text) }
}

/// A part of a request that one agent does.
public struct Piece: Codable, Equatable, Identifiable, Sendable {
    public enum State: Codable, Equatable, Sendable {
        /// For the pieces it builds on, or for a free place.
        case waiting
        case working
        case done
        case failed(String)
    }

    /// Short and unique within a request, such as "api".
    public let name: String
    public let title: String
    let words: String
    public let level: Level
    /// Names of the pieces that have to be done first.
    let after: [String]

    /// Whoever has it now. Changes when another tool has to step in.
    public internal(set) var provider: Provider
    /// Nil for the tool's own choice.
    public internal(set) var model: String?
    public internal(set) var state = State.waiting
    /// What the agent said at the end.
    public internal(set) var report: String?
    /// Files it changed.
    public internal(set) var files: [String] = []
    /// The agent's own conversation and changes.
    public internal(set) var task: UUID?

    public var id: String { name }
    var isOver: Bool { if case .failed = state { return true } else { return state == .done } }
}
