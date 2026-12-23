import BlobhausCore
import Foundation

/// What matters in one line of an agent's JSON output. What it does in between is told by its hooks.
public enum AgentNews: Equatable, Sendable {
    case joined(session: String)
    case said(String)
    case failed(String)

    /// Shell startup files may print greetings in between, so anything that isn't JSON is no news.
    static func read(_ line: Data, from provider: Provider) -> [AgentNews] {
        guard let fields = try? JSONSerialization.jsonObject(with: line) as? [String: Any],
              let type = fields["type"] as? String
        else { return [] }
        switch provider {
        case .claude: return claudeNews(type, fields)
        case .codex: return codexNews(type, fields)
        case .openCode: return openCodeNews(type, fields)
        }
    }

    private static func claudeNews(_ type: String, _ fields: [String: Any]) -> [AgentNews] {
        switch type {
        case "system" where fields["subtype"] as? String == "init":
            return (fields["session_id"] as? String).map { [.joined(session: $0)] } ?? []
        case "assistant":
            let isHelper = fields["parent_tool_use_id"] is String
            let message = fields["message"] as? [String: Any]
            let parts = message?["content"] as? [[String: Any]] ?? []
            // Claude Code puts its own error messages in the agent's mouth. They come again as the result.
            let isRealAnswer = message?["model"] as? String != "<synthetic>"
            return isHelper || !isRealAnswer ? [] : said(parts.compactMap { $0["text"] as? String }.joined(separator: "\n"))
        case "result" where fields["is_error"] as? Bool == true:
            let errors = (fields["errors"] as? [String])?.joined(separator: "\n")
            return [.failed(fields["result"] as? String ?? errors ?? "Claude Code stopped early.")]
        default: return []
        }
    }

    private static func codexNews(_ type: String, _ fields: [String: Any]) -> [AgentNews] {
        switch type {
        case "thread.started":
            return (fields["thread_id"] as? String).map { [.joined(session: $0)] } ?? []
        case "item.completed":
            let item = fields["item"] as? [String: Any]
            return item?["type"] as? String == "agent_message" ? said(item?["text"] as? String ?? "") : []
        case "turn.failed":
            let error = fields["error"] as? [String: Any]
            return [.failed(error?["message"] as? String ?? "Codex stopped early.")]
        default: return []
        }
    }

    private static func openCodeNews(_ type: String, _ fields: [String: Any]) -> [AgentNews] {
        let part = fields["part"] as? [String: Any]
        switch type {
        case "step_start":
            return (fields["sessionID"] as? String).map { [.joined(session: $0)] } ?? []
        case "text":
            return said(part?["text"] as? String ?? "")
        case "error":
            let error = fields["error"] as? [String: Any]
            let details = error?["data"] as? [String: Any]
            let reason = details?["message"] ?? error?["message"] ?? error?["name"]
            return [.failed(reason as? String ?? "OpenCode stopped early.")]
        default: return []
        }
    }

    private static func said(_ text: String) -> [AgentNews] {
        let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return words.isEmpty ? [] : [.said(words)]
    }
}
