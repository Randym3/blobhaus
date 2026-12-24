import BlobhausConnections
import BlobhausCore
import BlobhausMemory
import BlobhausTasks
import Foundation

/// Who may do what in the chat. The person can change this between messages.
public struct ChatOptions: Sendable {
    public var lead: Provider
    /// The tools that may get pieces of work.
    public var helpers: [Provider]
    public var menu: ModelMenu
    public var mayDownload: Bool

    public init(lead: Provider, helpers: [Provider], menu: ModelMenu = .usual, mayDownload: Bool = false) {
        self.lead = lead
        self.helpers = helpers
        self.menu = menu
        self.mayDownload = mayDownload
    }
}

/// Runs the chats: hears the person, asks the lead, and hands its orders to the crew until the request is done.
@MainActor
public final class ChatDesk {
    public private(set) var chats: [Chat]
    /// Called after every change to `chats`.
    public var onChange: () -> Void = {}
    /// Called when a request is done and the person should look.
    public var onDone: () -> Void = {}
    /// Nil while the person has the memory turned off.
    public var memory: ChatMemory?

    private let shelf: ChatShelf
    private let desk: TaskDesk
    private let shell: AgentShell
    /// What is going on in each busy chat.
    private var requests: [UUID: Request] = [:]

    /// Rounds of asking the lead for one request. Enough for work, a review, and two rounds of fixes.
    private static let mostRounds = 8
    private static let mostLookUps = 3

    public convenience init(house: House, desk: TaskDesk) { self.init(house: house, desk: desk, shell: .personal) }

    init(house: House, desk: TaskDesk, shell: AgentShell) {
        self.desk = desk
        self.shell = shell
        shelf = ChatShelf(folder: house.chats)
        chats = shelf.load()
        // Work that was cut off when the app closed still has something to show.
        Task {
            for team in chats.compactMap(\.team) where desk.wasCutOff(team) { await desk.closeTeam(team) }
        }
    }

    /// One request while it is being worked on.
    private final class Request {
        let options: ChatOptions
        var work: Task<Void, Never>?
        var lead: AgentRun?
        var isStopped = false
        /// The person wrote something the lead hasn't seen.
        var hasNews = true
        /// Names of all pieces so far.
        var names: Set<String> = []

        init(_ options: ChatOptions) { self.options = options }
    }

    public func chat(about folder: URL) -> Chat? { chats.first { $0.folder.standardizedFileURL == folder.standardizedFileURL } }
    public func isBusy(_ id: UUID) -> Bool { requests[id] != nil }

    // MARK: What the person can do

    /// A message during the work is heard too. The lead sees it in its next turn.
    public func send(_ words: String, about folder: URL, _ options: ChatOptions) {
        let id = chat(about: folder)?.id ?? open(folder)
        change(id) { $0.messages.append(.init(.person, words)) }
        if let request = requests[id] {
            request.hasNews = true
            return
        }
        start(id, words, options)
    }

    private func start(_ id: UUID, _ words: String, _ options: ChatOptions) {
        let request = Request(options)
        requests[id] = request
        request.work = Task { await self.work(on: id, words, request) }
        onChange()
    }

    public func stop(_ id: UUID) {
        guard let request = requests[id] else { return }
        request.isStopped = true
        request.lead?.stop()
        if let team = self[id]?.team { for piece in desk.pieces(ofTeam: team) { desk.stop(piece.id) } }
    }

    /// Both the person and the team changed the same lines. The lead gets the job to make both fit.
    public func combine(_ id: UUID, _ options: ChatOptions) async {
        guard !isBusy(id), let chat = self[id], let team = chat.team, let files = desk[team]?.conflicts, !files.isEmpty else { return }
        await desk.askToMerge(team)
        guard desk[team]?.conflicts.isEmpty == true else { return }
        send("I changed the project while you were working, and we both changed \(files.joined(separator: ", ")). "
            + "Your team's copy now has my changes too. Resolve the conflict marks in those files so that both changes work together.", about: chat.folder, options)
    }

    /// Deletes the talk, but not the memory of it.
    public func clear(_ id: UUID) {
        guard !isBusy(id) else { return }
        change(id) { $0.messages = [] }
    }

    /// For when the app quits.
    public func stopEverything() { for id in requests.keys { stop(id) } }

    func finish(_ id: UUID) async { await requests[id]?.work?.value }

    // MARK: A request from start to end

