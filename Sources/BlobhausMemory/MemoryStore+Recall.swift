import Foundation

/// What earlier sessions know about the task at hand.
public struct Recollection: Equatable, Sendable {
    public struct Snippet: Equatable, Sendable {
        public let exchange: Exchange
        /// The part that matched.
        public let excerpt: String
    }

    public var memories: [Memory] = []
    public var snippets: [Snippet] = []

    public var isEmpty: Bool { memories.isEmpty && snippets.isEmpty }
}

extension MemoryStore {
    private static let mostMemories = 4
    private static let mostSnippets = 2
    private static let candidates = 20

    /// Finds memories and past exchanges by their words. Leaves out what the session already read, or said itself.
    ///
    /// Someone who looks something up picks the words with care, so there one shared word is enough.
    public func recall(_ request: String, project: String, session: String? = nil, isLookup: Bool = false) throws -> Recollection {
        let search = SearchWords(request)
        guard !search.words.isEmpty else { return Recollection() }
        let known = try session.map(labelsShown(to:)) ?? []
        // A long message shares a few words with almost anything, so an exchange has to share more of them.
        let memories = try memories(search, project: project, sharing: isLookup ? 1 : 2)
        let snippets = try snippets(search, project: project, besides: session, sharing: isLookup ? 1 : max(2, search.words.count / 3))
        return Recollection(
            memories: Array(memories.filter { !known.contains($0.label) }.prefix(Self.mostMemories)),
            snippets: Array(snippets.filter { !known.contains($0.exchange.label) }.prefix(Self.mostSnippets))
        )
    }

    private func memories(_ search: SearchWords, project: String, sharing least: Int) throws -> [Memory] {
        let rows = try database.run(
            """
            SELECT memory.* FROM memory_words JOIN memory ON memory.id = memory_words.rowid
            WHERE memory_words MATCH ? AND is_current AND (project = ? OR project IS NULL)
            ORDER BY bm25(memory_words) LIMIT \(Self.candidates)
            """,
            .text(search.anyOfThem), .text(project)
        )
        return try sharingEnoughWords(rows, with: search, in: "memory", atLeast: least).compactMap(Memory.init)
    }

    private func snippets(
        _ search: SearchWords, project: String, besides session: String?, sharing least: Int
    ) throws -> [Recollection.Snippet] {
        let rows = try database.run(
            """
            SELECT exchange.*, snippet(exchange_words, 1, '', '', '…', 60) AS excerpt
            FROM exchange_words JOIN exchange ON exchange.id = exchange_words.rowid
            WHERE exchange_words MATCH ? AND project = ? AND session IS NOT ? AND exchange.answered != ''
            ORDER BY bm25(exchange_words) LIMIT \(Self.candidates)
            """,
            .text(search.anyOfThem), .text(project), .optional(session)
        )
        return try sharingEnoughWords(rows, with: search, in: "exchange", atLeast: least).compactMap { row in
            Exchange(row).map { Recollection.Snippet(exchange: $0, excerpt: row["excerpt"]?.text ?? "") }
        }
    }

    /// In a request, one shared word is usually a coincidence, unless the request has no other.
    private func sharingEnoughWords(_ rows: [Database.Row], with search: SearchWords, in table: String, atLeast: Int) throws -> [Database.Row] {
        let ids = rows.compactMap { $0["id"]?.integer }
        guard !ids.isEmpty else { return [] }
        var shared: [Int: Int] = [:]
        for word in search.words {
            let matches = try database.run(
                "SELECT rowid AS id FROM \(table)_words WHERE \(table)_words MATCH ? AND rowid IN (\(ids.map(String.init).joined(separator: ",")))",
                .text(SearchWords.quoted(word))
            )
            for match in matches { shared[match["id"]?.integer ?? 0, default: 0] += 1 }
        }
        let needed = min(atLeast, search.words.count)
        return rows.filter { shared[$0["id"]?.integer ?? 0, default: 0] >= needed }
    }

    // MARK: What a session has read

    func labelsShown(to session: String) throws -> Set<String> {
        try Set(database.run("SELECT label FROM shown WHERE session = ?", .text(session)).compactMap { $0["label"]?.text })
    }

    func markShown(_ labels: [String], to session: String) throws {
        try database.together {
            for label in labels {
                try database.run(
                    "INSERT OR REPLACE INTO shown (session, label, date) VALUES (?, ?, ?)",
                    .text(session), .text(label), .real(now().timeIntervalSince1970)
                )
            }
        }
    }

    func forgetWhatWasShown(to session: String) throws {
        try database.run("DELETE FROM shown WHERE session = ?", .text(session))
    }
}
