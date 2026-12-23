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
    /// The usual constant for merging rankings. It keeps one search from drowning out the other.
    private static let rankOffset = 60.0
    /// How alike two sentences must be to count as related.
    static let relatedLikeness: Float = 0.5

    /// Finds memories by their words and by their meaning, and past exchanges by their words.
    /// Leaves out what the session already read, or said itself.
    public func recall(_ request: String, project: String, session: String? = nil) throws -> Recollection {
        let search = SearchWords(request)
        let known = try session.map(labelsShown(to:)) ?? []
        var found = Recollection()
        found.memories = try merged([
            memoriesByWords(search, project: project),
            memoriesByMeaning(request, project: project),
        ]).filter { !known.contains($0.label) }
        found.memories = Array(found.memories.prefix(Self.mostMemories))
        found.snippets = try exchangesByWords(search, project: project, besides: session).filter { !known.contains($0.exchange.label) }
        found.snippets = Array(found.snippets.prefix(Self.mostSnippets))
        return found
    }

    /// Reciprocal rank fusion: a memory that several searches rank high comes first.
    private func merged(_ rankings: [[Memory]]) -> [Memory] {
        var scores: [Int: Double] = [:]
        var memories: [Int: Memory] = [:]
        for ranking in rankings {
            for (rank, memory) in ranking.enumerated() {
                scores[memory.id, default: 0] += 1 / (Self.rankOffset + Double(rank))
                memories[memory.id] = memory
            }
        }
        return memories.values.sorted { (scores[$0.id]!, $0.id) > (scores[$1.id]!, $1.id) }
    }

    private func memoriesByWords(_ search: SearchWords, project: String) throws -> [Memory] {
        guard !search.words.isEmpty else { return [] }
        let rows = try database.run(
            """
            SELECT memory.* FROM memory_words JOIN memory ON memory.id = memory_words.rowid
            WHERE memory_words MATCH ? AND is_current AND (project = ? OR project IS NULL)
            ORDER BY bm25(memory_words) LIMIT \(Self.candidates)
            """,
            .text(search.anyOfThem), .text(project)
        )
        return try sharingEnoughWords(rows, with: search, in: "memory", atLeast: 2).compactMap(Memory.init)
    }

    private func exchangesByWords(_ search: SearchWords, project: String, besides session: String?) throws -> [Recollection.Snippet] {
        guard !search.words.isEmpty else { return [] }
        let rows = try database.run(
            """
            SELECT exchange.*, snippet(exchange_words, 1, '', '', '…', 60) AS excerpt
            FROM exchange_words JOIN exchange ON exchange.id = exchange_words.rowid
            WHERE exchange_words MATCH ? AND project = ? AND session IS NOT ? AND exchange.answered != ''
            ORDER BY bm25(exchange_words) LIMIT \(Self.candidates)
            """,
            .text(search.anyOfThem), .text(project), .optional(session)
        )
        // A long message shares a few words with almost anything, so it has to share more of them.
        return try sharingEnoughWords(rows, with: search, in: "exchange", atLeast: max(2, search.words.count / 3)).compactMap { row in
            Exchange(row).map { Recollection.Snippet(exchange: $0, excerpt: row["excerpt"]?.text ?? "") }
        }
    }

    /// One shared word is usually a coincidence, unless the request has no other.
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

    // MARK: Meaning

    func learnMeaning(of text: String, id: Int) throws {
        guard let vector = meaning?.vector(text) else { return }
        let bytes = vector.withUnsafeBytes { Data($0) }
        try database.run("INSERT OR REPLACE INTO meaning (memory, vector) VALUES (?, ?)", .integer(id), .blob(bytes))
    }

    private func memoriesByMeaning(_ request: String, project: String) throws -> [Memory] {
        guard let wanted = meaning?.vector(String(request.prefix(500))) else { return [] }
        let rows = try database.run(
            """
            SELECT memory.*, vector FROM memory JOIN meaning ON meaning.memory = memory.id
            WHERE is_current AND (project = ? OR project IS NULL)
            """,
            .text(project)
        )
        let scored = rows.compactMap { row -> (memory: Memory, likeness: Float)? in
            guard let memory = Memory(row), let bytes = row["vector"]?.blob else { return nil }
            var vector = [Float](repeating: 0, count: bytes.count / MemoryLayout<Float>.size)
            _ = vector.withUnsafeMutableBytes { bytes.copyBytes(to: $0) }
            return (memory, Meaning.likeness(wanted, vector))
        }
        return scored.filter { $0.likeness >= Self.relatedLikeness }
            .sorted { $0.likeness > $1.likeness }.prefix(Self.candidates).map(\.memory)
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
