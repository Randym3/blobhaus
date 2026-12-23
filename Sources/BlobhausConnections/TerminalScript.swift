import BlobhausCore
import Foundation

/// A script that Terminal runs when it is opened. Agents run in a real terminal window, with the person's
/// own sign-in, permission prompts, and shell setup.
public struct TerminalScript: Sendable {
    private let steps: [String]

    public static func startAgent(_ provider: Provider, in project: URL, task: String) -> TerminalScript {
        let program = CommandLineTool(provider).program
        let start: String
        switch (task.isEmpty, provider) {
        case (true, _): start = program
        case (false, .openCode): start = "\(program) --prompt \(quoted(task))"
        case (false, .claude), (false, .codex): start = "\(program) -- \(quoted(task))"
        }
        return TerminalScript(steps: [
            "cd \(quoted(project.path)) || exit 1",
            """
            command -v \(program) > /dev/null || {
                echo "\(provider.displayName) isn't installed yet. In Blobhaus, press Command-K and add it."
                exit 1
            }
            """,
            start,
        ])
    }

    /// Does only what is still missing: installs the tool, then signs in.
    public static func setUp(_ provider: Provider) -> TerminalScript {
        let tool = CommandLineTool(provider)
        let name = provider.displayName
        let signInCheck = tool.signInCheck ?? "[[ -z $just_installed ]]"
        return TerminalScript(steps: [
            """
            if ! command -v \(tool.program) > /dev/null; then
                echo "Installing \(name) with its official installer."
                \(tool.installCommand)
                rehash
                command -v \(tool.program) > /dev/null || { echo "\(name) didn't install. See the messages above."; exit 1; }
                just_installed=yes
            fi
            { \(signInCheck); } > /dev/null 2>&1 || \(tool.signInCommand) || exit 1
            echo
            """,
            lastStep(for: provider),
        ])
    }

    /// Codex runs new hooks only after the person has trusted them inside Codex.
    private static func lastStep(for provider: Provider) -> String {
        guard provider == .codex else {
            return "echo \"\(provider.displayName) is ready. You can close this window.\""
        }
        return """
        echo "One last step. When Codex opens, type /hooks and trust the Blobhaus hooks."
        codex
        """
    }

    public func save(in house: House) throws -> URL {
        let file = house.launches.appendingPathComponent("\(UUID().uuidString).command")
        try Data(text.utf8).write(to: file, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: file.path)
        return file
    }

    /// An interactive login shell loads .zprofile and .zshrc, where people set up their PATH.
    var text: String {
        let preparation = [
            "#!/bin/zsh -il",
            "rm -f \"$0\"",
            "PATH=\"$PATH:\(CommandLineTool.installFolders)\"",
        ]
        return (preparation + steps).joined(separator: "\n") + "\n"
    }

    private static func quoted(_ text: String) -> String { text.quotedForShell }
}

extension String {
    var quotedForShell: String { "'" + replacingOccurrences(of: "'", with: "'\\''") + "'" }
}
