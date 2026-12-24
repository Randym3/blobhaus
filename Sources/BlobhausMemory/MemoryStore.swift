import Foundation

/// Everything the agents remember, in one file on this Mac. Three tiers:
///
/// 1. The brief: a short page an agent reads when it starts. Made fresh from the other two, never stored.
/// 2. Memories: one fact, decision, preference, or fix each.
/// 3. Exchanges: what was asked and answered, word for word.
///
/// This is the only type that knows how memories are stored.
public final class MemoryStore {
    let file: URL
    let database: Database
    let now: () -> Date
    private let modelFile: URL?
    /// Reading the model takes a moment, so that waits until it is needed. Without it, only words count.
    private(set) lazy var model: SentenceModel? = modelFile.flatMap(SentenceModel.init)

    /// Longer messages are mostly pasted logs.
    private static let mostCharactersPerMessage = 12_000

    /// `model` is the file that Tools/make_meaning_model.py makes.
    public init(file: URL, model: URL? = nil, isReadOnly: Bool = false, now: @escaping () -> Date = Date.init) throws {
        self.file = file
        modelFile = model
        database = try Database(file: file, isReadOnly: isReadOnly)
        self.now = now
        if !isReadOnly { try MemorySchema.prepare(database) }
    }

    // MARK: What is said

    /// The person asked for something. Lines that start with "Remember:" become memories.
    public func hear(request: String, in conversation: Conversation) throws {
        let words = tidied(request)
        try database.together {
            try addExchange(asked: words, answered: "", in: conversation)
            try rememberNotes(in: words, from: conversation, agent: nil)
        }
    }

    /// The agent finished its turn.
    public func hear(reply: String, in conversation: Conversation) throws {
        let words = tidied(reply)
        try database.together {
            let latest = try database.run(
                "SELECT id, answered FROM exchange WHERE session = ? ORDER BY id DESC LIMIT 1", .text(conversation.session)
            ).first
            // The same turn can end twice when another hook sends the agent back to work.
            if latest?["answered"]?.text == words { return }
            if let id = latest?["id"], latest?["answered"]?.text == "" {
                try database.run("UPDATE exchange SET answered = ? WHERE id = ?", .text(words), id)
            } else {
                try addExchange(asked: "", answered: words, in: conversation)
            }
            try rememberNotes(in: words, from: conversation, agent: conversation.agent)
        }
    }

