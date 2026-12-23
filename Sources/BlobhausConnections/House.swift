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
    var launches: URL { folder.appendingPathComponent("launches") }
    var reporter: URL { folder.appendingPathComponent("report.sh") }
    var occupant: URL { folder.appendingPathComponent("app.pid") }

    /// Safe to call on every launch.
    public func open() throws {
        let ownerOnly: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        for folder in [folder, mailbox, launches] {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: ownerOnly)
        }
        try Data(Self.reporterScript.utf8).write(to: reporter, options: .atomic)
        try FileManager.default.setAttributes(ownerOnly, ofItemAtPath: reporter.path)
        try Data("\(ProcessInfo.processInfo.processIdentifier)".utf8).write(to: occupant, options: .atomic)
    }

    public func close() {
        try? FileManager.default.removeItem(at: occupant)
    }

    /// Agents run this on every step, so it stays quick, always succeeds, and drops the report when the app is closed.
    /// Codex rejects a hook that prints anything but JSON, hence the empty object.
    private static let reporterScript = #"""
        #!/bin/sh
        # Usage: report.sh <provider>, with the agent's hook payload on standard input.
        house="$(dirname "$0")"
        if kill -0 "$(cat "$house/app.pid" 2>/dev/null)" 2>/dev/null; then
            umask 077
            letter="$(mktemp "$house/mailbox/$1.XXXXXXXX")" && cat > "$letter" && mv "$letter" "$letter.json"
        else
            cat > /dev/null
        fi
        echo '{}'
        exit 0

        """#
}
