import BlobhausConnections
import BlobhausCore
import Foundation

/// Hands tasks to agents and keeps track of them until the person has kept or thrown away the result.
@MainActor
public final class TaskDesk {
    /// Newest last.
    public internal(set) var tasks: [AgentTask]
    /// Called after every change to `tasks`.
    public var onChange: () -> Void = {}
    /// Tells the room about things that the agents' hooks don't know.
    public var announce: (AgentEvent) -> Void = { _ in }

    private let shelf: TaskShelf
    private let shell: AgentShell
    private var runs: [UUID: AgentRun] = [:]
    /// What is going on for each busy task.
    private var turns: [UUID: Task<Void, Never>] = [:]
    /// Tasks the person has stopped while they were running or about to.
    private var stopped: Set<UUID> = []

    public convenience init(house: House) { self.init(house: house, shell: .personal) }

    init(house: House, shell: AgentShell) {
        self.shell = shell
        shelf = TaskShelf(folder: house.tasks)
        tasks = shelf.load()
    }

    public subscript(id: UUID) -> AgentTask? { tasks.first { $0.id == id } }

    /// The tool with the least to do. When it's a tie, the first one wins.
    public func leastBusy(among providers: [Provider]) -> Provider? {
        func load(_ provider: Provider) -> Int { tasks.filter { $0.provider == provider && $0.isBusy }.count }
        return providers.min { load($0) < load($1) }
    }

    // MARK: What the person can do

    @discardableResult
    public func give(_ words: String, to provider: Provider, in folder: URL, mayDownload: Bool) -> UUID {
        let task = AgentTask(provider: provider, folder: folder, words: words, mayDownload: mayDownload)
        tasks.append(task)
        work(on: task.id)
        return task.id
    }

    public func reply(_ words: String, to id: UUID) {
        guard self[id]?.stage == .waiting else { return }
        change(id) { $0.messages.append(.init(.person, words)) }
        work(on: id)
    }

    /// The agent's work so far stays, and the person can look at it or write again.
    public func stop(_ id: UUID) {
        guard let stage = self[id]?.stage, stage == .preparing || stage == .working else { return }
        stopped.insert(id)
        runs[id]?.stop()
    }

    /// For when the app quits.
    public func stopEverything() {
        for run in runs.values { run.stop() }
    }

    public func keep(_ id: UUID) async {
        guard let task = self[id], task.stage == .waiting, let start = task.start, let end = task.end else { return }
        change(id) { $0.stage = .keeping; $0.problem = nil; $0.conflicts = [] }
        await attempt(id) { copy in
            let merge = try copy.keep(from: start, to: end)
            if merge == .done { copy.removeCopy() }
            return merge
        } then: { task, merge in
            switch merge {
            case .done:
                task.stage = .kept
            case .conflict(let files):
                task.stage = .waiting
                task.conflicts = files
            }
        }
        if self[id]?.stage == .kept { tell(id, .left) }
    }

    /// Takes kept changes out of the project again. The task ends there, because the agent's copy is gone.
    public func undo(_ id: UUID) async {
        guard self[id]?.stage == .kept else { return }
        change(id) { $0.stage = .keeping; $0.problem = nil }
        var isUndone = false
        await attempt(id, stageAfterFailure: .kept) { try $0.undo() } then: { task, _ in
            task.stage = .kept
            isUndone = true
        }
        if isUndone { remove(id) }
    }

    /// Shows the agent what changed in the project meanwhile, and asks it to make both fit.
    public func askToMerge(_ id: UUID) async {
        guard let task = self[id], task.stage == .waiting, !task.conflicts.isEmpty, let start = task.start, let end = task.end else { return }
        let files = task.conflicts.joined(separator: ", ")
        change(id) { $0.stage = .preparing; $0.problem = nil }
        var isMerged = false
        await attempt(id) { try $0.catchUp(from: start, to: end) } then: { task, newStart in
            task.start = newStart
            task.end = nil
            task.conflicts = []
            task.stage = .waiting
            isMerged = true
        }
        // A team has no agent of its own to ask. The chat's lead sends one.
        if isMerged, task.role != .team {
            reply("I changed the project while you were working, and both of us changed \(files). Your copy now has my changes too. Resolve the conflict marks in those files so that both changes work together.", to: id)
        }
    }

    /// Throws away the agent's copy and everything in it. For a kept task, only the entry in the list and the way back.
    public func remove(_ id: UUID) {
        guard let task = self[id], !task.isBusy else { return }
        for piece in pieces(ofTeam: id) { remove(piece.id) }
        do { try shelf.remove(task) } catch {
            // The list should not show a task that is half deleted.
            guard !FileManager.default.fileExists(atPath: shelf.place(of: task).appendingPathComponent("task.json").path) else {
                change(id) { $0.problem = "This task couldn't be deleted. \(error.localizedDescription)" }
                return
            }
        }
        tell(id, .left)
        tasks.removeAll { $0.id == id }
        onChange()
    }

    public func patch(of path: String, in id: UUID) async throws -> Patch {
        guard let task = self[id], let copy = copy(for: task), let start = task.start, let end = task.end else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try await Task.detached { try copy.patch(of: path, from: start, to: end) }.value
    }

