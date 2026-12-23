import BlobhausConnections
import BlobhausCore
import XCTest
@testable import BlobhausTasks

/// Runs the whole way from a request to the kept change, with pretend agents that print what the real ones print.
@MainActor
final class TaskDeskTests: XCTestCase {
    private var home = URL(fileURLWithPath: "/")
    private var bin: URL { home.appendingPathComponent("bin") }
    private var project: URL { home.appendingPathComponent("shop") }
    private var announced: [Happening] = []

    override func setUp() async throws {
        try XCTSkipUnless(FileManager.default.isExecutableFile(atPath: "/bin/zsh"), "needs zsh")
        home = FileManager.default.temporaryDirectory.appendingPathComponent("desk-\(UUID().uuidString)")
        for folder in [bin, project] { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
        try "echo Welcome back".write(to: home.appendingPathComponent(".zshrc"), atomically: true, encoding: .utf8)
        for program in ["cat", "sleep", "touch", "grep"] {
            let real = ["/bin/\(program)", "/usr/bin/\(program)"].first { FileManager.default.isExecutableFile(atPath: $0) }
            try FileManager.default.createSymbolicLink(atPath: bin.appendingPathComponent(program).path, withDestinationPath: real!)
        }
    }

    override func tearDown() async throws { try? FileManager.default.removeItem(at: home) }

    private func pretend(_ program: String, _ script: String) throws {
        let file = bin.appendingPathComponent(program)
        try "#!/bin/sh\n\(script)\n".write(to: file, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
    }

    private func makeDesk() throws -> TaskDesk {
        let house = House(home: home)
        try house.open()
        let desk = TaskDesk(house: house, shell: .pretend(home: home, programs: bin))
        desk.announce = { [unowned self] in announced.append($0.happening) }
        return desk
    }

    private func wait(for desk: TaskDesk, _ id: UUID, until isDone: (AgentTask) -> Bool = { !$0.isBusy }) async throws -> AgentTask {
        for _ in 0..<200 {
            if let task = desk[id], isDone(task) { return task }
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        XCTFail("took too long: \(String(describing: desk[id]))")
        return try XCTUnwrap(desk[id])
    }

    /// Adds the request to a file and says so, in the words of Claude Code 2.1.356.
    private let obedientClaude = """
    echo "$*" >> "$HOME/arguments.txt"
    cat >> asked.txt
    echo '{"type":"system","subtype":"init","session_id":"s1"}'
    echo '{"type":"assistant","message":{"content":[{"type":"text","text":"Wrote it down."}]},"parent_tool_use_id":null}'
    echo '{"type":"result","subtype":"success","is_error":false,"result":"Wrote it down."}'
    """

    func testFromRequestToKeptChange() async throws {
        try pretend("claude", obedientClaude)
        let desk = try makeDesk()
        let id = desk.give("don't `panic`; $(touch oops)", to: .claude, in: project, mayDownload: false)
        var task = try await wait(for: desk, id)
        XCTAssertNil(task.problem)
        XCTAssertEqual(task.messages.map(\.text), ["don't `panic`; $(touch oops)", "Wrote it down."])
        XCTAssertEqual(task.changes.map(\.path), ["asked.txt"])
        XCTAssertEqual(task.summary, "1 file to review")
        XCTAssertEqual(announced, [.gotNewTask, .neededYou("1 file to review")])
        let patch = try await desk.patch(of: "asked.txt", in: id)
        XCTAssertEqual(patch.lines.map(\.text), ["don't `panic`; $(touch oops)"])
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: project.path), [])

        desk.reply(" And more.", to: id)
        task = try await wait(for: desk, id)
        let calls = try String(contentsOf: home.appendingPathComponent("arguments.txt"), encoding: .utf8)
        XCTAssertTrue(calls.contains("--resume s1"), calls)

        // Survives a restart of the app.
        let reopened = try makeDesk()
        XCTAssertEqual(reopened.tasks, desk.tasks)
        await reopened.keep(id)
        XCTAssertEqual(reopened[id]?.stage, .kept)
        let kept = project.appendingPathComponent("asked.txt")
        XCTAssertEqual(try String(contentsOf: kept, encoding: .utf8), "don't `panic`; $(touch oops) And more.")
        await reopened.undo(id)
        XCTAssertFalse(FileManager.default.fileExists(atPath: kept.path))
        XCTAssertTrue(reopened.tasks.isEmpty)
    }

    func testCodexAndOpenCodeAreUnderstood() async throws {
        try pretend("codex", """
        echo "$*" > codex.txt
        echo '{"type":"thread.started","thread_id":"t1"}'
        echo '{"type":"item.completed","item":{"type":"error","message":"only a warning"}}'
        echo '{"type":"item.completed","item":{"type":"agent_message","text":"Codex did it."}}'
        """)
        try pretend("opencode", """
        [ "$2" = --help ] && { echo '  --standalone  Run alone'; exit; }
        echo "$*" > opencode.txt
        echo '{"type":"step_start","sessionID":"o1","part":{}}'
        echo '{"type":"text","sessionID":"o1","part":{"text":"OpenCode did it."}}'
        """)
        let desk = try makeDesk()
        let codex = desk.give("a", to: .codex, in: project, mayDownload: true)
        let openCode = desk.give("b", to: .openCode, in: project, mayDownload: false)
        let results = [try await wait(for: desk, codex), try await wait(for: desk, openCode)]
        XCTAssertEqual(results.map(\.problem), [nil, nil])
        XCTAssertEqual(results.map(\.agent?.session), ["t1", "o1"])
        XCTAssertEqual(results.map { $0.messages.last?.text }, ["Codex did it.", "OpenCode did it."])
        let codexCall = try await desk.patch(of: "codex.txt", in: codex).lines[0].text
        XCTAssertEqual(codexCall, "exec --json --skip-git-repo-check --sandbox workspace-write -c sandbox_workspace_write.network_access=true -")
        let openCodeCall = try await desk.patch(of: "opencode.txt", in: openCode).lines[0].text
        XCTAssertEqual(openCodeCall, "run --standalone --format json")
    }

    func testAFailedStartExplainsItselfAndCanBeRepeated() async throws {
        let desk = try makeDesk()
        let id = desk.give("write", to: .claude, in: project, mayDownload: false)
        var task = try await wait(for: desk, id)
        XCTAssertEqual(task.problem, "Claude Code isn't installed yet. Press Command-K and add it.")

        try pretend("claude", """
        echo '{"type":"system","subtype":"init","session_id":"s0"}'
        echo '{"type":"result","is_error":true,"result":"Please run /login"}'
        exit 1
        """)
        desk.reply("again", to: id)
        task = try await wait(for: desk, id)
        XCTAssertEqual(task.problem, "Please run /login")
        XCTAssertNil(task.agent)

        try pretend("claude", obedientClaude)
        desk.reply("now", to: id)
        task = try await wait(for: desk, id)
        XCTAssertNil(task.problem)
        let lines = try await desk.patch(of: "asked.txt", in: id).lines.map(\.text)
        XCTAssertEqual(lines, ["write", "", "again", "", "now"])
    }

    func testStoppingKeepsTheWorkSoFar() async throws {
        try pretend("claude", """
        echo '{"type":"system","subtype":"init","session_id":"s1"}'
        touch half.txt
        exec sleep 30
        """)
        let desk = try makeDesk()
        let id = desk.give("write", to: .claude, in: project, mayDownload: false)
        _ = try await wait(for: desk, id) { $0.agent != nil }
        try await Task.sleep(nanoseconds: 300_000_000)
        desk.stop(id)
        let task = try await wait(for: desk, id)
        XCTAssertEqual(task.problem, "Stopped.")
        XCTAssertEqual(task.changes.map(\.path), ["half.txt"])
        XCTAssertNil(desk.screen(AgentEvent(agent: task.agent!, project: "shop", happening: .left)))
        desk.remove(id)
        XCTAssertTrue(desk.tasks.isEmpty)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: home.appendingPathComponent(".blobhaus/tasks").path), [])
    }

    func testAConflictGoesBackToTheAgent() async throws {
        try "start\n".write(to: project.appendingPathComponent("a.txt"), atomically: true, encoding: .utf8)
        try pretend("claude", """
        grep -q '<<<<<<<' a.txt && echo both > a.txt || echo agent > a.txt
        echo '{"type":"system","subtype":"init","session_id":"s1"}'
        echo '{"type":"assistant","message":{"content":[{"type":"text","text":"Done."}]}}'
        """)
        let desk = try makeDesk()
        let id = desk.give("write", to: .claude, in: project, mayDownload: false)
        _ = try await wait(for: desk, id)
        try "person\n".write(to: project.appendingPathComponent("a.txt"), atomically: true, encoding: .utf8)
        await desk.keep(id)
        XCTAssertEqual(desk[id]?.conflicts, ["a.txt"])
        await desk.askToMerge(id)
        _ = try await wait(for: desk, id)
        await desk.keep(id)
        XCTAssertEqual(desk[id]?.stage, .kept)
        XCTAssertEqual(try String(contentsOf: project.appendingPathComponent("a.txt"), encoding: .utf8), "both\n")
    }

    func testTheLeastBusyToolIsSuggested() async throws {
        try pretend("claude", "exec sleep 30")
        let desk = try makeDesk()
        XCTAssertEqual(desk.leastBusy(among: [.claude, .codex]), .claude)
        let id = desk.give("write", to: .claude, in: project, mayDownload: false)
        XCTAssertEqual(desk.leastBusy(among: [.claude, .codex]), .codex)
        desk.stop(id)
        _ = try await wait(for: desk, id)
    }
}
