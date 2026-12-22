import BlobhausCore
import Foundation

/// A script that Terminal runs when it is opened. Agents run in a real terminal window, with the person's
/// own sign-in, permission prompts, and shell setup.
public struct TerminalScript: Sendable {
    private let provider: Provider
    private let steps: [String]

    public static func startAgent(_ provider: Provider, in project: URL, task: String) -> TerminalScript {
        let program = provider.program
        let start: String
        switch (task.isEmpty, provider) {
        case (true, _): start = "exec \(program)"
        case (false, .openCode): start = "exec \(program) --prompt \(quoted(task))"
        case (false, .claude), (false, .codex): start = "exec \(program) -- \(quoted(task))"
        }
        return TerminalScript(provider: provider, steps: ["cd \(quoted(project.path)) || exit 1", start])
    }

    public static func signIn(to provider: Provider) -> TerminalScript {
        TerminalScript(provider: provider, steps: ["exec \(provider.signInCommand)"])
    }

    public func save(in house: House) throws -> URL {
        let file = house.launches.appendingPathComponent("\(UUID().uuidString).command")
        try Data(text.utf8).write(to: file, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: file.path)
        return file
    }

    /// An interactive login shell loads .zprofile and .zshrc, where installers put these tools on the PATH.
    var text: String {
        let missing = "\(provider.displayName) isn't installed yet. See \(provider.installPage)"
        let preparation = [
            "#!/bin/zsh -il",
            "rm -f \"$0\"",
            "command -v \(provider.program) > /dev/null || { echo \(Self.quoted(missing)); exit 1 }",
        ]
        return (preparation + steps).joined(separator: "\n") + "\n"
    }

    private static func quoted(_ text: String) -> String {
        "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}

private extension Provider {
    var program: String {
        switch self {
        case .claude: return "claude"
        case .codex: return "codex"
        case .openCode: return "opencode"
        }
    }

    var signInCommand: String {
        switch self {
        case .claude: return "claude auth login"
        case .codex: return "codex login"
        case .openCode: return "opencode auth login"
        }
    }

    var installPage: String {
        switch self {
        case .claude: return "https://code.claude.com/docs/en/setup"
        case .codex: return "https://developers.openai.com/codex/cli"
        case .openCode: return "https://opencode.ai/docs"
        }
    }
}