    // MARK: Agents at work

    /// Agents without a terminal say goodbye after every turn, but their blob should stay until the person
    /// has looked at the work. Returns nil for such events.
    public func screen(_ event: AgentEvent) -> AgentEvent? {
        guard tasks.contains(where: { $0.agent == event.agent && $0.stage != .kept }) else { return event }
        switch event.happening {
        case .left, .finishedTurn: return nil
        default: return event
        }
    }

    /// Returns when the agent has finished its turn.
    func finishTurn(of id: UUID) async { await turns[id]?.value }

    func work(on id: UUID) {
        change(id) {
            $0.stage = $0.start == nil ? .preparing : .working
            $0.problem = nil
            $0.conflicts = []
        }
        turns[id] = Task {
            await prepareIfNeeded(id)
            if stopped.contains(id) {
                // Stopped before the agent even started.
                change(id) { $0.stage = .waiting; $0.problem = "Stopped." }
            } else if self[id]?.stage == .working {
                await run(id)
            }
            stopped.remove(id)
            turns[id] = nil
            guard let task = self[id] else { return }
            // Pieces go to the team, not to the person.
            if case .piece = task.role { tell(id, .finishedTurn) } else { tell(id, .neededYou(task.summary)) }
        }
    }

    func prepareIfNeeded(_ id: UUID) async {
        guard self[id]?.start == nil else { return }
        guard let task = self[id] else { return }
        let place = shelf.place(of: task)
        do {
            let (project, start) = try await Task.detached {
                let project = try Project(folder: task.folder)
                return (project, try WorkingCopy(folder: place, project: project).prepare())
            }.value
            change(id) {
                $0.project = project
                $0.start = start
                $0.stage = .working
            }
        } catch {
            change(id) { $0.stage = .waiting; $0.problem = error.localizedDescription }
        }
        if stopped.contains(id) { change(id) { $0.stage = .waiting; $0.problem = "Stopped." } }
    }

    private func run(_ id: UUID) async {
        guard let task = self[id], let copy = copy(for: task), let start = task.start else { return }
        let knownSession = task.session
        // A conversation that never got going has to hear everything from the beginning.
        let asked = task.messages.filter { $0.author == .person }.map(\.text)
        let words = knownSession == nil ? asked.joined(separator: "\n\n") : asked.last ?? ""
        let answersBefore = task.messages.count

        var problem: String?
        do {
            let assignment = Assignment(
                provider: task.provider, model: task.model, words: words,
                folder: copy.desk,
                conversation: knownSession.map { .resumed($0) } ?? .new, mayDownload: task.mayDownload
            )
            let run = try AgentRun(assignment, papers: copy.folder, shell: shell)
            runs[id] = run
            if knownSession != nil { tell(id, .gotNewTask) }
            problem = await run.follow { [weak self] news in await self?.hear(news, about: id) }
        } catch {
            problem = error.localizedDescription
        }
        runs[id] = nil

        if stopped.contains(id) { problem = "Stopped." }
        let isSpeechless = self[id]?.messages.count == answersBefore
        await attempt(id) { copy in
            let end = try copy.snapshotOfCopy(after: start)
            return (end, try copy.changes(from: start, to: end))
        } then: { task, work in
            (task.end, task.changes) = work
            task.stage = .waiting
            task.problem = problem
            if problem != nil && isSpeechless && work.1.isEmpty { task.session = knownSession }
        }
    }

    private func hear(_ news: AgentNews, about id: UUID) {
        switch news {
        case .joined(let session):
            guard self[id]?.session != session else { return }
            change(id) { $0.session = session }
            tell(id, .gotNewTask)
        case .said(let words):
            change(id) { $0.messages.append(.init(.agent, words)) }
        case .failed:
            break
        }
    }

    // MARK: Helpers

    func copy(for task: AgentTask) -> WorkingCopy? {
        task.project.map { WorkingCopy(folder: shelf.place(of: task), project: $0) }
    }

    /// Does slow work on the copy away from the window, then records the result or what went wrong.
    func attempt<Result: Sendable>(
        _ id: UUID, stageAfterFailure: AgentTask.Stage = .waiting,
        _ work: @escaping @Sendable (WorkingCopy) throws -> Result,
        then record: (inout AgentTask, Result) -> Void
    ) async {
        guard let task = self[id], let copy = copy(for: task) else { return }
        do {
            let result = try await Task.detached { try work(copy) }.value
            change(id) { record(&$0, result) }
        } catch {
            change(id) {
                $0.stage = stageAfterFailure
                $0.problem = error.localizedDescription
            }
        }
    }

    func change(_ id: UUID, _ update: (inout AgentTask) -> Void) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        update(&tasks[index])
        do { try shelf.save(tasks[index]) } catch {
            tasks[index].problem = "This task couldn't be saved. \(error.localizedDescription)"
        }
        onChange()
    }

    private func tell(_ id: UUID, _ happening: Happening) {
        guard let task = self[id], let agent = task.agent else { return }
        announce(AgentEvent(agent: agent, project: task.folder.lastPathComponent, happening: happening))
    }
}