    private func tidied(_ message: String) -> String {
        String(Secrets.removed(from: message).prefix(Self.mostCharactersPerMessage)).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func addExchange(asked: String, answered: String, in conversation: Conversation) throws {
        try database.run(
            "INSERT INTO exchange (session, project, agent, asked, answered, date) VALUES (?, ?, ?, ?, ?, ?)",
            .text(conversation.session), .text(conversation.project), .text(conversation.agent),
            .text(asked), .text(answered), .real(now().timeIntervalSince1970)
        )
    }

    // MARK: Memories

    private func rememberNotes(in message: String, from conversation: Conversation, agent: String?) throws {
        for note in MemoryNote.notes(in: message, fromPerson: agent == nil) {
            try save(note, from: conversation, agent: agent)
        }
    }

    private func save(_ note: MemoryNote, from conversation: Conversation, agent: String?) throws {
        var old = try note.replaces.flatMap(currentVersion(of:))
        // A note from one project can't change what another project knows.
        if let owner = old?.project, owner != conversation.project { old = nil }
        let project = note.holdsEverywhere ? nil : old.map(\.project) ?? conversation.project
        let twin = try database.run(
            "SELECT * FROM memory WHERE is_current AND lower(text) = lower(?) AND project IS ?", .text(note.text), .optional(project)
        ).first.flatMap(Memory.init)
        if let twin, twin.id != old?.id, let old {
            try retire(old, for: twin.id)
        } else if twin == nil {
            let id = try insert(note.kind, note.text, project: project, agent: agent, isPinned: old?.isPinned ?? false)
            if let old { try retire(old, for: id) }
        }
    }

    private func insert(_ kind: Memory.Kind, _ text: String, project: String?, agent: String?, isPinned: Bool) throws -> Int {
        let row = try database.run(
            "INSERT INTO memory (kind, text, project, agent, is_pinned, date) VALUES (?, ?, ?, ?, ?, ?) RETURNING id",
            .text(kind.rawValue), .text(text), .optional(project), .optional(agent),
            .integer(isPinned ? 1 : 0), .real(now().timeIntervalSince1970)
        ).first
        guard let id = row?["id"]?.integer else { throw DatabaseError(message: "a memory wasn't saved", isDamage: false) }
        return id
    }

    private func retire(_ memory: Memory, for replacement: Int) throws {
        try database.run("UPDATE memory SET is_current = 0, replaced_by = ? WHERE id = ?", .integer(replacement), .integer(memory.id))
    }

    /// An agent may name a memory that has been replaced since it read the brief.
    func currentVersion(of id: Int) throws -> Memory? {
        try database.run(
            """
            WITH RECURSIVE version(id) AS (
                SELECT ? UNION SELECT memory.replaced_by FROM memory JOIN version ON memory.id = version.id WHERE memory.replaced_by IS NOT NULL
            )
            SELECT memory.* FROM memory JOIN version ON memory.id = version.id WHERE is_current
            """,
            .integer(id)
        ).first.flatMap(Memory.init)
    }

    /// Newest first. Without a project, all of them.
    public func memories(for project: String? = nil) throws -> [Memory] {
        let rows = try project.map {
            try database.run("SELECT * FROM memory WHERE is_current AND (project = ? OR project IS NULL) ORDER BY id DESC", .text($0))
        } ?? database.run("SELECT * FROM memory WHERE is_current ORDER BY id DESC")
        return rows.compactMap(Memory.init)
    }

    /// What this memory said before, newest first.
    public func history(of memory: Memory) throws -> [Memory] {
        try database.run(
            """
            WITH RECURSIVE older(id) AS (SELECT ? UNION SELECT memory.id FROM memory JOIN older ON memory.replaced_by = older.id)
            SELECT memory.* FROM memory JOIN older ON memory.id = older.id WHERE memory.id != ? ORDER BY memory.id DESC
            """,
            .integer(memory.id), .integer(memory.id)
        ).compactMap(Memory.init)
    }

    public func exchange(_ id: Int) throws -> Exchange? {
        try database.run("SELECT * FROM exchange WHERE id = ?", .integer(id)).first.flatMap(Exchange.init)
    }

    // MARK: The person's own changes

    /// Keeps the old wording as history.
    public func rewrite(_ memory: Memory, as text: String) throws {
        let words = tidied(text)
        guard !words.isEmpty, words != memory.text else { return }
        try database.together {
            let id = try insert(memory.kind, words, project: memory.project, agent: nil, isPinned: memory.isPinned)
            try retire(memory, for: id)
        }
    }

    public func setPinned(_ isPinned: Bool, _ memory: Memory) throws {
        try database.run("UPDATE memory SET is_pinned = ? WHERE id = ?", .integer(isPinned ? 1 : 0), .integer(memory.id))
    }

    /// Its older versions go too, because the person wants it gone.
    public func forget(_ memory: Memory) throws {
        let versions = try [memory] + history(of: memory)
        try database.together {
            for version in versions { try database.run("DELETE FROM memory WHERE id = ?", .integer(version.id)) }
        }
        try cleanUpAfterForgetting()
    }

    public func forgetEverything() throws {
        try database.together {
            for table in ["memory", "exchange", "shown"] { try database.run("DELETE FROM \(table)") }
        }
        try cleanUpAfterForgetting()
    }

    /// The word indexes and the copy hold on to deleted words until they are made again.
    private func cleanUpAfterForgetting() throws {
        for table in ["memory", "exchange"] { try database.run("INSERT INTO \(table)_words (\(table)_words) VALUES ('rebuild')") }
        try database.run("VACUUM")
        try backUp()
    }
}

extension Memory {
    init?(_ row: Database.Row) {
        guard let id = row["id"]?.integer, let kind = row["kind"]?.text.flatMap(Kind.init), let text = row["text"]?.text,
              let date = row["date"]?.real
        else { return nil }
        self.init(
            id: id, kind: kind, text: text, project: row["project"]?.text, agent: row["agent"]?.text,
            isPinned: row["is_pinned"]?.integer == 1, date: Date(timeIntervalSince1970: date)
        )
    }
}

extension Exchange {
    init?(_ row: Database.Row) {
        guard let id = row["id"]?.integer, let asked = row["asked"]?.text, let answered = row["answered"]?.text,
              let project = row["project"]?.text, let agent = row["agent"]?.text, let date = row["date"]?.real
        else { return nil }
        self.init(id: id, asked: asked, answered: answered, project: project, agent: agent, date: Date(timeIntervalSince1970: date))
    }
}