    private func work(on id: UUID, _ words: String, _ request: Request) async {
        let firstMessage = self[id]?.messages.last?.id
        var lookedUp: [String] = []
        var complaint: String?
        var round = 0
        while request.hasNews, !request.isStopped, round < Self.mostRounds {
            request.hasNews = false
            round += 1
            let isLastRound = round == Self.mostRounds
            let answer = await askLead(id, request, lookedUp: lookedUp, complaint: complaint, isLastRound: isLastRound)
            guard !request.isStopped else { break }
            guard case .success(let said) = answer else {
                if case .failure(let trouble) = answer { say(trouble.reason, in: id) }
                break
            }

            var reply = LeadReply(said, helpers: request.options.helpers, menu: request.options.menu, taken: request.names)
            if isLastRound { (reply.pieces, reply.questions, reply.problem) = ([], [], nil) }
            if let problem = reply.problem {
                // One more try. After that the person sees what the lead wrote.
                if complaint == nil { complaint = problem; request.hasNews = true; continue }
                say("The lead's orders couldn't be followed: \(problem)", in: id)
            }
            complaint = nil
            if let memory, !reply.questions.isEmpty, reply.pieces.isEmpty, lookedUp.count < Self.mostLookUps {
                lookedUp.append(await memory.lookUp(reply.questions, project: project(of: id)))
                request.hasNews = true
                continue
            }
            guard !reply.text.isEmpty || !reply.pieces.isEmpty else {
                // It wanted to look things up again and again, or said nothing at all.
                complaint = "There was no message for the person in it. Write one now, without looking anything up."
                if isLastRound { say("\(request.options.lead.displayName) gave no answer.", in: id) } else { request.hasNews = true }
                continue
            }
            let message = Chat.Message(.lead(request.options.lead), reply.text, pieces: reply.pieces)
            change(id) { $0.messages.append(message) }
            if !reply.pieces.isEmpty {
                request.names.formUnion(reply.pieces.map(\.name))
                await handOut(message.id, in: id, words, request)
                request.hasNews = true
            }
        }
        await close(id, request, since: firstMessage)
    }

    private struct Trouble: Error { let reason: String }

    private func askLead(
        _ id: UUID, _ request: Request, lookedUp: [String], complaint: String?, isLastRound: Bool
    ) async -> Result<String, Trouble> {
        guard let chat = self[id] else { return .failure(Trouble(reason: "The chat is gone.")) }
        var briefing = Briefing(chat: chat, helpers: request.options.helpers, menu: request.options.menu)
        (briefing.lookedUp, briefing.complaint, briefing.isLastRound) = (lookedUp, complaint, isLastRound)
        if let memory {
            briefing.remembers = true
            // "Yes, do that" says little, so the request before it helps to find what fits.
            let about = chat.requests.prefix(2).joined(separator: "\n")
            briefing.notes = await memory.notes(about: about, project: project(of: id), heard: Set(chat.requests.prefix(20)))
        }
        let team = await showTeam(of: chat)
        if let team { briefing.changedFiles = desk[team]?.changes.map(\.path) ?? [] }
        guard !request.isStopped else { return .failure(Trouble(reason: "Stopped.")) }

        let assignment = Assignment(
            provider: request.options.lead, role: .lead, words: briefing.text, folder: team.flatMap(desk.desk(ofTeam:)) ?? chat.folder
        )
        let saying = LastWords()
        do {
            try FileManager.default.createDirectory(at: shelf.place(of: chat), withIntermediateDirectories: true)
            let run = try AgentRun(assignment, papers: shelf.place(of: chat), shell: shell)
            request.lead = run
            let problem = await run.follow { news in if case .said(let words) = news { await saying.set(words) } }
            request.lead = nil
            if let problem { return .failure(Trouble(reason: problem)) }
        } catch {
            return .failure(Trouble(reason: error.localizedDescription))
        }
        guard let words = await saying.words else { return .failure(Trouble(reason: "\(request.options.lead.displayName) gave no answer.")) }
        return .success(words)
    }

    /// Agents may think aloud on the way. Their last message is the answer.
    private actor LastWords {
        private(set) var words: String?
        func set(_ words: String) { self.words = words }
    }

    /// Counts the changes so far. Nil when there are none that the person hasn't kept or thrown away.
    private func showTeam(of chat: Chat) async -> UUID? {
        guard let team = chat.team, let stage = desk[team]?.stage, stage == .working || stage == .waiting else { return nil }
        // Conflict marks came in from the project, and the work so far has been counted with them.
        await desk.closeTeam(team)
        return team
    }

