import BlobhausCore
import Foundation

/// How to run, install, and sign in to a provider's official command line tool.
struct CommandLineTool {
    let program: String
    let installCommand: String
    let signInCommand: String
    /// Succeeds only when someone is signed in. OpenCode has no such command, and some of its models need no sign-in.
    let signInCheck: String?

    /// Where the official installers put programs. A fresh install isn't on the PATH of a shell that is already open.
    static let installFolders = "$HOME/.local/bin:$HOME/.opencode/bin"

    init(_ provider: Provider) {
        switch provider {
        case .claude:
            program = "claude"
            installCommand = "curl -fsSL https://claude.ai/install.sh | bash"
            signInCommand = "claude auth login"
            signInCheck = "claude auth status"
        case .codex:
            program = "codex"
            installCommand = "curl -fsSL https://chatgpt.com/codex/install.sh | CODEX_NON_INTERACTIVE=1 sh"
            signInCommand = "codex login"
            signInCheck = "codex login status"
        case .openCode:
            program = "opencode"
            installCommand = "curl -fsSL https://opencode.ai/v2/install | bash"
            signInCommand = "opencode auth login"
            signInCheck = nil
        }
    }
}
