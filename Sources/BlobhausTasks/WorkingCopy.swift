import BlobhausMemory
import Foundation

/// A private copy of a project for one agent. The project itself changes only in `keep` and `undo`.
///
/// The state of a folder at some moment is stored as a commit in the ledger, a repository of our own
/// that the agent doesn't get to write to. Nothing is ever committed in the project's repository.
struct WorkingCopy: Sendable {
    /// Holds everything about the task. Deleting it throws the task away.
    let folder: URL
    private let project: Project

    init(folder: URL, project: Project) {
        self.folder = folder
        self.project = project
    }

    private var ledger: Git { Git(repository: folder.appendingPathComponent("ledger.git")) }
    private var copy: URL { folder.appendingPathComponent("copy").appendingPathComponent(project.root.lastPathComponent) }
    /// Remembers which files belong to the copy, including those that .gitignore would leave out.
    private var copyIndex: URL { folder.appendingPathComponent("copy.index") }
    private var keptPatch: URL { folder.appendingPathComponent("kept.patch") }

    /// Where the agent starts.
    var desk: URL { project.subfolder.isEmpty ? copy : copy.appendingPathComponent(project.subfolder) }

    // MARK: Making the copy

    /// Copies the project as it is now, with changes that aren't committed yet. Returns the first snapshot.
    func prepare() throws -> String {
        for leftover in [ledger.repository, copy, copyIndex] { try? FileManager.default.removeItem(at: leftover) }
        try FileManager.default.createDirectory(at: copy, withIntermediateDirectories: true)
        try openLedger()
        let start = try snapshotOfProject(after: nil)

        if project.repository != nil {
            try Git.run(in: folder, "clone", "--quiet", "--shared", "--no-checkout", "--template=", "--", project.root.path, copy.path)
            // Without this, "git push" in the copy would write to the project.
            try Git.run(in: copy, "remote", "remove", "origin")
            // Fails only in a repository without commits, where there is nothing to compare with.
            _ = try? Git.run(in: copy, "read-tree", "HEAD")
        } else {
            try Git.run(in: copy, "init", "--quiet", "--template=")
        }
        try ledger.run("read-tree", start, index: copyIndex)
        try ledger.run("checkout-index", "--all", "--quiet", files: copy, index: copyIndex)
        try FileManager.default.createDirectory(at: desk, withIntermediateDirectories: true)
        try linkToProject()
        bringAlongUntracked()
        return start
    }

