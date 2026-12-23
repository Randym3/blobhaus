import Foundation

public struct GitError: LocalizedError {
    let message: String
    public var errorDescription: String? { message }
}

/// Runs git with a repository of our own. The files it looks at can be in any folder.
///
/// Agents can write to the .git folder of their copy, and git runs programs that are named in there.
/// That is why Blobhaus never uses the agent's repository to look at the agent's files.
struct Git: Sendable {
    let repository: URL

    struct Answer {
        let status: Int32
        let output: Data
        let complaint: String
        var text: String { String(decoding: output, as: UTF8.self).trimmingCharacters(in: .newlines) }
        /// Output of commands that were run with -z.
        var fields: [String] { String(decoding: output, as: UTF8.self).split(separator: "\0", omittingEmptySubsequences: false).map(String.init) }
    }

    @discardableResult
    func run(_ arguments: String..., files: URL? = nil, index: URL? = nil) throws -> Answer {
        var options = ["--git-dir=\(repository.path)"]
        if let files { options.append("--work-tree=\(files.path)") }
        return try Self.succeed(options + arguments, in: files, index: index)
    }

    /// For the few commands that must use the repository a folder already has.
    @discardableResult
    static func run(in folder: URL, _ arguments: String...) throws -> Answer {
        try succeed(arguments, in: folder, index: nil)
    }

    private static func succeed(_ arguments: [String], in folder: URL?, index: URL?) throws -> Answer {
        let answer = try ask(arguments, in: folder, index: index)
        guard answer.status == 0 else {
            throw GitError(message: answer.complaint.isEmpty ? "git \(arguments.last ?? "") didn't work." : answer.complaint)
        }
        return answer
    }

    /// For commands that say something with their exit code.
    func ask(_ arguments: String...) throws -> Answer {
        try Self.ask(["--git-dir=\(repository.path)"] + arguments, in: nil, index: nil)
    }

    private static func ask(_ arguments: [String], in folder: URL?, index: URL?) throws -> Answer {
        let process = Process()
        let output = Pipe()
        let complaints = FileManager.default.temporaryDirectory.appendingPathComponent("blobhaus-git-\(UUID().uuidString)")
        try Data().write(to: complaints)
        defer { try? FileManager.default.removeItem(at: complaints) }

        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        // The person's own hooks and file watchers have no business here.
        process.arguments = ["-c", "core.hooksPath=/dev/null", "-c", "core.fsmonitor=false", "--literal-pathspecs"] + arguments
        process.currentDirectoryURL = folder
        process.environment = environment(index: index)
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = output
        process.standardError = try FileHandle(forWritingTo: complaints)
        try process.run()
        let answer = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let complaint = (try? String(contentsOf: complaints, encoding: .utf8)) ?? ""
        return Answer(
            status: process.terminationStatus, output: answer,
            complaint: complaint.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    private static func environment(index: URL?) -> [String: String] {
        var variables = ProcessInfo.processInfo.environment.filter { !$0.key.hasPrefix("GIT_") }
        // Apps start with a short PATH, and git needs to find helpers such as git-lfs.
        variables["PATH"] = (variables["PATH"] ?? "/usr/bin:/bin") + ":/opt/homebrew/bin:/usr/local/bin"
        variables["GIT_TERMINAL_PROMPT"] = "0"
        for role in ["AUTHOR", "COMMITTER"] {
            variables["GIT_\(role)_NAME"] = "Blobhaus"
            variables["GIT_\(role)_EMAIL"] = "blobhaus@localhost"
        }
        variables["GIT_INDEX_FILE"] = index?.path
        return variables
    }
}
