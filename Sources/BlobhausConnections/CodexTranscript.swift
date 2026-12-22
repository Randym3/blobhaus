import Foundation

/// Codex hooks don't say whether a command failed, but the session log does.
/// The log format is undocumented (seen in Codex 0.179), so an unreadable log means "no idea", never an error.
struct CodexTranscript {
    let path: String

    private static let recentBytes: UInt64 = 1_000_000

    func exitCode(ofCall call: String) -> Int? {
        for line in recentLines().reversed() where line.contains(call) && line.contains("exit_code") {
            guard let entry = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
                  let payload = entry["payload"] as? [String: Any],
                  let item = payload["item"] as? [String: Any],
                  item["id"] as? String == call
            else { continue }
            return item["exit_code"] as? Int
        }
        return nil
    }

    private func recentLines() -> [Substring] {
        guard let log = FileHandle(forReadingAtPath: path) else { return [] }
        defer { try? log.close() }
        guard let size = try? log.seekToEnd() else { return [] }
        try? log.seek(toOffset: size > Self.recentBytes ? size - Self.recentBytes : 0)
        guard let contents = try? log.readToEnd() else { return [] }
        return String(decoding: contents, as: UTF8.self).split(separator: "\n")
    }
}
