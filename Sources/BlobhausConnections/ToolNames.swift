import BlobhausCore
import Foundation

extension ToolUse {
    /// Tools missing from this table, such as to-do lists and MCP tools, are done at the desk.
    private static let kinds: [String: Kind] = [
        "edit": .coding, "write": .coding, "multiedit": .coding, "notebookedit": .coding,
        "apply_patch": .coding, "patch": .coding,
        "read": .researching, "grep": .researching, "glob": .researching, "list": .researching,
        "webfetch": .researching, "websearch": .researching, "web_search": .researching,
        "view_image": .researching, "lsp": .researching, "skill": .researching, "toolsearch": .researching,
        "agent": .discussing, "subagent": .discussing, "task": .discussing, "sendmessage": .discussing,
        "spawn_agent": .discussing, "send_input": .discussing, "send_message": .discussing,
        "wait": .discussing, "wait_agent": .discussing,
        "askuserquestion": .askingYou, "exitplanmode": .askingYou,
        "question": .askingYou, "request_user_input": .askingYou,
    ]

    init(toolName: String, input: [String: Any]) {
        let name = toolName.lowercased()
        func text(_ keys: String...) -> String? { keys.lazy.compactMap { input[$0] as? String }.first }

        if name == "bash" || name == "shell", let command = text("command") {
            self.init(shellCommand: ShellCommand(command))
            return
        }
        let patchedFile = name == "apply_patch" ? text("command", "patchText").flatMap(Self.firstFile(inPatch:)) : nil
        let file = (patchedFile ?? text("file_path", "filePath", "path")).map { URL(fileURLWithPath: $0).lastPathComponent }
        let subject = file ?? text("pattern", "query", "url", "description", "name") ?? toolName
        self.init(kind: Self.kinds[name] ?? .running, subject: subject, check: "\(name) \(subject)")
    }

    private init(shellCommand command: ShellCommand) {
        self.init(kind: command.onlyLooks ? .researching : .running, subject: command.text, check: command.check)
    }

    private static func firstFile(inPatch patch: String) -> String? {
        for line in patch.split(separator: "\n") {
            for header in ["*** Update File: ", "*** Add File: ", "*** Delete File: "] where line.hasPrefix(header) {
                return String(line.dropFirst(header.count))
            }
        }
        return nil
    }
}

/// A command as the agent typed it, minus any leading `cd` and variable settings.
struct ShellCommand {
    let text: String
    private let words: [Substring]

    private static let lookingPrograms: Set<String> = [
        "ls", "cat", "head", "tail", "grep", "rg", "find", "fd", "tree", "wc", "which", "pwd", "diff", "test", "[", "file", "stat",
    ]

    init(_ command: String) {
        var steps = command.components(separatedBy: "&&").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        while steps.count > 1, steps[0] == "cd" || steps[0].hasPrefix("cd ") { steps.removeFirst() }
        let typed = steps.joined(separator: " && ")
        words = typed.split(whereSeparator: \.isWhitespace).drop { $0.contains("=") && !$0.hasPrefix("-") }.map { $0 }
        text = words.joined(separator: " ")
    }

    var onlyLooks: Bool {
        guard let program = words.first.map(String.init) else { return false }
        let printsLines = program == "sed" && words.contains("-n")
        return Self.lookingPrograms.contains(program) || printsLines
    }

    /// "npm test --watch" and "npm test" are the same check. "npm run lint" is another.
    var check: String {
        words.prefix { !$0.hasPrefix("-") && !"|&;<>".contains($0.first!) }.prefix(3).joined(separator: " ")
    }
}
