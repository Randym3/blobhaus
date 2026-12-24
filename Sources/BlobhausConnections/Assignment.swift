import BlobhausCore
import Foundation

/// One turn of work for an agent that runs without a terminal: what was asked, where, and in which conversation.
///
/// Nobody can answer a permission prompt here, so the agent may work freely, but only inside `folder`.
/// Claude Code and Codex enforce that with a sandbox. OpenCode has none.
public struct Assignment: Sendable {
    public enum Conversation: Sendable {
        case new
        case resumed(String)
    }

    public enum Role: Sendable {
        /// Changes files and runs commands.
        case worker
        /// Reads, thinks, and answers, but can't change anything.
        case lead
    }

    public let provider: Provider
    /// As the tool calls it. Nil for the tool's own choice.
    let model: String?
    let role: Role
    let words: String
    let folder: URL
    let conversation: Conversation
    let mayDownload: Bool

    public init(
        provider: Provider, model: String? = nil, role: Role = .worker, words: String, folder: URL,
        conversation: Conversation = .new, mayDownload: Bool = false
    ) {
        self.provider = provider
        self.model = model
        self.role = role
        self.words = words
        self.folder = folder
        self.conversation = conversation
        self.mayDownload = mayDownload
    }

    /// For the person's own shell, because apps don't see the PATH that .zshrc sets up.
    /// The request is read from a file, so no quoting can go wrong and shell startup files can't swallow it.
    func script(readingWordsFrom file: URL) -> String {
        let program = CommandLineTool(provider).program
        return """
        PATH="$PATH:\(CommandLineTool.installFolders)"
        cd \(folder.path.quotedForShell) || exit 1
        command -v \(program) > /dev/null || {
            echo "\(provider.displayName) isn't installed yet. Press Command-K and add it." >&2
            exit 1
        }
        \(role == .lead ? leadCommand : command) < \(file.path.quotedForShell)
        """
    }

    /// `exec` makes the agent take the shell's place, so stopping the process stops the agent.
    private var command: String {
        switch provider {
        case .claude:
            let start = "exec claude -p --verbose --output-format stream-json --permission-mode acceptEdits --settings \(claudeSettings.quotedForShell)\(modelOption)"
            guard case .resumed(let session) = conversation else { return start }
            return "\(start) --resume \(session.quotedForShell)"
        case .codex:
            let internet = mayDownload ? " -c sandbox_workspace_write.network_access=true" : ""
            let start = "exec codex exec --json --skip-git-repo-check --sandbox workspace-write\(internet)\(modelOption)"
            guard case .resumed(let session) = conversation else { return "\(start) -" }
            return "\(start) resume \(session.quotedForShell) -"
        case .openCode:
            let start = "\(Self.findStandaloneOption)\nexec opencode run $alone --format json\(modelOption)"
            guard case .resumed(let session) = conversation else { return start }
            return "\(start) --session \(session.quotedForShell)"
        }
    }

    /// Nothing here can write, not even a command. The lead reads what other agents wrote, and a trap in there should lead nowhere.
    private var leadCommand: String {
        let mark = "export \(Self.leadMark)=1"
        switch provider {
        case .claude:
            return "\(mark)\nexec claude -p --verbose --output-format stream-json --no-session-persistence"
                + " --tools Read,Glob,Grep --strict-mcp-config --disallowedTools 'mcp__*'\(modelOption)"
        case .codex:
            return "\(mark)\nexec codex exec --json --skip-git-repo-check --ephemeral --sandbox read-only\(modelOption) -"
        case .openCode:
            let onlyReading = #"{"*":"deny","read":"allow","glob":"allow","grep":"allow","list":"allow"}"#
            return """
            \(mark)
            export OPENCODE_PERMISSION=\(onlyReading.quotedForShell)
            \(Self.findStandaloneOption)
            exec opencode run $alone --format json\(modelOption)
            """
        }
    }

    /// Set for the chat's lead, so report.sh can tell it apart.
    static let leadMark = "BLOBHAUS_LEAD"

    /// OpenCode 2 would hand the work to a background service that outlives a stopped task.
    private static let findStandaloneOption =
        "alone=(); opencode run --help 2>&1 < /dev/null | grep -q -- --standalone && alone=(--standalone)"

    private var modelOption: String { model.map { " --model \($0.quotedForShell)" } ?? "" }

    private var claudeSettings: String {
        let hosts = mayDownload ? Self.packageHosts.map { "\"\($0)\"" }.joined(separator: ",") : ""
        return """
        {"sandbox":{"enabled":true,"failIfUnavailable":true,"autoAllowBashIfSandboxed":true,\
        "allowUnsandboxedCommands":false,"network":{"allowedDomains":[\(hosts)]}}}
        """
    }

    /// Claude Code's sandbox can't open the whole internet, only the hosts it is given.
    private static let packageHosts = [
        "registry.npmjs.org", "registry.yarnpkg.com", "pypi.org", "files.pythonhosted.org",
        "github.com", "*.github.com", "*.githubusercontent.com",
        "crates.io", "*.crates.io", "proxy.golang.org", "sum.golang.org", "rubygems.org", "*.rubygems.org",
        "repo1.maven.org", "repo.maven.apache.org", "cdn.cocoapods.org",
    ]
}

extension Provider {
    /// Whether the tool itself makes sure that commands only change files in the agent's folder.
    public var hasSandbox: Bool { self != .openCode }
}
