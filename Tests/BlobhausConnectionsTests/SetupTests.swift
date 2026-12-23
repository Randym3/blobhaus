import BlobhausCore
import XCTest
@testable import BlobhausConnections

/// Runs the real scripts in zsh, with pretend command line tools. The scripts download and run installers,
/// so these tests must never be able to find the real curl or a real agent.
final class SetupTests: XCTestCase {
    private var home = URL(fileURLWithPath: "/")
    private var bin: URL { home.appendingPathComponent(".local/bin") }

    override func setUpWithError() throws {
        try XCTSkipUnless(FileManager.default.isExecutableFile(atPath: "/bin/zsh"), "needs zsh")
        home = FileManager.default.temporaryDirectory.appendingPathComponent("setup-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: bin, withIntermediateDirectories: true)
        try "echo Welcome back".write(to: home.appendingPathComponent(".zshrc"), atomically: true, encoding: .utf8)
        // A Mac's own login files put the system folders first, so the PATH a test passes in doesn't last.
        try "PATH=/usr/bin:/bin:$PATH".write(to: home.appendingPathComponent(".zprofile"), atomically: true, encoding: .utf8)
        for program in ["sh", "bash", "chmod"] {
            try FileManager.default.createSymbolicLink(atPath: bin.appendingPathComponent(program).path, withDestinationPath: "/bin/\(program)")
        }
    }

    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: home) }

    private func pretend(_ program: String, _ script: String) throws {
        let file = bin.appendingPathComponent(program)
        try "#!/bin/sh\n\(script)\n".write(to: file, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
    }

    private func zsh(_ text: String) throws -> String {
        let shell = Process()
        let output = Pipe()
        shell.executableURL = URL(fileURLWithPath: "/bin/zsh")
        // Set after the login files have run, and with only the pretend folder in it.
        shell.arguments = ["-ilc", "PATH='\(bin.path)'\n" + text]
        shell.environment = ["HOME": home.path]
        shell.standardInput = FileHandle.nullDevice
        shell.standardOutput = output
        shell.standardError = FileHandle.nullDevice
        try shell.run()
        return String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    }

    private func readiness(of provider: Provider) throws -> Readiness? {
        Readiness.answer(in: try zsh(Readiness.question(about: CommandLineTool(provider))))
    }

    /// Leaves out the first lines, which would delete the zsh program instead of the saved script.
    private func runSetup(_ provider: Provider) throws -> String {
        try zsh(TerminalScript.setUp(provider).text.replacingOccurrences(of: "rm -f \"$0\"\n", with: ""))
    }

    func testTheRealDownloaderIsOutOfReach() throws {
        XCTAssertEqual(try zsh("command -v curl wget claude codex opencode; echo end").split(separator: "\n").last, "end")
        XCTAssertFalse(try zsh("command -v curl").contains("curl"))
    }

    func testReadinessTellsMissingSignedOutAndReadyApart() throws {
        XCTAssertEqual(try readiness(of: .claude), .notInstalled)
        try pretend("claude", "exit 1")
        XCTAssertEqual(try readiness(of: .claude), .signedOut)
        try pretend("claude", "exit 0")
        XCTAssertEqual(try readiness(of: .claude), .ready)
    }

    func testSetupInstallsAMissingToolAndSignsIn() throws {
        try pretend("curl", """
        printf '%s\\n' 'printf "#!/bin/sh\\necho ran: \\$*\\n[ \\"\\$2\\" != status ]\\n" > "$HOME/.local/bin/claude"' 'chmod +x "$HOME/.local/bin/claude"'
        """)
        let output = try runSetup(.claude)
        XCTAssertTrue(output.contains("Installing"), output)
        XCTAssertTrue(output.contains("ran: auth login"), output)
        XCTAssertTrue(output.contains("is ready"), output)
    }

    func testSetupSkipsWhatIsAlreadyDone() throws {
        try pretend("claude", "echo ran: $*")
        let output = try runSetup(.claude)
        XCTAssertFalse(output.contains("Installing") || output.contains("login"), output)
    }

    func testSetupStopsWhenTheInstallerFails() throws {
        try pretend("curl", "exit 1")
        let output = try runSetup(.openCode)
        XCTAssertTrue(output.contains("didn't install"), output)
        XCTAssertFalse(output.contains("is ready"), output)
    }
}