    /// Borrows the project's stored files instead of copying them.
    private func openLedger() throws {
        try Git.run(in: folder, "init", "--quiet", "--bare", "--template=", ledger.repository.path)
        guard let repository = project.repository else { return }
        let lender = ledger.repository.appendingPathComponent("objects/info/alternates")
        try FileManager.default.createDirectory(at: lender.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data((repository.objects.path + "\n").utf8).write(to: lender)
        try copyExclusions(to: ledger.repository)
    }

    private func linkToProject() throws {
        let git = copy.appendingPathComponent(".git")
        try Data(ProjectFolder.root(of: project.root).utf8).write(to: git.appendingPathComponent(ProjectFolder.originalMark))
        try copyExclusions(to: git)
    }

    private func copyExclusions(to git: URL) throws {
        guard let exclusions = project.repository?.exclusions, let rules = try? Data(contentsOf: exclusions) else { return }
        let info = git.appendingPathComponent("info")
        try FileManager.default.createDirectory(at: info, withIntermediateDirectories: true)
        try rules.write(to: info.appendingPathComponent("exclude"))
    }

    /// Brings what an agent needs to run the project but git ignores: installed Node packages and .env files.
    /// Other ignored folders often contain paths to the original, so they are left for the agent to make again.
    /// On a Mac's own disk these copies take no space. The agent can work without them, so failing is fine.
    private func bringAlongUntracked() {
        let list = try? ledger.run(
            "ls-files", "--others", "--ignored", "--exclude-standard", "--directory", "-z", files: project.root, index: copyIndex
        )
        for path in list?.fields ?? [] {
            let name = URL(fileURLWithPath: path).lastPathComponent
            guard name == "node_modules" || (name.hasPrefix(".env") && !path.hasSuffix("/")) else { continue }
            let place = copy.appendingPathComponent(path)
            try? FileManager.default.createDirectory(at: place.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? FileManager.default.copyItem(at: project.root.appendingPathComponent(path), to: place)
        }
    }

    // MARK: Snapshots

    func snapshotOfCopy(after start: String) throws -> String {
        try snapshot(of: copy, index: copyIndex, after: start)
    }

    private func snapshotOfProject(after start: String?) throws -> String {
        let index = folder.appendingPathComponent("project.index")
        try? FileManager.default.removeItem(at: index)
        defer { try? FileManager.default.removeItem(at: index) }
        // The project's own list knows which files are unchanged, so git doesn't have to read them all.
        if let known = project.repository?.index, FileManager.default.fileExists(atPath: known.path) {
            try FileManager.default.copyItem(at: known, to: index)
        }
        return try snapshot(of: project.root, index: index, after: start)
    }

    private func snapshot(of files: URL, index: URL, after start: String?) throws -> String {
        try ledger.run("add", "--all", "--", ".", files: files, index: index)
        let tree = try ledger.run("write-tree", index: index).text
        if let start { return try ledger.run("commit-tree", tree, "-p", start, "-m", "snapshot").text }
        return try ledger.run("commit-tree", tree, "-m", "start").text
    }

    // MARK: Looking at the work

    func changes(from start: String, to end: String) throws -> [FileChange] {
        let counts = try ledger.run("diff", "--no-renames", "--no-ext-diff", "--numstat", "-z", start, end).fields
        let kinds = try ledger.run("diff", "--no-renames", "--no-ext-diff", "--name-status", "-z", start, end).fields
        // One list has "added TAB removed TAB path", the other has the kind and the path as two fields.
        return zip(counts.filter { !$0.isEmpty }, stride(from: 0, to: kinds.count - 1, by: 2)).map { count, place in
            let numbers = count.split(separator: "\t", maxSplits: 2)
            return FileChange(
                path: kinds[place + 1], kind: FileChange.Kind(letter: kinds[place]),
                added: Int(numbers[0]), removed: Int(numbers[1])
            )
        }
    }

    func patch(of path: String, from start: String, to end: String) throws -> Patch {
        let answer = try ledger.run("diff", "--no-renames", "--no-ext-diff", "--no-textconv", "--no-color", start, end, "--", path)
        return Patch(String(decoding: answer.output, as: UTF8.self))
    }

    // MARK: Keeping the work

    enum Merge: Equatable {
        case done
        /// These files changed in the project as well, in the same places. Nothing was touched.
        case conflict([String])
    }

    /// Puts the agent's changes into the project, next to whatever changed there in the meantime.
    /// They arrive as uncommitted changes. Either all of them arrive or none.
    func keep(from start: String, to end: String) throws -> Merge {
        let current = try snapshotOfProject(after: start)
        let merge = try merged(current, with: end)
        guard merge.conflicts.isEmpty else { return .conflict(merge.conflicts) }
        let patch = try ledger.run("diff", "--binary", "--full-index", "--no-renames", "--no-ext-diff", "--no-textconv", "--no-color", current, merge.tree).output
        try patch.write(to: keptPatch, options: .atomic)
        try apply(keptPatch, to: project.root)
        return .done
    }

    /// Takes the kept changes out again. Fails, and touches nothing, if those lines were edited since.
    func undo() throws {
        try apply(keptPatch, to: project.root, backwards: true)
    }

    /// Brings the project's newer state into the copy. Where both changed the same lines, the files get
    /// conflict marks for the agent to sort out. Returns the new start.
    func catchUp(from start: String, to end: String) throws -> String {
        let current = try snapshotOfProject(after: start)
        let merge = try merged(current, with: end)
        let patch = folder.appendingPathComponent("catch-up.patch")
        defer { try? FileManager.default.removeItem(at: patch) }
        try ledger.run("diff", "--binary", "--full-index", "--no-renames", "--no-ext-diff", "--no-textconv", "--no-color", end, merge.tree).output.write(to: patch)
        try apply(patch, to: copy)
        return current
    }

    private func merged(_ current: String, with end: String) throws -> (tree: String, conflicts: [String]) {
        let answer = try ledger.ask("merge-tree", "--write-tree", "--name-only", "--no-messages", "-z", current, end)
        // 1 means there are conflicts. Anything higher is a real failure.
        guard answer.status <= 1, let tree = answer.fields.first, !tree.isEmpty else { throw GitError(message: answer.complaint) }
        return (tree, answer.fields.dropFirst().filter { !$0.isEmpty })
    }

    private func apply(_ patch: URL, to files: URL, backwards: Bool = false) throws {
        guard try !Data(contentsOf: patch).isEmpty else { return }
        if backwards {
            try ledger.run("apply", "--whitespace=nowarn", "--reverse", patch.path, files: files)
        } else {
            try ledger.run("apply", "--whitespace=nowarn", patch.path, files: files)
        }
    }

    // MARK: Cleaning up

    /// Frees the space once the changes are kept. What is needed for `undo` stays.
    func removeCopy() {
        for place in [copy.deletingLastPathComponent(), copyIndex] { try? FileManager.default.removeItem(at: place) }
    }
}
