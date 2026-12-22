import BlobhausCore
import XCTest
@testable import BlobhausConnections

/// Payloads are trimmed copies of what Claude Code 2.1.356 and Codex 0.179 really sent.
final class HookReportTests: XCTestCase {
    private func happening(_ json: String, from provider: Provider = .claude) -> Happening? {
        HookReport(Data(json.utf8))?.event(from: provider)?.happening
    }

    private func bash(_ event: String, _ command: String) -> String {
        #"{"session_id":"s","cwd":"/work/shop","hook_event_name":"\#(event)","tool_name":"Bash","tool_input":{"command":"\#(command)"}}"#
    }

    func testFailingCommandIsABug() {
        let tests = ToolUse(kind: .running, subject: "npm test --watch", check: "npm test")
        XCTAssertEqual(happening(bash("PostToolUseFailure", "cd /work/shop && CI=1 npm test --watch")), .failedTool(tests))
    }

    func testLookingAroundHappensAtTheBookshelfAndNeverMakesBugs() {
        let search = ToolUse(kind: .researching, subject: "rg TODO src", check: "rg TODO src")
        XCTAssertEqual(happening(bash("PreToolUse", "rg TODO src")), .startedTool(search))
        XCTAssertEqual(happening(bash("PostToolUseFailure", "rg TODO src")), .finishedTool(search))
    }

    func testHelperBelongsToTheSessionThatStartedIt() {
        let json = #"{"session_id":"boss","agent_id":"helper","cwd":"/work/shop","hook_event_name":"SubagentStart"}"#
        let event = HookReport(Data(json.utf8))?.event(from: .claude)
        XCTAssertEqual(event, AgentEvent(
            agent: AgentID(provider: .claude, session: "helper"),
            parent: AgentID(provider: .claude, session: "boss"),
            project: "shop", happening: .arrived
        ))
    }

    func testHelperReportIsNotANewTask() {
        XCTAssertEqual(happening(#"{"session_id":"s","hook_event_name":"UserPromptSubmit","prompt":"<task-notification>"}"#), .resumedTask)
        XCTAssertEqual(happening(#"{"session_id":"s","hook_event_name":"UserPromptSubmit","prompt":"add a door"}"#), .gotNewTask)
    }

    func testCodexPatchNamesTheFile() {
        let json = #"{"session_id":"s","hook_event_name":"PreToolUse","tool_name":"apply_patch","tool_input":{"command":"*** Begin Patch\n*** Add File: src/b.txt\n+hi\n*** End Patch\n"}}"#
        XCTAssertEqual(happening(json, from: .codex), .startedTool(ToolUse(kind: .coding, subject: "b.txt", check: "apply_patch b.txt")))
    }

    func testCodexFailureComesFromTheSessionLog() throws {
        let log = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: log) }
        try Data("""
        {"type":"event_msg","payload":{"type":"item_completed","item":{"type":"CommandExecution","id":"c8","exit_code":2}}}
        {"type":"event_msg","payload":{"type":"item_completed","item":{"type":"CommandExecution","id":"c9","exit_code":0}}}

        """.utf8).write(to: log)
        func report(_ call: String) -> String {
            #"{"session_id":"s","hook_event_name":"PostToolUse","tool_name":"Bash","tool_use_id":"\#(call)","tool_input":{"command":"make"},"transcript_path":"\#(log.path)"}"#
        }
        let make = ToolUse(kind: .running, subject: "make")
        XCTAssertEqual(happening(report("c8"), from: .codex), .failedTool(make))
        XCTAssertEqual(happening(report("c9"), from: .codex), .finishedTool(make))
        XCTAssertEqual(happening(report("unknown"), from: .codex), .finishedTool(make))
    }

    func testGarbageIsIgnored() {
        XCTAssertNil(happening("not json"))
        XCTAssertNil(happening(#"{"session_id":"s","hook_event_name":"SomethingNew"}"#))
        XCTAssertNotNil(happening(bash("PreToolUse", "")))
    }
}
