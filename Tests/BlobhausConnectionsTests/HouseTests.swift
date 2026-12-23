import BlobhausCore
import XCTest
@testable import BlobhausConnections

final class HouseTests: XCTestCase {
    private var home = URL(fileURLWithPath: "/")
    private var house: House { House(home: home) }
    private var claudeSettings: URL { home.appendingPathComponent(".claude/settings.json") }

    override func setUpWithError() throws {
        home = FileManager.default.temporaryDirectory.appendingPathComponent("Blob's home \(UUID().uuidString)")
        try FileManager.default.createDirectory(at: home.appendingPathComponent(".claude"), withIntermediateDirectories: true)
        try house.open()
    }

    override func tearDownWithError() throws { try FileManager.default.removeItem(at: home) }

    /// Runs the installed hook the way Claude Code does.
    private func runHook(_ event: String, payload: String) throws -> String {
        let settings = try settingsObject()
        let groups = (settings["hooks"] as? [String: [[String: Any]]])?[event]
        let command = try XCTUnwrap((groups?.last?["hooks"] as? [[String: Any]])?.first?["command"] as? String)
        let shell = Process()
        let input = Pipe(), output = Pipe()
        shell.executableURL = URL(fileURLWithPath: "/bin/sh")
        shell.arguments = ["-c", command]
        shell.environment = ["HOME": home.path, "PATH": "/usr/bin:/bin"]
        shell.standardInput = input
        shell.standardOutput = output
        try shell.run()
        // A hook with nothing to do may be gone before it is written to. That is fine, and must not end the tests.
        signal(SIGPIPE, SIG_IGN)
        try? input.fileHandleForWriting.write(contentsOf: Data(payload.utf8))
        try input.fileHandleForWriting.close()
        shell.waitUntilExit()
        XCTAssertEqual(shell.terminationStatus, 0)
        return String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    }

    private func settingsObject() throws -> [String: Any] {
        try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: claudeSettings)) as? [String: Any])
    }

    func testAReportTravelsFromTheHookToTheMailboxOnce() throws {
        try Connection(provider: .claude, house: house).turnOn()
        let output = try runHook("Stop", payload: #"{"session_id":"s","cwd":"/work/shop","hook_event_name":"Stop"}"#)
        XCTAssertEqual(output, "{}\n")
        let mailbox = Mailbox(house: house)
        XCTAssertEqual(mailbox.collect().map(\.happening), [.finishedTurn])
        XCTAssertTrue(mailbox.collect().isEmpty)
    }

    func testNothingIsStoredWhileTheAppIsClosed() throws {
        try Connection(provider: .claude, house: house).turnOn()
        house.close()
        _ = try runHook("Stop", payload: #"{"session_id":"s","hook_event_name":"Stop"}"#)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: house.mailbox.path), [])
    }

    func testAgentsKeepWorkingAfterTheHouseIsDeleted() throws {
        try Connection(provider: .claude, house: house).turnOn()
        try FileManager.default.removeItem(at: house.folder)
        XCTAssertEqual(try runHook("Stop", payload: "{}"), "{}\n")
    }

    func testConnectingKeepsOtherSettingsAndDisconnectingRestoresThem() throws {
        let original = #"{"model":"opus","hooks":{"Stop":[{"hooks":[{"type":"command","command":"say done"}]}]}}"#
        try Data(original.utf8).write(to: claudeSettings)
        let connection = Connection(provider: .claude, house: house)
        let before = try settingsObject() as NSDictionary

        try connection.turnOn()
        let once = try Data(contentsOf: claudeSettings)
        try connection.turnOn()
        XCTAssertEqual(try Data(contentsOf: claudeSettings), once)
        XCTAssertTrue(connection.isOn)
        XCTAssertTrue(String(decoding: once, as: UTF8.self).contains("say done"))

        try connection.turnOff()
        XCTAssertFalse(connection.isOn)
        XCTAssertEqual(try settingsObject() as NSDictionary, before)
        XCTAssertEqual(try String(contentsOf: claudeSettings.appendingPathExtension("before-blobhaus"), encoding: .utf8), original)
    }

    func testBrokenSettingsAreLeftAlone() throws {
        try Data("{ // my notes\n}".utf8).write(to: claudeSettings)
        XCTAssertThrowsError(try Connection(provider: .claude, house: house).turnOn())
        XCTAssertEqual(try String(contentsOf: claudeSettings, encoding: .utf8), "{ // my notes\n}")
    }

    func testLinkedSettingsStayLinked() throws {
        let dotfile = home.appendingPathComponent("dotfiles.json")
        try Data("{}".utf8).write(to: dotfile)
        try FileManager.default.createSymbolicLink(at: claudeSettings, withDestinationURL: dotfile)
        try Connection(provider: .claude, house: house).turnOn()
        XCTAssertTrue(try String(contentsOf: dotfile, encoding: .utf8).contains("report.sh"))
    }

    func testTaskTextCannotEscapeTheLaunchScript() throws {
        let script = TerminalScript.startAgent(.claude, in: URL(fileURLWithPath: "/work/it's here"), task: "don't; $(rm -rf x)")
        XCTAssertTrue(script.text.contains(#"cd '/work/it'\''s here'"#))
        XCTAssertTrue(script.text.contains(#"claude -- 'don'\''t; $(rm -rf x)'"#))
    }
}
