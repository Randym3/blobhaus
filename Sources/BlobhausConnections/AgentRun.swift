import BlobhausCore
import Foundation

/// The shell that agents are started from.
package struct AgentShell: Sendable {
    var environment: [String: String]?
    /// Runs before anything else, but after the shell's startup files.
    var opening: String

    package static let personal = AgentShell(environment: nil, opening: "")

    /// Can only find programs in `programs`, so a test never starts a real agent.
    package static func pretend(home: URL, programs: URL) -> AgentShell {
        AgentShell(environment: ["HOME": home.path], opening: "PATH=\(programs.path.quotedForShell)\n")
    }
}

/// An agent at work on one assignment, without a terminal window.
public final class AgentRun: @unchecked Sendable {
    private let provider: Provider
    private let process = Process()
    private let output: URL
    private let complaints: URL

    private static let betweenLooks: UInt64 = 200_000_000
    private static let patienceAfterStop = 5.0

    /// Starts right away. `papers` is a folder for the request and the agent's output.
    ///
    /// The output goes to a file and not through a pipe, because a server that the agent leaves running
    /// would keep a pipe open forever.
    package init(_ assignment: Assignment, papers: URL, shell: AgentShell = .personal) throws {
        provider = assignment.provider
        output = papers.appendingPathComponent("output.jsonl")
        complaints = papers.appendingPathComponent("complaints.txt")
        let request = papers.appendingPathComponent("request.txt")
        try Data(assignment.words.utf8).write(to: request, options: .atomic)
        for file in [output, complaints] { try Data().write(to: file) }

        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-ilc", shell.opening + assignment.script(readingWordsFrom: request)]
        if let environment = shell.environment { process.environment = environment }
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = try FileHandle(forWritingTo: output)
        process.standardError = try FileHandle(forWritingTo: complaints)
        try process.run()
    }

    /// Returns when the agent is done. The answer is nil when all went well, or else what went wrong.
    public func follow(_ tell: @Sendable (AgentNews) async -> Void) async -> String? {
        guard let reader = try? FileHandle(forReadingFrom: output) else { return "The agent's output can't be read." }
        defer { try? reader.close() }
        var unread = Data()
        var problem: String?
        var isOver = false
        while !isOver {
            // Asked before reading, so that nothing written in between is missed.
            isOver = !process.isRunning
            unread += (try? reader.readToEnd()) ?? Data()
            if isOver { unread.append(UInt8(ascii: "\n")) }
            guard let end = unread.lastIndex(of: UInt8(ascii: "\n")) else {
                try? await Task.sleep(nanoseconds: Self.betweenLooks)
                continue
            }
            for news in unread[..<end].split(separator: UInt8(ascii: "\n")).flatMap({ AgentNews.read(Data($0), from: provider) }) {
                // An agent that speaks again has recovered.
                if case .failed(let reason) = news { problem = reason } else { problem = nil }
                await tell(news)
            }
            unread = Data(unread[unread.index(after: end)...])
            if !isOver { try? await Task.sleep(nanoseconds: Self.betweenLooks) }
        }
        return problem ?? (process.terminationStatus == 0 ? nil : lastComplaint)
    }

    public func stop() {
        guard process.isRunning else { return }
        process.terminate()
        DispatchQueue.global().asyncAfter(deadline: .now() + Self.patienceAfterStop) { [process] in
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
        }
    }

    private var lastComplaint: String {
        let text = (try? Data(contentsOf: complaints)).map { String(decoding: $0.suffix(2000), as: UTF8.self) } ?? ""
        let lines = text.split(whereSeparator: \.isNewline).suffix(3).joined(separator: "\n")
        return lines.isEmpty ? "\(provider.displayName) stopped with code \(process.terminationStatus)." : lines
    }
}
