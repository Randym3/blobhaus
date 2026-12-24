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

    public init(memories: [Memory] = [], snippets: [Snippet] = []) {
        self.memories = memories
        self.snippets = snippets
    }

    public var isEmpty: Bool { memories.isEmpty && snippets.isEmpty }
}

/// How hard to look, and how much to bring up. Whoever reads a lot can tell for itself what fits, so it gets the doubtful ones too.
public struct RecallScope: Sendable {
    let memories: Int
    let snippets: Int
    /// In a request, one shared word is usually a coincidence.
    let isOneWordEnough: Bool
    /// From 0 to 1. This model puts unrelated texts at 0.45 to 0.59, and related ones at 0.5 to 0.75.
    let leastLikeness: Float

    /// Goes along with every request in an agent's own window, so it is short and only says what surely fits.
    public static let reminder = RecallScope(memories: 4, snippets: 2, isOneWordEnough: false, leastLikeness: 0.6)
    /// Someone who looks something up picks the words with care.
    public static let lookup = RecallScope(memories: 6, snippets: 4, isOneWordEnough: true, leastLikeness: 0.5)
    /// The chat has nothing but its memory in every turn.
    public static let chat = RecallScope(memories: 10, snippets: 6, isOneWordEnough: true, leastLikeness: 0.45)
}

extension MemoryStore {
    private static let candidates = 20

    /// Finds memories and past exchanges, by the words they share with the request and by their meaning.
    /// Leaves out what the session already read, or said itself.
    public func recall(
        _ request: String, project: String, session: String? = nil, scope: RecallScope = .reminder
    ) throws -> Recollection {
        let search = SearchWords(request)
        // "Go ahead" is about nothing in particular.
        guard !search.words.isEmpty else { return Recollection() }
        let known = try session.map(labelsShown(to:)) ?? []
        let similar = try passagesLike(request, project: project, besides: session, leastLikeness: scope.leastLikeness)

        // A long message shares a few words with almost anything, so an exchange has to share more of them.
        let memories = merged(
            try memories(search, project: project, sharing: scope.isOneWordEnough ? 1 : 2),
            try similar.memories.compactMap(memory), by: \.id
        )
        let snippets = merged(
            try snippets(search, project: project, besides: session, sharing: scope.isOneWordEnough ? 1 : max(2, search.words.count / 3)),
            try similar.exchanges.compactMap { passage in try exchange(passage.source).map { .init(exchange: $0, excerpt: passage.text) } },
            by: \.exchange.id
        )
        return Recollection(
            memories: Array(memories.filter { !known.contains($0.label) }.prefix(scope.memories)),
            snippets: Array(snippets.filter { !known.contains($0.exchange.label) }.prefix(scope.snippets))
        )
    }

    /// What stands high in either list comes first, and what stands in both comes before that.
    /// Known as reciprocal rank fusion. The 60 is the usual choice and keeps first places from counting too much.
    private func merged<Item>(_ byWords: [Item], _ byMeaning: [Item], by id: (Item) -> Int) -> [Item] {
        var scores: [Int: Double] = [:]
        var items: [Item] = []
        for list in [byMeaning, byWords] {
            for (place, item) in list.enumerated() {
                if scores[id(item)] == nil { items.append(item) }
                scores[id(item), default: 0] += 1 / Double(60 + place)
            }
        }
        // Equal scores keep their order, so meaning wins a tie.
        return items.enumerated().sorted {
            let left = scores[id($0.element)] ?? 0, right = scores[id($1.element)] ?? 0
            return left == right ? $0.offset < $1.offset : left > right
        }.map(\.element)
    }

    private func memory(_ passage: Passage) throws -> Memory? {
        try database.run("SELECT * FROM memory WHERE id = ?", .integer(passage.source)).first.flatMap(Memory.init)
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

    /// A request with a single word can't share more than that.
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
