import Foundation

/// A piece of a memory or an exchange that is short enough to be about one thing.
struct Passage {
    /// The number of the memory or exchange.
    let source: Int
    let text: String
}

/// Finding by meaning. "How do customers hear from us" brings up a note about newsletters, though they share no word.
extension MemoryStore {
    private static let mostCharactersPerPassage = 900
    private static let candidatesByMeaning = 20

    /// Works out the meaning of what was saved since the last time, newest first. Takes a few hundredths of a second
    /// for each passage, so `most` limits how much is done at once. Returns whether anything is left to do.
    @discardableResult
    public func learnMeanings(most: Int = .max) throws -> Bool {
        guard let model else { return false }
        for step in 0... {
            guard let (table, id, passages) = try nextWithoutMeaning() else { return false }
            guard step < most else { return true }
            // An answer that was nothing but a memory leaves an empty passage. It only marks that the work is done.
            let meanings = passages.map { $0.isEmpty ? Data() : Self.data(model.meaning(of: $0)) }
            try database.together {
                // Another program may have done the same, or the person may have deleted it meanwhile.
                let isStillMissing = try !database.run(
                    "SELECT 1 FROM \(table) WHERE id = ? AND NOT EXISTS (SELECT 1 FROM passage WHERE source = ? AND source_id = \(table).id)",
                    .integer(id), .text(table)
                ).isEmpty
                guard isStillMissing else { return }
                for (text, meaning) in zip(passages, meanings) {
                    try database.run(
                        "INSERT INTO passage (source, source_id, text, meaning) VALUES (?, ?, ?, ?)",
                        .text(table), .integer(id), .text(text), .blob(meaning)
                    )
                }
            }
        }
        return false
    }

    private func nextWithoutMeaning() throws -> (table: String, id: Int, passages: [String])? {
        func newest(_ table: String, where condition: String) throws -> Database.Row? {
            try database.run(
                """
                SELECT * FROM \(table) WHERE \(condition)
                AND NOT EXISTS (SELECT 1 FROM passage WHERE source = '\(table)' AND source_id = \(table).id) ORDER BY id DESC LIMIT 1
                """
            ).first
        }
        if let memory = try newest("memory", where: "is_current").flatMap(Memory.init) { return ("memory", memory.id, [memory.text]) }
        if let exchange = try newest("exchange", where: "answered != ''").flatMap(Exchange.init) {
            return ("exchange", exchange.id, Self.passages(of: exchange))
        }
        return nil
    }

    /// The request goes on top of every piece of a long answer, since "I changed it to 30 seconds" says little by itself.
    static func passages(of exchange: Exchange) -> [String] {
        let request = exchange.asked.prefix(200)
        let start = request.isEmpty ? "" : "\(request)\n"
        // A long request can hold more than its beginning says.
        let rest = exchange.asked.count > request.count ? pieces(of: exchange.asked) : []
        return rest + pieces(of: MemoryNote.removed(from: exchange.answered)).map { start + $0 }
    }

    /// Whole lines, as many as fit. A single line that is too long is cut.
    private static func pieces(of text: String) -> [String] {
        var pieces = [""]
        for line in text.split(whereSeparator: \.isNewline) {
            var rest = line[...]
            while !rest.isEmpty {
                let part = rest.prefix(mostCharactersPerPassage)
                rest = rest.dropFirst(part.count)
                if pieces[pieces.count - 1].count + part.count > mostCharactersPerPassage { pieces.append("") }
                pieces[pieces.count - 1] += (pieces[pieces.count - 1].isEmpty ? "" : "\n") + part
            }
        }
        return pieces
    }

    /// The closest first, each memory and exchange once. Compares with everything in the project, which is quick enough
    /// for tens of thousands of passages and never misses one.
    func passagesLike(
        _ request: String, project: String, besides session: String?, leastLikeness: Float
    ) throws -> (memories: [Passage], exchanges: [Passage]) {
        guard let model else { return ([], []) }
        let question = model.meaning(of: request, isQuestion: true)
        let memories = try database.run(
            """
            SELECT passage.* FROM passage JOIN memory ON memory.id = source_id
            WHERE source = 'memory' AND is_current AND (project = ? OR project IS NULL)
            """,
            .text(project)
        )
        let exchanges = try database.run(
            "SELECT passage.* FROM passage JOIN exchange ON exchange.id = source_id WHERE source = 'exchange' AND project = ? AND session IS NOT ?",
            .text(project), .optional(session)
        )
        return (closest(to: question, in: memories, atLeast: leastLikeness), closest(to: question, in: exchanges, atLeast: leastLikeness))
    }

    private func closest(to question: [Float], in rows: [Database.Row], atLeast least: Float) -> [Passage] {
        let ranked = rows.compactMap { row -> (likeness: Float, passage: Passage)? in
            guard let source = row["source_id"]?.integer, let text = row["text"]?.text, let meaning = row["meaning"]?.blob else { return nil }
            let likeness = Self.likeness(question, meaning)
            return likeness >= least ? (likeness, Passage(source: source, text: text)) : nil
        }.sorted { $0.likeness > $1.likeness }
        var seen: Set<Int> = []
        return Array(ranked.map(\.passage).filter { seen.insert($0.source).inserted }.prefix(Self.candidatesByMeaning))
    }

    /// 1 for the same meaning. Both are directions of length 1, so this is the cosine of the angle between them.
    private static func likeness(_ question: [Float], _ meaning: Data) -> Float {
        meaning.withUnsafeBytes { bytes in
            let numbers = bytes.bindMemory(to: Float.self)
            guard numbers.count == question.count else { return 0 }
            var sum: Float = 0
            for index in question.indices { sum += question[index] * numbers[index] }
            return sum
        }
    }

    private static func data(_ meaning: [Float]) -> Data { meaning.withUnsafeBytes { Data($0) } }
}
