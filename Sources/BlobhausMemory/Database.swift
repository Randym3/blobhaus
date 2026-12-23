import Foundation
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

public struct DatabaseError: LocalizedError {
    let message: String
    /// The file itself is broken, not merely busy or out of reach.
    let isDamage: Bool
    public var errorDescription: String? { "The memory file couldn't be used: \(message)" }
}

/// The few parts of SQLite that the memory needs.
final class Database {
    typealias Row = [String: Value]

    enum Value {
        case integer(Int), real(Double), text(String), blob(Data), null

        static func optional(_ text: String?) -> Value { text.map(Value.text) ?? .null }

        var integer: Int? { if case .integer(let value) = self { return value } else { return nil } }
        var real: Double? { if case .real(let value) = self { return value } else { return nil } }
        var text: String? { if case .text(let value) = self { return value } else { return nil } }
        var blob: Data? { if case .blob(let value) = self { return value } else { return nil } }
    }

    private var connection: OpaquePointer?

    /// Several agents save at once. Each waits its turn, but gives up well before its hook runs out of time.
    private static let patience: Int32 = 2_000
    private static let copiesItsInput = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    init(file: URL, isReadOnly: Bool = false) throws {
        let access = isReadOnly ? SQLITE_OPEN_READONLY : SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE
        guard sqlite3_open_v2(file.path, &connection, access | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else {
            let problem = failure()
            sqlite3_close_v2(connection)
            throw problem
        }
        sqlite3_busy_timeout(connection, Self.patience)
        try run("PRAGMA foreign_keys = ON")
        try run("PRAGMA secure_delete = ON")
    }

    deinit { sqlite3_close_v2(connection) }

    @discardableResult
    func run(_ sql: String, _ values: Value...) throws -> [Row] { try run(sql, values) }

    func run(_ sql: String, _ values: [Value]) throws -> [Row] {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(connection, sql, -1, &statement, nil) == SQLITE_OK else { throw failure() }
        defer { sqlite3_finalize(statement) }
        for (index, value) in values.enumerated() { bind(value, to: Int32(index + 1), of: statement) }

        var rows: [Row] = []
        while true {
            switch sqlite3_step(statement) {
            case SQLITE_ROW: rows.append(row(of: statement))
            case SQLITE_DONE: return rows
            default: throw failure()
            }
        }
    }

    /// Everything in `work` is saved, or nothing is.
    func together<Result>(_ work: () throws -> Result) throws -> Result {
        try run("BEGIN IMMEDIATE")
        do {
            let result = try work()
            try run("COMMIT")
            return result
        } catch {
            _ = try? run("ROLLBACK")
            throw error
        }
    }

    private func bind(_ value: Value, to index: Int32, of statement: OpaquePointer?) {
        switch value {
        case .integer(let number): sqlite3_bind_int64(statement, index, Int64(number))
        case .real(let number): sqlite3_bind_double(statement, index, number)
        case .text(let text): sqlite3_bind_text(statement, index, text, -1, Self.copiesItsInput)
        case .blob(let data):
            _ = data.withUnsafeBytes { sqlite3_bind_blob(statement, index, $0.baseAddress, Int32(data.count), Self.copiesItsInput) }
        case .null: sqlite3_bind_null(statement, index)
        }
    }

    private func row(of statement: OpaquePointer?) -> Row {
        var row: Row = [:]
        for column in 0..<sqlite3_column_count(statement) {
            row[String(cString: sqlite3_column_name(statement, column))] = value(in: column, of: statement)
        }
        return row
    }

    private func value(in column: Int32, of statement: OpaquePointer?) -> Value {
        switch sqlite3_column_type(statement, column) {
        case SQLITE_INTEGER: return .integer(Int(sqlite3_column_int64(statement, column)))
        case SQLITE_FLOAT: return .real(sqlite3_column_double(statement, column))
        case SQLITE_TEXT: return .text(String(cString: sqlite3_column_text(statement, column)))
        case SQLITE_BLOB:
            guard let bytes = sqlite3_column_blob(statement, column) else { return .blob(Data()) }
            return .blob(Data(bytes: bytes, count: Int(sqlite3_column_bytes(statement, column))))
        default: return .null
        }
    }

    private func failure() -> DatabaseError {
        let code = sqlite3_errcode(connection)
        return DatabaseError(message: String(cString: sqlite3_errmsg(connection)), isDamage: code == SQLITE_CORRUPT || code == SQLITE_NOTADB)
    }
}
