import Foundation

extension MemoryStore {
    private static let secondsBetweenBackups = 24.0 * 60 * 60

    /// Opens the memory for the app. A damaged file is set aside, and the last copy takes its place.
    public static func openRepairing(file: URL, meaning: Meaning? = .onThisMac) throws -> (store: MemoryStore, wasRepaired: Bool) {
        do {
            let store = try MemoryStore(file: file, meaning: meaning)
            try store.checkForDamage()
            if store.isBackupOld { try store.backUp() }
            return (store, false)
        } catch let error as DatabaseError where error.isDamage {
            try replaceWithBackup(file)
            return (try MemoryStore(file: file, meaning: meaning), true)
        }
    }

    private func checkForDamage() throws {
        let verdict = try database.run("PRAGMA quick_check").first?["quick_check"]?.text ?? "no answer"
        if verdict != "ok" { throw DatabaseError(message: verdict, isDamage: true) }
    }

    private static func replaceWithBackup(_ file: URL) throws {
        let files = FileManager.default
        let damaged = file.appendingPathExtension("damaged")
        try? files.removeItem(at: damaged)
        try files.moveItem(at: file, to: damaged)
        // Belongs to the damaged file and would spoil the new one.
        try? files.removeItem(atPath: file.path + "-journal")
        if files.fileExists(atPath: backup(of: file).path) { try files.copyItem(at: backup(of: file), to: file) }
    }

    private static func backup(of file: URL) -> URL { file.appendingPathExtension("backup") }

    private var isBackupOld: Bool {
        let details = try? FileManager.default.attributesOfItem(atPath: Self.backup(of: file).path)
        guard let written = details?[.modificationDate] as? Date else { return true }
        return Date().timeIntervalSince(written) > Self.secondsBetweenBackups
    }

    /// Also done after forgetting something, so the copy forgets it too.
    func backUp() throws {
        let backup = Self.backup(of: file), fresh = file.appendingPathExtension("new")
        try? FileManager.default.removeItem(at: fresh)
        try database.run("VACUUM INTO ?", .text(fresh.path))
        try? FileManager.default.removeItem(at: backup)
        try FileManager.default.moveItem(at: fresh, to: backup)
    }
}
