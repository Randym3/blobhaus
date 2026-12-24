import AppKit
import BlobhausConnections
import BlobhausCore
import BlobhausTasks
import Combine

/// The app's side of the tasks: what the window shows of them, and which one is open.
@MainActor
final class TaskBoard: ObservableObject {
    @Published private(set) var tasks: [AgentTask] = []
    @Published private(set) var openTask: UUID?
    @Published private(set) var openFile: String?
    /// The changes in the open file. Nil while they are being read.
    @Published private(set) var patch: Patch?
    @Published var reply = ""
    @Published var isDiscarding = false

    let desk: TaskDesk

    /// `announce` tells the room what happens to a task.
    init(house: House, announce: @escaping (AgentEvent) -> Void) {
        desk = TaskDesk(house: house)
        tasks = desk.tasks
        desk.onChange = { [weak self] in self?.refresh() }
        desk.announce = { event in
            announce(event)
            // Bounces the Dock icon once, and only if another app is in front.
            if case .neededYou = event.happening { NSApplication.shared.requestUserAttention(.informationalRequest) }
        }
    }

    var current: AgentTask? { openTask.flatMap { id in tasks.first { $0.id == id } } }

    func screen(_ event: AgentEvent) -> AgentEvent? { desk.screen(event) }
    func stopEverything() { desk.stopEverything() }

    /// Prefers tools with a sandbox, then the one with the least to do.
    func pick(from connected: Set<Provider>) -> Provider? {
        let choices = Provider.allCases.filter(connected.contains)
        return desk.leastBusy(among: choices.filter(\.hasSandbox)) ?? choices.first
    }

    func give(_ words: String, to provider: Provider, in folder: URL, mayDownload: Bool) {
        open(desk.give(words, to: provider, in: folder, mayDownload: mayDownload))
    }

    // MARK: The open task

    func open(_ id: UUID?) {
        guard id != openTask else { return }
        openTask = id
        closeFile()
        reply = ""
    }

    func sendReply() {
        let words = reply.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let openTask, !words.isEmpty else { return }
        reply = ""
        closeFile()
        desk.reply(words, to: openTask)
    }

    func stop() { if let openTask { desk.stop(openTask) } }
    func keep() { withOpenTask { await $0.keep($1) } }
    func keep(_ id: UUID) { Task { await desk.keep(id) } }
    func undo() { withOpenTask { await $0.undo($1) } }
    func askToMerge() {
        closeFile()
        withOpenTask { await $0.askToMerge($1) }
    }
    func remove() { if let openTask { desk.remove(openTask) } }

    /// Shows the changes in a file, or hides them if they are already showing.
    func toggle(_ file: FileChange) {
        guard let openTask, openFile != file.path else { return closeFile() }
        openFile = file.path
        patch = nil
        Task {
            let found = try? await desk.patch(of: file.path, in: openTask)
            // The person may have clicked on something else by now.
            if self.openTask == openTask, openFile == file.path { patch = found }
        }
    }

    private func closeFile() {
        openFile = nil
        patch = nil
    }

    private func withOpenTask(_ work: @escaping (TaskDesk, UUID) async -> Void) {
        guard let openTask else { return }
        Task { await work(desk, openTask) }
    }

    private func refresh() {
        tasks = desk.tasks
        if current == nil { open(nil) }
    }
}
