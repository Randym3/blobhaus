import XCTest
@testable import BlobhausMemory

final class MemoryNoteTests: XCTestCase {
    private func note(_ line: String, fromPerson: Bool = false) -> MemoryNote? { MemoryNote.notes(in: line, fromPerson: fromPerson).first }

    func testAgentsWriteNotesInManyStyles() {
        let expected = MemoryNote(kind: .decision, text: "Use pnpm.")
        for line in [
            "Remember (decision): Use pnpm.", "- Remember (decision): Use pnpm.", "**Remember (decision):** Use pnpm.",
            "**Remember (decision)**: Use pnpm.", "remember (Decision): Use pnpm.", "All done.\r\n\r\nRemember (decision): Use pnpm.\r\n",
            "`Remember (decision): Use pnpm.`",
        ] {
            XCTAssertEqual(note(line), expected, line)
        }
    }

    func testDetails() {
        XCTAssertEqual(note("Remember (fix, replaces M12): Start Redis."), MemoryNote(kind: .fix, text: "Start Redis.", replaces: 12))
        XCTAssertEqual(note("Remember (fact, everywhere): Macs are fast.")?.holdsEverywhere, true)
        XCTAssertEqual(note("Remember (preference): Short replies.")?.holdsEverywhere, true)
    }

    func testAdviceAndExamplesAreNotNotes() {
        XCTAssertNil(note("Remember: restart the server."))
        XCTAssertNil(note("I remember (decision): that was hard."))
        XCTAssertNil(note("Use this format:\n```\nRemember (fact): Something.\n```\n"))
        XCTAssertNil(note("Remember (decision):   "))
    }

    func testThePersonNeedsNoKind() {
        XCTAssertEqual(note("remember: we ship on Fridays", fromPerson: true), MemoryNote(kind: .fact, text: "we ship on Fridays"))
    }
}

final class ProjectFolderTests: XCTestCase {
    func testSubfoldersAndWorktreesShareOneProject() throws {
        let top = FileManager.default.temporaryDirectory.appendingPathComponent("project-\(UUID().uuidString)").standardizedFileURL
        defer { try? FileManager.default.removeItem(at: top) }
        let source = top.appendingPathComponent("shop/src/deep"), worktree = top.appendingPathComponent("shop-feature")
        for folder in [source, worktree, top.appendingPathComponent("shop/.git"), top.appendingPathComponent("plain")] {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        let shop = top.appendingPathComponent("shop").path
        try "gitdir: \(shop)/.git/worktrees/feature\n".write(to: worktree.appendingPathComponent(".git"), atomically: true, encoding: .utf8)
        XCTAssertEqual(ProjectFolder.root(of: source), shop)
        XCTAssertEqual(ProjectFolder.root(of: worktree), shop)
        XCTAssertEqual(ProjectFolder.root(of: top.appendingPathComponent("plain")), top.appendingPathComponent("plain").path)
    }
}
