import BlobhausCore
import Foundation

/// A JSON settings file with a "hooks" section, as used by Claude Code and Codex.
/// Everything in it that isn't ours is kept.
struct HookFile {
    let file: URL
    let provider: Provider
    let events: [String]

    private typealias Settings = [String: Any]
    private typealias HookGroups = [String: [[String: Any]]]

    private static let ourScript = ".blobhaus/report.sh"

    func areInstalled() throws -> Bool {
        let groups = try hookGroups(in: load())
        return events.allSatisfy { event in groups[event, default: []].contains(where: isOurs) }
    }

    /// Codex asks the person to trust each new version of a hook, so an installed hook is left untouched.
    func install() throws {
        guard try !areInstalled() else { return }
        try update { groups in
            for event in events { groups[event, default: []].append(ourGroup) }
        }
    }

    func uninstall() throws {
        try update { _ in }
    }

    private func update(_ change: (inout HookGroups) -> Void) throws {
        var settings = try load()
        var groups = try hookGroups(in: settings).mapValues { $0.filter { !isOurs($0) } }.filter { !$0.value.isEmpty }
        change(&groups)
        settings["hooks"] = groups.isEmpty ? nil : groups
        try backUpOnce()
        try save(settings)
    }

    /// Leaves the agent alone if the person has deleted ~/.blobhaus.
    private var ourGroup: [String: Any] {
        let script = "\"$HOME/\(Self.ourScript)\""
        let command = "if [ -x \(script) ]; then \(script) \(provider.rawValue); else echo '{}'; fi"
        return ["hooks": [["type": "command", "command": command, "timeout": 5] as [String: Any]]]
    }

    private func isOurs(_ group: [String: Any]) -> Bool {
        let hooks = group["hooks"] as? [[String: Any]] ?? []
        return hooks.contains { ($0["command"] as? String)?.contains(Self.ourScript) == true }
    }

    private func load() throws -> Settings {
        guard FileManager.default.fileExists(atPath: realFile.path) else { return [:] }
        let contents = try Data(contentsOf: realFile)
        guard !contents.isEmpty else { return [:] }
        guard let settings = try? JSONSerialization.jsonObject(with: contents) as? Settings else {
            throw ConnectionError.unreadableSettings(file)
        }
        return settings
    }

    private func hookGroups(in settings: Settings) throws -> HookGroups {
        guard let hooks = settings["hooks"] else { return [:] }
        guard let groups = hooks as? HookGroups else { throw ConnectionError.unreadableSettings(file) }
        return groups
    }

    private func save(_ settings: Settings) throws {
        let json = try JSONSerialization.data(withJSONObject: settings, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        try FileManager.default.createDirectory(at: realFile.deletingLastPathComponent(), withIntermediateDirectories: true)
        try json.write(to: realFile, options: .atomic)
    }

    private func backUpOnce() throws {
        let backup = file.appendingPathExtension("before-blobhaus")
        guard FileManager.default.fileExists(atPath: realFile.path), !FileManager.default.fileExists(atPath: backup.path) else { return }
        try FileManager.default.copyItem(at: realFile, to: backup)
    }

    /// People often link this file to a dotfiles folder. Saving to the link itself would replace it.
    private var realFile: URL { file.resolvingSymlinksInPath() }
}
