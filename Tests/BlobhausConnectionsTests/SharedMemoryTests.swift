import BlobhausCore
import BlobhausMemory
import XCTest
@testable import BlobhausConnections

/// Hook payloads in, answers out, with the field names that Claude Code and Codex use.
final class SharedMemoryTests: XCTestCase {
    private var home = URL(fileURLWithPath: "/")
    private var house: House { House(home: home) }

    override func setUpWithError() throws {
        home = FileManager.default.temporaryDirectory.appendingPathComponent("Blob's home \(UUID().uuidString)")
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        try house.open()
    }

    override func tearDownWithError() throws { try FileManager.default.removeItem(at: home) }

    private func answer(_ event: String, from provider: Provider, session: String, _ details: [String: Any] = [:]) throws -> String {
        let fields: [String: Any] = ["hook_event_name": event, "session_id": session, "cwd": home.path]
        let payload = try JSONSerialization.data(withJSONObject: fields.merging(details) { $1 })
        return try MemoryKeeper(store: MemoryStore(file: house.memory, meaning: nil)).answer(payload, from: provider)
    }

    private func context(_ answer: String) throws -> String? {
        let object = try JSONSerialization.jsonObject(with: Data(answer.utf8)) as? [String: [String: String]]
        return object?["hookSpecificOutput"]?["additionalContext"]
    }

    func testClaudeTellsCodex() throws {
        XCTAssertEqual(try answer("UserPromptSubmit", from: .claude, session: "a", ["prompt": "Speed up the checkout tests"]), "{}")
        XCTAssertEqual(try answer("Stop", from: .claude, session: "a", [
            "last_assistant_message": "Done.\nRemember (fix): Checkout tests hang unless Redis is running.",
        ]), "{}")
        XCTAssertTrue(try context(answer("SessionStart", from: .codex, session: "b"))?.contains("unless Redis is running") == true)
        let reminder = try answer("UserPromptSubmit", from: .openCode, session: "c", ["prompt": "Why do checkout tests hang?"])
        XCTAssertTrue(try context(reminder)?.contains("unless Redis is running") == true)
    }

    func testHelpersAndTheirReportsAreLeftOut() throws {
        XCTAssertEqual(try answer("SessionStart", from: .claude, session: "a", ["agent_id": "helper"]), "{}")
        _ = try answer("Stop", from: .claude, session: "a", ["agent_id": "helper", "last_assistant_message": "Remember (fact): Hm."])
        _ = try answer("UserPromptSubmit", from: .claude, session: "a", ["prompt": "<task-notification>Remember: hm.</task-notification>"])
        XCTAssertTrue(try MemoryStore(file: house.memory, meaning: nil).memories().isEmpty)
    }

    func testOtherStepsGetAnEmptyAnswer() throws {
        XCTAssertEqual(try answer("PreToolUse", from: .codex, session: "a", ["tool_name": "Bash"]), "{}")
        XCTAssertEqual(try MemoryKeeper(store: MemoryStore(file: house.memory, meaning: nil)).answer(Data("oops".utf8), from: .claude), "{}")
    }

    // MARK: The script that agents run

    /// Runs report.sh with a stand-in for the memory program.
    private func report(_ payload: String, memoryProgram: String?) throws -> String {
        if let memoryProgram {
            let program = home.appendingPathComponent("program")
            try "#!/bin/sh\n\(memoryProgram)\n".write(to: program, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: program.path)
            try house.startRemembering(with: program)
        }
        let shell = Process()
        let input = Pipe(), output = Pipe()
        shell.executableURL = house.reporter
        shell.arguments = ["claude"]
        shell.standardInput = input
        shell.standardOutput = output
        try shell.run()
        input.fileHandleForWriting.write(Data(payload.utf8))
        try input.fileHandleForWriting.close()
        let words = output.fileHandleForReading.readDataToEndOfFile()
        shell.waitUntilExit()
        XCTAssertEqual(shell.terminationStatus, 0)
        return String(decoding: words, as: UTF8.self)
    }

    private let stop = #"{"hook_event_name":"Stop","session_id":"a","last_assistant_message":"50% \n done \\ \"ok\""}"#

    func testTheMemoryGetsTheWholeReportEvenWhileTheAppIsClosed() throws {
        house.close()
        XCTAssertEqual(try report(stop, memoryProgram: #"printf '%s %s %s\n' "$1" "$2" "$(cat)""#), "hook claude \(stop)\n")
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: house.mailbox.path), [])
    }

    func testABrokenOrMissingMemoryNeverBothersTheAgent() throws {
        XCTAssertEqual(try report(stop, memoryProgram: nil), "{}\n")
        XCTAssertEqual(try report(stop, memoryProgram: "echo trouble >&2; exit 1"), "{}\n")
    }

    func testStepsWhereNothingIsSaidSkipTheMemory() throws {
        let step = #"{"session_id":"a","hook_event_name":"PreToolUse","tool_name":"Bash"}"#
        XCTAssertEqual(try report(step, memoryProgram: "echo asked"), "{}\n")
    }

    func testTurningTheMemoryOffKeepsWhatIsRemembered() throws {
        _ = try answer("Stop", from: .claude, session: "a", ["last_assistant_message": "Remember (fact): Tests need Redis."])
        XCTAssertEqual(try report(stop, memoryProgram: "echo asked"), "asked\n")
        try house.stopRemembering()
        XCTAssertFalse(house.remembers)
        XCTAssertEqual(try report(stop, memoryProgram: nil), "{}\n")
        XCTAssertEqual(try MemoryStore(file: house.memory, meaning: nil).memories().count, 1)
    }
}
