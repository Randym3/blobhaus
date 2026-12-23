/// The tables. The word indexes are kept in step by the database itself, so a deleted memory can't be found.
enum MemorySchema {
    private static let version = 1

    static func prepare(_ database: Database) throws {
        guard try currentVersion(of: database) < version else { return }
        try database.together {
            // Another agent may have made the tables while this one waited.
            guard try currentVersion(of: database) < version else { return }
            for statement in tables + index(of: "memory", columns: ["text"]) + index(of: "exchange", columns: ["asked", "answered"]) {
                try database.run(statement)
            }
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
        "CREATE TABLE meaning (memory INTEGER PRIMARY KEY REFERENCES memory(id) ON DELETE CASCADE, vector BLOB NOT NULL)",
        // What each session has already read, so nothing is repeated to it.
        "CREATE TABLE shown (session TEXT NOT NULL, label TEXT NOT NULL, date REAL NOT NULL, PRIMARY KEY (session, label))",
    ]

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