    private func close(_ id: UUID, _ request: Request, since firstMessage: UUID?) async {
        if let team = self[id]?.team, let stage = desk[team]?.stage, stage == .working || stage == .waiting {
            await desk.closeTeam(team)
            // An answer without any changes leaves nothing to review.
            if desk[team]?.changes.isEmpty == true, desk[team]?.conflicts.isEmpty == true {
                desk.remove(team)
                change(id) { $0.team = nil }
            }
        }
        if request.isStopped { say("Stopped.", in: id) }
        await remember(id, since: firstMessage)
        requests[id] = nil
        if request.hasNews, !request.isStopped, let words = self[id]?.requests.first {
            // The person wrote while this was being wrapped up.
            start(id, words, request.options)
        } else {
            onChange()
            if !request.isStopped { onDone() }
        }
    }

    /// Saves the request with everything that came of it.
    private func remember(_ id: UUID, since firstMessage: UUID?) async {
        guard let memory, let chat = self[id], let first = chat.messages.firstIndex(where: { $0.id == firstMessage }) else { return }
        let messages = chat.messages[first...]
        let asked = messages.filter { $0.author == .person }.map(\.text).joined(separator: "\n\n")
        var lead: Provider?
        let answered = messages.compactMap { message -> String? in
            guard case .lead(let provider) = message.author else { return nil }
            lead = provider
            return ([message.text] + message.pieces.map(Briefing.outcome(of:))).joined(separator: "\n")
        }.joined(separator: "\n\n")
        guard let lead, !answered.isEmpty else { return }
        do {
            try await memory.save(request: asked, reply: answered, lead: lead.displayName, project: project(of: id))
            Task { await memory.learn() }
        } catch {
            say("This talk couldn't be saved to the memory. \(error.localizedDescription)", in: id)
        }
    }

    // MARK: Handing out work

    private func handOut(_ message: UUID, in id: UUID, _ words: String, _ request: Request) async {
        guard let team = await team(for: id, words, request) else { return failAll(message, in: id) }
        let shift = Shift(desk: desk, team: team, options: request.options) { request.isStopped } tell: { [weak self] piece in
            self?.change(id) { chat in
                guard let place = chat.messages.firstIndex(where: { $0.id == message }),
                      let number = chat.messages[place].pieces.firstIndex(where: { $0.name == piece.name })
                else { return }
                chat.messages[place].pieces[number] = piece
            }
        }
        let pieces = self[id]?.messages.first { $0.id == message }?.pieces ?? []
        await shift.work(on: pieces)
    }

    /// Goes on with work that the person hasn't kept yet, or starts a new copy of the project.
    private func team(for id: UUID, _ words: String, _ request: Request) async -> UUID? {
        guard let chat = self[id] else { return nil }
        if let team = chat.team, desk.reopenTeam(team) { return team }
        let team = await desk.openTeam(words, lead: request.options.lead, in: chat.folder, mayDownload: request.options.mayDownload)
        if desk[team]?.stage != .working {
            say(desk[team]?.problem ?? "The project couldn't be copied.", in: id)
            desk.remove(team)
            return nil
        }
        // Its changes are in the project or thrown away. Only the way back is lost.
        if let old = chat.team { desk.remove(old) }
        change(id) { $0.team = team }
        return team
    }

    private func failAll(_ message: UUID, in id: UUID) {
        requests[id]?.isStopped = true
        change(id) { chat in
            guard let place = chat.messages.firstIndex(where: { $0.id == message }) else { return }
            for number in chat.messages[place].pieces.indices { chat.messages[place].pieces[number].state = .failed("Not started.") }
        }
    }

    // MARK: Helpers

    private subscript(id: UUID) -> Chat? { chats.first { $0.id == id } }

    /// The name under which the memory knows the project.
    private func project(of id: UUID) -> String { self[id].map { ProjectFolder.root(of: $0.folder) } ?? "" }

    private func open(_ folder: URL) -> UUID {
        let chat = Chat(folder: folder)
        chats.append(chat)
        return chat.id
    }

    private func say(_ words: String, in id: UUID) { change(id) { $0.messages.append(.init(.app, words)) } }

    private func change(_ id: UUID, _ update: (inout Chat) -> Void) {
        guard let index = chats.firstIndex(where: { $0.id == id }) else { return }
        update(&chats[index])
        // The talk goes on in the window even if the disk is full.
        try? shelf.save(chats[index])
        onChange()
    }
}
