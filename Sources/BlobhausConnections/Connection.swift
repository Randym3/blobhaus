import BlobhausCore
import Foundation

public enum ConnectionError: LocalizedError {
    case unreadableSettings(URL)

    public var errorDescription: String? {
        switch self {
        case .unreadableSettings(let file):
            return "\(file.path) isn't plain JSON, so Blobhaus left it alone. Fix the file, then connect again."
        }
    }
}

/// Asks a provider's own command line tool to report to Blobhaus. Sign-in stays with that tool.
public struct Connection: Sendable {
    public let provider: Provider
    private let home: URL

    public init(provider: Provider, house: House) {
        self.provider = provider
        home = house.home
    }

    public var isOn: Bool {
        switch provider {
        case .claude, .codex: return (try? hooks.areInstalled()) ?? false
        case .openCode: return FileManager.default.fileExists(atPath: openCodePlugin.path)
        }
    }

    /// Safe to repeat. An older plugin is replaced by the current one.
    public func turnOn() throws {
        switch provider {
        case .claude, .codex:
            try hooks.install()
        case .openCode:
            try FileManager.default.createDirectory(at: openCodePlugin.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(OpenCodePlugin.source.utf8).write(to: openCodePlugin, options: .atomic)
        }
    }

    public func turnOff() throws {
        switch provider {
        case .claude, .codex: try hooks.uninstall()
        case .openCode: if isOn { try FileManager.default.removeItem(at: openCodePlugin) }
        }
    }

    private var openCodePlugin: URL { home.appendingPathComponent(".config/opencode/plugins/blobhaus.js") }

    /// Older Claude Code versions ignore the whole settings file when it names an event they don't know.
    /// These are all known to 2.1.50, so newer events such as "Interrupt" stay out.
    private var hooks: HookFile {
        let shared = ["SessionStart", "SessionEnd", "UserPromptSubmit", "PreToolUse", "PostToolUse", "PermissionRequest", "Stop", "SubagentStart", "SubagentStop"]
        if provider == .codex {
            return HookFile(file: home.appendingPathComponent(".codex/hooks.json"), provider: provider, events: shared + ["Interrupt"])
        }
        return HookFile(file: home.appendingPathComponent(".claude/settings.json"), provider: provider, events: shared + ["PostToolUseFailure"])
    }
}
