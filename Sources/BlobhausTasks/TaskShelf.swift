import Foundation

/// Tasks on disk. Each has a folder with its story in task.json, next to the agent's copy of the project.
struct TaskShelf: Sendable {
    let folder: URL

    func place(of task: AgentTask) -> URL { folder.appendingPathComponent(task.id.uuidString) }

    func save(_ task: AgentTask) throws {
        let ownerOnly: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        try FileManager.default.createDirectory(at: place(of: task), withIntermediateDirectories: true, attributes: ownerOnly)
        try JSONEncoder().encode(task).write(to: story(in: place(of: task)), options: .atomic)
    }

    func remove(_ task: AgentTask) throws { try FileManager.default.removeItem(at: place(of: task)) }

    /// Oldest first. A folder without a readable story is left alone, since it may hold someone's work.
    func load() -> [AgentTask] {
        let places = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.creationDateKey])) ?? []
        func age(_ place: URL) -> Date { (try? place.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? .distantPast }
        return places.sorted { age($0) < age($1) }.compactMap { place in
            guard let story = try? Data(contentsOf: story(in: place)),
                  var task = try? JSONDecoder().decode(AgentTask.self, from: story)
            else { return nil }
            if task.isBusy {
                task.stage = .waiting
                task.problem = "Blobhaus was closed before this was done. Write to the agent to go on."
            }
            return task
        }
    }

    private func story(in place: URL) -> URL { place.appendingPathComponent("task.json") }
}
