import Foundation

/// The folder in the home directory that Blobhaus shares with the agents' command line tools.
public struct House: Sendable {
    let home: URL

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.home = home
    }

    var folder: URL { home.appendingPathComponent(".blobhaus") }
    var mailbox: URL { folder.appendingPathComponent("mailbox") }
    public var savedGame: URL { folder.appendingPathComponent("game.json") }
    public var memory: URL { folder.appendingPathComponent("memory.sqlite") }
    /// Finds memories by their meaning.
    public var memoryModel: URL { folder.appendingPathComponent("meaning.model") }
    var memoryProgram: URL { folder.appendingPathComponent("blobhaus-memory") }
    public var tasks: URL { folder.appendingPathComponent("tasks") }
    public var chats: URL { folder.appendingPathComponent("chats") }
    var launches: URL { folder.appendingPathComponent("launches") }
    var reporter: URL { folder.appendingPathComponent("report.sh") }
    var occupant: URL { folder.appendingPathComponent("app.pid") }

    /// Safe to call on every launch.
    public func open() throws {
        let ownerOnly: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        for folder in [folder, mailbox, launches, tasks, chats] {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: ownerOnly)
        }
        try Data(Self.reporterScript.utf8).write(to: reporter, options: .atomic)
        try FileManager.default.setAttributes(ownerOnly, ofItemAtPath: reporter.path)
        try Data("\(ProcessInfo.processInfo.processIdentifier)".utf8).write(to: occupant, options: .atomic)
    }

    public func close() {
        try? FileManager.default.removeItem(at: occupant)
    }

    public var remembers: Bool { FileManager.default.isExecutableFile(atPath: memoryProgram.path) }

    /// Agents share a memory for as long as this program is in the house. It is a copy, so it works while the app is closed
    /// or has moved. Replaced in one step, because an agent may be running it.
    /// Without a model, they find only what shares words with a request.
    public func startRemembering(with program: URL, model: URL? = nil) throws {
        if let model { try replace(memoryModel, with: model) }
        try replace(memoryProgram, with: program)
    }

    private func replace(_ file: URL, with original: URL) throws {
        let copy = file.appendingPathExtension("new")
        try? FileManager.default.removeItem(at: copy)
        try FileManager.default.copyItem(at: original, to: copy)
        guard rename(copy.path, file.path) == 0 else { throw CocoaError(.fileWriteUnknown) }
    }

    /// Agents stop reading and saving. What they remember stays.
    public func stopRemembering() throws {
        if remembers { try FileManager.default.removeItem(at: memoryProgram) }
    }

    /// Agents run this on every step, so it stays quick, always succeeds, and drops the report when the app is closed.
    /// Only the steps where something is said go to the memory. The chat's lead is left out, because the chat
    /// looks after its memory itself, and the lead's request is mostly a summary of it.
    /// Codex rejects a hook that prints anything but JSON, hence the empty object.
    private static let reporterScript = #"""
        #!/bin/sh
        # Usage: report.sh <provider>, with the agent's hook payload on standard input.
        house="$(dirname "$0")"
        payload="$(cat)"
        if kill -0 "$(cat "$house/app.pid" 2>/dev/null)" 2>/dev/null; then
            umask 077
            letter="$(mktemp "$house/mailbox/$1.XXXXXXXX")" && printf '%s' "$payload" > "$letter" && mv "$letter" "$letter.json"
        fi
        answer=
        [ -n "$\#(Assignment.leadMark)" ] && payload=
        case "$payload" in
        *'"hook_event_name":'*'"SessionStart"'* | *'"hook_event_name":'*'"UserPromptSubmit"'* | *'"hook_event_name":'*'"Stop"'*)
            [ -x "$house/blobhaus-memory" ] && answer="$(printf '%s' "$payload" | "$house/blobhaus-memory" hook "$1" 2>/dev/null)"
            ;;
        esac
        printf '%s\n' "${answer:-"{}"}"
        exit 0

        """#
}
