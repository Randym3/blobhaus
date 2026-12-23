import BlobhausCore
import BlobhausMemory
import Foundation

/// Stands between the agents' hooks and the memory: listens to what is said, and answers with what is known.
public struct MemoryKeeper {
    private let store: MemoryStore

    public init(store: MemoryStore) {
        self.store = store
    }

    /// Returns what to print for the agent. Codex accepts only JSON, so "nothing to say" is an empty object.
    public func answer(_ payload: Data, from provider: Provider) throws -> String {
        guard let report = HookReport(payload), let context = try context(for: report, from: provider) else { return "{}" }
        let answer = ["hookSpecificOutput": ["hookEventName": report.name, "additionalContext": context]]
        return String(decoding: try JSONSerialization.data(withJSONObject: answer), as: UTF8.self)
    }

    /// Helpers are left out. Whoever sent them tells them what they need, and sums up what they found.
    private func context(for report: HookReport, from provider: Provider) throws -> String? {
        guard !report.isFromHelper, let folder = report.folder else { return nil }
        let conversation = Conversation(
            session: "\(provider.rawValue) \(report.session)", project: ProjectFolder.root(of: folder), agent: provider.displayName
        )
        switch report.name {
        case "SessionStart":
            return try store.brief(for: conversation)
        case "UserPromptSubmit":
            guard let request = report.request else { return nil }
            let reminder = try store.reminder(about: request, in: conversation)
            try store.hear(request: request, in: conversation)
            return reminder
        case "Stop":
            if let reply = report.reply { try store.hear(reply: reply, in: conversation) }
            return nil
        default:
            return nil
        }
    }
}
