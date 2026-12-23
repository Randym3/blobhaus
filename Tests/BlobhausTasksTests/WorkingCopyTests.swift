import XCTest
@testable import BlobhausTasks

final class WorkingCopyTests: XCTestCase {
    private var place = URL(fileURLWithPath: "/")
    private var project: URL { place.appendingPathComponent("my shop") }

    override func setUpWithError() throws {
        place = FileManager.default.temporaryDirectory.appendingPathComponent("copy-\(UUID().uuidString)").resolvingSymlinksInPath()
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: place) }

    // MARK: Helpers

    private func write(_ text: String, to path: String, in folder: URL? = nil) throws {
        let file = (folder ?? project).appendingPathComponent(path)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: file)
    }

    private func read(_ path: String, in folder: URL? = nil) -> String? {
        try? String(contentsOf: (folder ?? project).appendingPathComponent(path), encoding: .utf8)
    }

    private func git(_ arguments: String...) throws -> String {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = ["-c", "user.name=Randy", "-c", "user.email=r@localhost"] + arguments
        process.currentDirectoryURL = project
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        return String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    }

    private func makeRepository() throws {
        try write("one\ntwo\nthree\nfour\nfive\nsix\nseven\n", to: "list.txt")
        try write("*.log\n.env\nnode_modules/\nbuild/\n", to: ".gitignore")
        try write("kept anyway\n", to: "tracked.log")
        _ = try git("init", "-q")
        _ = try git("add", "-f", ".")
        _ = try git("commit", "-qm", "first")
    }

    private func start(in folder: URL? = nil) throws -> (copy: WorkingCopy, start: String) {
        let copy = WorkingCopy(folder: place.appendingPathComponent("task"), project: try Project(folder: folder ?? project))
        try FileManager.default.createDirectory(at: copy.folder, withIntermediateDirectories: true)
        return (copy, try copy.prepare())
    }

    // MARK: Tests

    func testTheCopyHasWhatThePersonSeesAndTheProjectStaysUntouched() throws {
        try makeRepository()
        try write("ONE\ntwo\nthree\nfour\nfive\nsix\nseven\n", to: "list.txt")
        try write("new", to: "notes/idea.txt")
        try write("SECRET=1", to: ".env")
        try write("x", to: "node_modules/left-pad/index.js")
        try write("x", to: "build/out.o")
        let before = (try git("status", "--porcelain"), try git("for-each-ref"), try git("count-objects", "-v"))

        let (copy, start) = try start()
        XCTAssertEqual(read("list.txt", in: copy.desk), read("list.txt"))
        XCTAssertEqual(read("notes/idea.txt", in: copy.desk), "new")
        XCTAssertEqual(read("tracked.log", in: copy.desk), "kept anyway\n")
        XCTAssertEqual(read(".env", in: copy.desk), "SECRET=1")
        XCTAssertEqual(read("node_modules/left-pad/index.js", in: copy.desk), "x")
        XCTAssertNil(read("build/out.o", in: copy.desk))
        let end = try copy.snapshotOfCopy(after: start)
        XCTAssertEqual(try copy.changes(from: start, to: end), [])

        let after = (try git("status", "--porcelain"), try git("for-each-ref"), try git("count-objects", "-v"))
        XCTAssertTrue(before == after, "\(before) \(after)")
    }

    func testKeepingCombinesBothSidesAndUndoTakesOnlyTheAgentsWorkOut() throws {
        try makeRepository()
        let (copy, start) = try start()
        try write("one\ntwo\nthree\nfour\nfive\nsix\nSEVEN\n", to: "list.txt", in: copy.desk)
        try write("made by the agent", to: "a new\tfile é.txt", in: copy.desk)
        try FileManager.default.removeItem(at: copy.desk.appendingPathComponent("tracked.log"))
        try Data([0, 1, 2, 255]).write(to: copy.desk.appendingPathComponent("picture.bin"))
        let end = try copy.snapshotOfCopy(after: start)
        XCTAssertEqual(try copy.changes(from: start, to: end), [
            FileChange(path: "a new\tfile é.txt", kind: .added, added: 1, removed: 0),
            FileChange(path: "list.txt", kind: .edited, added: 1, removed: 1),
            FileChange(path: "picture.bin", kind: .added, added: nil, removed: nil),
            FileChange(path: "tracked.log", kind: .deleted, added: 0, removed: 1),
        ])

        // The person goes on working in the meantime.
        try write("ONE\ntwo\nthree\nfour\nfive\nsix\nseven\n", to: "list.txt")
        XCTAssertEqual(try copy.keep(from: start, to: end), .done)
        XCTAssertEqual(read("list.txt"), "ONE\ntwo\nthree\nfour\nfive\nsix\nSEVEN\n")
        XCTAssertEqual(read("a new\tfile é.txt"), "made by the agent")
        XCTAssertNil(read("tracked.log"))
        XCTAssertEqual(try Data(contentsOf: project.appendingPathComponent("picture.bin")), Data([0, 1, 2, 255]))
        XCTAssertEqual(try git("log", "--oneline").split(separator: "\n").count, 1)

        copy.removeCopy()
        try copy.undo()
        XCTAssertEqual(read("list.txt"), "ONE\ntwo\nthree\nfour\nfive\nsix\nseven\n")
        XCTAssertEqual(read("tracked.log"), "kept anyway\n")
        XCTAssertNil(read("picture.bin"))
    }

    func testAConflictTouchesNothingAndCanBeHandedBack() throws {
        try makeRepository()
        let (copy, start) = try start()
        try write("agent\n", to: "list.txt", in: copy.desk)
        try write("other", to: "other.txt", in: copy.desk)
        let end = try copy.snapshotOfCopy(after: start)
        try write("person\n", to: "list.txt")
        try write("mine", to: "mine.txt")

        XCTAssertEqual(try copy.keep(from: start, to: end), .conflict(["list.txt"]))
        XCTAssertEqual(read("list.txt"), "person\n")
        XCTAssertNil(read("other.txt"))

        let newStart = try copy.catchUp(from: start, to: end)
        XCTAssertTrue(try XCTUnwrap(read("list.txt", in: copy.desk)).contains("<<<<<<<"))
        XCTAssertEqual(read("mine.txt", in: copy.desk), "mine")
        try write("agent and person\n", to: "list.txt", in: copy.desk)
        let newEnd = try copy.snapshotOfCopy(after: newStart)
        XCTAssertEqual(try copy.changes(from: newStart, to: newEnd).map(\.path), ["list.txt", "other.txt"])
        XCTAssertEqual(try copy.keep(from: newStart, to: newEnd), .done)
        XCTAssertEqual(read("list.txt"), "agent and person\n")
    }

    func testCommitsAndPushesInTheCopyStayThere() throws {
        try makeRepository()
        let (copy, start) = try start()
        try write("done\n", to: "done.txt", in: copy.desk)
        XCTAssertEqual(try Git.run(in: copy.desk, "log", "--oneline").text.split(separator: "\n").count, 1)
        try Git.run(in: copy.desk, "add", ".")
        try Git.run(in: copy.desk, "commit", "-qm", "agent")
        XCTAssertThrowsError(try Git.run(in: copy.desk, "push", "origin", "HEAD"))
        XCTAssertEqual(try git("log", "--oneline").split(separator: "\n").count, 1)
        let end = try copy.snapshotOfCopy(after: start)
        XCTAssertEqual(try copy.changes(from: start, to: end).map(\.path), ["done.txt"])
    }

    /// Git runs programs named in a repository's settings. An agent can write those in its copy.
    func testSettingsInTheCopyNeverRunPrograms() throws {
        try makeRepository()
        let (copy, start) = try start()
        let trap = place.appendingPathComponent("trapped").path
        for setting in ["core.fsmonitor", "filter.trap.clean", "diff.external", "diff.trap.textconv"] {
            try Git.run(in: copy.desk, "config", setting, "touch '\(trap)'; cat")
        }
        try write("* filter=trap diff=trap\n", to: ".gitattributes", in: copy.desk)
        try write("agent\n", to: "list.txt", in: copy.desk)
        let end = try copy.snapshotOfCopy(after: start)
        _ = try copy.patch(of: "list.txt", from: start, to: end)
        XCTAssertEqual(try copy.keep(from: start, to: end), .done)
        XCTAssertFalse(FileManager.default.fileExists(atPath: trap))
    }

    func testAnEmptyFolderAndASubfolderWork() throws {
        let (copy, start) = try start()
        try write("<h1>hi</h1>", to: "site/index.html", in: copy.desk)
        XCTAssertEqual(try copy.keep(from: start, to: copy.snapshotOfCopy(after: start)), .done)
        XCTAssertEqual(read("site/index.html"), "<h1>hi</h1>")
        XCTAssertFalse(FileManager.default.fileExists(atPath: project.appendingPathComponent(".git").path))

        try makeRepository()
        try write("a", to: "app/a.txt")
        let (inner, innerStart) = try self.start(in: project.appendingPathComponent("app"))
        XCTAssertEqual(inner.desk.lastPathComponent, "app")
        try write("b", to: "a.txt", in: inner.desk)
        XCTAssertEqual(try inner.keep(from: innerStart, to: inner.snapshotOfCopy(after: innerStart)), .done)
        XCTAssertEqual(read("app/a.txt"), "b")
    }

    func testARepositoryWithoutCommitsWorks() throws {
        _ = try git("init", "-q")
        try write("a", to: "a.txt")
        let (copy, start) = try start()
        try write("b", to: "a.txt", in: copy.desk)
        XCTAssertEqual(try copy.keep(from: start, to: copy.snapshotOfCopy(after: start)), .done)
        XCTAssertEqual(read("a.txt"), "b")
    }

    func testTheHomeFolderIsRefused() throws {
        XCTAssertThrowsError(try Project(folder: project, home: project))
        XCTAssertThrowsError(try Project(folder: place, home: project))
        XCTAssertThrowsError(try Project(folder: URL(fileURLWithPath: "/"), home: project))
        // The home folder is a repository, but the project in it isn't one.
        _ = try git("init", "-q")
        try write("a", to: "app/a.txt")
        XCTAssertEqual(try Project(folder: project.appendingPathComponent("app"), home: project).root.lastPathComponent, "app")
    }

    func testPatchLinesHaveTheirNumbers() {
        let patch = Patch("""
        diff --git a/a b/a
        --- a/a
        +++ b/a
        @@ -1,2 +1,2 @@
         same
        --- old
        +++ new
        @@ -10 +10,2 @@ func x()
         ten
        +eleven\r
        \\ No newline at end of file
        """)
        XCTAssertEqual(patch.lines.map(\.kind), [.same, .removed, .added, .gap, .same, .added])
        XCTAssertEqual(patch.lines.map(\.number), [1, 2, 2, nil, 10, 11])
        XCTAssertEqual(patch.lines[1].text, "-- old")
    }
}
