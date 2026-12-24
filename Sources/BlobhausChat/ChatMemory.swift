import BlobhausMemory
import Foundation

/// The chat's way to the shared memory. Finding by meaning takes a moment, so it happens away from the window.
public actor ChatMemory {
    private let store: MemoryStore

    public init(file: URL, model: URL?) throws {
        store = try MemoryStore(file: file, model: model)
    }

    /// What the lead should know for this request.
    func notes(about request: String, project: String, heard: Set<String>) -> String? {
        try? store.notes(about: request, project: project, heard: heard)
    }

    /// Answers what the lead asked to look up.
    func lookUp(_ questions: [String], project: String) -> String {
        questions.map { question in
            let found = (try? store.recall(question, project: project, scope: .chat)) ?? Recollection()
            return "\"\(question)\":\n\(found.isEmpty ? "Nothing found." : MemoryStore.list(found))"
        }.joined(separator: "\n\n")
    }

    func save(request: String, reply: String, lead: String, project: String) throws {
        // Every request counts as a session of its own, so the chat can find its own earlier talk.
        let conversation = Conversation(session: "chat \(UUID().uuidString)", project: project, agent: lead)
        try store.hear(request: request, in: conversation)
        try store.hear(reply: reply, in: conversation)
    }

    /// Works out the meaning of everything new, whoever saved it. Pauses in between, so that a request never waits long.
    public func learn() async {
        while !Task.isCancelled, (try? store.learnMeanings(most: 1)) == true { await Task.yield() }
    }
}
