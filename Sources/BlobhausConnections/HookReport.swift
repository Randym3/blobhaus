import BlobhausCore
import Foundation

/// One hook payload. Claude Code and Codex share these field names, and the OpenCode plugin copies them.
struct HookReport {
    private let fields: [String: Any]
    let name: String
    let session: String

    init?(_ json: Data) {
        guard let fields = try? JSONSerialization.jsonObject(with: json) as? [String: Any],
              let name = fields["hook_event_name"] as? String,
              let session = fields["session_id"] as? String
        else { return nil }
        self.fields = fields
        self.name = name
        self.session = session
    }

    func event(from provider: Provider) -> AgentEvent? {
        guard let happening = happening(for: provider) else { return nil }
        let main = AgentID(provider: provider, session: session)
        let helper = text("agent_id").map { AgentID(provider: provider, session: $0) }
        let project = folder?.lastPathComponent ?? "/"
        return AgentEvent(agent: helper ?? main, parent: helper == nil ? nil : main, project: project, happening: happening)
    }

    var folder: URL? { text("cwd").map { URL(fileURLWithPath: $0) } }
    var isFromHelper: Bool { text("agent_id") != nil }

    /// What the person typed. Nil when it was a helper reporting in.
    var request: String? { isHelperReportingIn ? nil : text("prompt") }

    /// The agent's last words in this turn.
    var reply: String? { text("last_assistant_message").flatMap { $0.isEmpty ? nil : $0 } }

    private var isHelperReportingIn: Bool { text("prompt")?.hasPrefix("<task-notification>") == true }

    private func happening(for provider: Provider) -> Happening? {
        switch name {
        case "SessionStart":
            let isMidTask = text("source") == "compact"
            return isMidTask ? nil : .arrived
        case "SubagentStart": return .arrived
        case "UserPromptSubmit": return isHelperReportingIn ? .resumedTask : .gotNewTask
        case "PermissionReplied": return .resumedTask
        case "PreToolUse": return .startedTool(tool)
        case "PostToolUse": return hasCodexCommandFailed(provider) ? failure : .finishedTool(tool)
        case "PostToolUseFailure":
            let wasInterrupted = fields["is_interrupt"] as? Bool == true
            return wasInterrupted ? .finishedTurn : failure
        case "PermissionRequest": return .neededYou(tool.subject)
        case "Stop", "Interrupt": return .finishedTurn
        case "StopFailure": return .brokeDown(text("error") ?? "connection trouble")
        case "SubagentStop": return .reportedBack
        case "SessionEnd": return .left
        default: return nil
        }
    }

    private var tool: ToolUse {
        ToolUse(toolName: text("tool_name") ?? "tool", input: fields["tool_input"] as? [String: Any] ?? [:])
    }

    /// A search that finds nothing or a question you decline also "fails", but neither is a bug.
    private var failure: Happening {
        switch tool.kind {
        case .coding, .running: return .failedTool(tool)
        case .researching, .discussing, .askingYou: return .finishedTool(tool)
        }
    }

    private func hasCodexCommandFailed(_ provider: Provider) -> Bool {
        guard provider == .codex, let transcript = text("transcript_path"), let call = text("tool_use_id") else { return false }
        let exitCode = CodexTranscript(path: transcript).exitCode(ofCall: call)
        return exitCode != nil && exitCode != 0
    }

    private func text(_ field: String) -> String? { fields[field] as? String }
}
