import BlobhausCore
import Foundation

/// Where agents leave their reports. Each report is its own file, so agents never write over each other.
public struct Mailbox: Sendable {
    private let folder: URL

    public init(house: House) {
        folder = house.mailbox
    }

    /// Reports from before the app opened describe agents that may be long gone.
    public func throwAwayOldMail() {
        for letter in letters() { try? FileManager.default.removeItem(at: letter) }
    }

    public func collect() -> [AgentEvent] {
        letters().filter { $0.pathExtension == "json" }.compactMap { letter in
            defer { try? FileManager.default.removeItem(at: letter) }
            guard let provider = Provider(rawValue: String(letter.lastPathComponent.prefix { $0 != "." })),
                  let contents = try? Data(contentsOf: letter),
                  let report = HookReport(contents)
            else { return nil }
            return report.event(from: provider)
        }
    }

    private func letters() -> [URL] {
        func writtenAt(_ letter: URL) -> Date {
            let values = try? letter.resourceValues(forKeys: [.contentModificationDateKey])
            return values?.contentModificationDate ?? .distantPast
        }
        let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey])
        return (files ?? [])
            .map { (file: $0, time: writtenAt($0)) }
            .sorted { $0.time < $1.time }
            .map(\.file)
    }
}
