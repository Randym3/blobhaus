import BlobhausCore
import Foundation

/// How much setup a provider's command line tool still needs on this Mac.
public enum Readiness: String, Sendable {
    case notInstalled, signedOut, ready

    private static let answerMark = "blobhaus-answer:"
    private static let patience = 15.0

    /// Asks the person's own shell, because apps don't see the PATH that .zshrc sets up. Takes a second or two.
    /// Returns nil when the shell gives no clear answer.
    public static func check(_ provider: Provider) -> Readiness? {
        let shell = Process()
        let output = Pipe()
        shell.executableURL = URL(fileURLWithPath: "/bin/zsh")
        shell.arguments = ["-ilc", question(about: CommandLineTool(provider))]
        shell.standardInput = FileHandle.nullDevice
        shell.standardOutput = output
        shell.standardError = FileHandle.nullDevice
        guard (try? shell.run()) != nil else { return nil }
        DispatchQueue.global().asyncAfter(deadline: .now() + patience) {
            // An interactive shell ignores a polite request to stop.
            if shell.isRunning { kill(shell.processIdentifier, SIGKILL) }
        }
        return answer(in: String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self))
    }

    static func question(about tool: CommandLineTool) -> String {
        """
        PATH="$PATH:\(CommandLineTool.installFolders)"
        if ! command -v \(tool.program) > /dev/null; then echo "\(answerMark)\(notInstalled.rawValue)"
        elif { \(tool.signInCheck ?? "true"); } > /dev/null 2>&1; then echo "\(answerMark)\(ready.rawValue)"
        else echo "\(answerMark)\(signedOut.rawValue)"
        fi
        """
    }

    /// Shell startup files often print greetings, so only the marked line counts.
    static func answer(in output: String) -> Readiness? {
        output.split(whereSeparator: \.isNewline)
            .last { $0.hasPrefix(answerMark) }
            .flatMap { Readiness(rawValue: String($0.dropFirst(answerMark.count))) }
    }
}
