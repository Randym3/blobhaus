/// The tables. The word indexes and the passages are kept in step by the database itself, so a deleted memory can't be found.
enum MemorySchema {
    private static let version = 2

    static func prepare(_ database: Database) throws {
        guard try currentVersion(of: database) < version else { return }
        try database.together {
            // Another agent may have made the tables while this one waited.
            let old = try currentVersion(of: database)
            var statements: [String] = []
            if old < 1 {
                statements += tables + index(of: "memory", columns: ["text"]) + index(of: "exchange", columns: ["asked", "answered"])
            }
            if old < 2 { statements += passages }
            for statement in statements { try database.run(statement) }
            try database.run("PRAGMA user_version = \(version)")
        }
    }

    private static func currentVersion(of database: Database) throws -> Int {
        try database.run("PRAGMA user_version").first?["user_version"]?.integer ?? 0
    }

    private static let tables = [
        """
        CREATE TABLE memory (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            kind TEXT NOT NULL,
            text TEXT NOT NULL,
            project TEXT,
            agent TEXT,
            is_pinned INTEGER NOT NULL DEFAULT 0,
            is_current INTEGER NOT NULL DEFAULT 1,
            replaced_by INTEGER REFERENCES memory(id) ON DELETE SET NULL,
            date REAL NOT NULL
        )
        """,
        """
        CREATE TABLE exchange (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            session TEXT NOT NULL,
            project TEXT NOT NULL,
            agent TEXT NOT NULL,
            asked TEXT NOT NULL,
            answered TEXT NOT NULL,
            date REAL NOT NULL
        )
        """,
        "CREATE INDEX exchange_session ON exchange (session, id)",
        "CREATE INDEX exchange_project ON exchange (project, id)",
        // What each session has already read, so nothing is repeated to it.
        "CREATE TABLE shown (session TEXT NOT NULL, label TEXT NOT NULL, date REAL NOT NULL, PRIMARY KEY (session, label))",
    ]

    /// Pieces of memories and exchanges with their meaning, for finding them by it. They can always be made again.
    private static let passages = [
        """
        CREATE TABLE passage (
            id INTEGER PRIMARY KEY,
            source TEXT NOT NULL,
            source_id INTEGER NOT NULL,
            text TEXT NOT NULL,
            meaning BLOB NOT NULL
        )
        """,
        "CREATE INDEX passage_source ON passage (source, source_id)",
    ] + ["memory", "exchange"].flatMap { table in
        let remove = "BEGIN DELETE FROM passage WHERE source = '\(table)' AND source_id = old.id; END"
        return [
            "CREATE TRIGGER \(table)_unlearned AFTER DELETE ON \(table) \(remove)",
            "CREATE TRIGGER \(table)_reworded AFTER UPDATE OF \(table == "memory" ? "text" : "asked, answered") ON \(table) \(remove)",
        ]
    }

    private static func index(of table: String, columns: [String]) -> [String] {
        let names = columns.joined(separator: ", ")
        func values(_ row: String) -> String { ([row + ".id"] + columns.map { "\(row).\($0)" }).joined(separator: ", ") }
        let add = "INSERT INTO \(table)_words (rowid, \(names)) VALUES (\(values("new")));"
        let remove = "INSERT INTO \(table)_words (\(table)_words, rowid, \(names)) VALUES ('delete', \(values("old")));"
        return [
            "CREATE VIRTUAL TABLE \(table)_words USING fts5 (\(names), content = '\(table)', content_rowid = 'id', tokenize = 'porter unicode61')",
            "CREATE TRIGGER \(table)_added AFTER INSERT ON \(table) BEGIN \(add) END",
            "CREATE TRIGGER \(table)_removed AFTER DELETE ON \(table) BEGIN \(remove) END",
            "CREATE TRIGGER \(table)_changed AFTER UPDATE OF \(names) ON \(table) BEGIN \(remove) \(add) END",
        ]
    }
}
