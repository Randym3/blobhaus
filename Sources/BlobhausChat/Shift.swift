import BlobhausConnections
import BlobhausCore
import BlobhausTasks
import Foundation

/// Gets the pieces of one plan done: in the right order, a few at a time, and with someone else if a tool fails.
@MainActor
final class Shift {
    private let desk: TaskDesk
    private let team: UUID
    private let options: ChatOptions
    private let isStopped: () -> Bool
    private let tell: (Piece) -> Void

    /// More would mostly wait for each other, and drain a subscription in minutes.
    private let places = Turnstile(places: 3)
    /// The team's copy must hold still while a piece copies it or adds to it.
    private let copy = Turnstile(places: 1)

    private static let mostMerges = 2

    /// `tell` hears about every change to a piece.
    init(desk: TaskDesk, team: UUID, options: ChatOptions, isStopped: @escaping () -> Bool, tell: @escaping (Piece) -> Void) {
        self.desk = desk
        self.team = team
        self.options = options
        self.isStopped = isStopped
        self.tell = tell
    }

    /// Returns when all pieces are over. Earlier pieces never depend on later ones.
    func work(on pieces: [Piece]) async {
        var jobs: [String: Task<Bool, Never>] = [:]
        for piece in pieces {
            let foundations = piece.after.compactMap { name in jobs[name].map { (name, $0) } }
            jobs[piece.name] = Task {
                for (name, job) in foundations where await !job.value {
                    return end(piece, .failed("Not started, because \"\(name)\" failed."))
                }
                return await places.pass { await work(on: piece) }
            }
        }
        for job in jobs.values { _ = await job.value }
    }

    /// True when the piece is done and its changes are in the team's copy.
    private func work(on piece: Piece) async -> Bool {
        var piece = piece
        var problem = "Stopped."
        for (provider, model) in candidates(for: piece) where !isStopped() {
            (piece.provider, piece.model, piece.state) = (provider, model, .working)
            tell(piece)
            let started = await copy.pass { await desk.startPiece(piece.words + Self.closingWords, for: provider, model: model, team: team) }
            guard let task = started else { return end(piece, .failed("The team's copy is gone.")) }
            piece.task = task
            tell(piece)
            if isStopped() { desk.stop(task) }

            let result = await desk.finishPiece(task)
            problem = result?.problem ?? "The task is gone."
            if let result, result.problem == nil || !result.changes.isEmpty { return await collect(piece, result) }
            // Nothing is lost here: a model that the subscription doesn't have, a used-up limit, or a missing sign-in.
            desk.remove(task)
            piece.task = nil
        }
        return end(piece, .failed(isStopped() ? "Stopped." : problem))
    }

    private static let closingWords = "\n\nYou work alone and nobody can answer questions. End with a short report: what you changed, how you checked it, and what is left open."

    /// The lead's choice, then the same tool with its usual model, then the other tools.
    private func candidates(for piece: Piece) -> [(Provider, String?)] {
        var list: [(Provider, String?)] = [(piece.provider, piece.model)]
        if piece.model != nil { list.append((piece.provider, nil)) }
        for other in options.helpers where other != piece.provider { list.append((other, options.menu[other, piece.level])) }
        return list
    }

    private func collect(_ piece: Piece, _ result: AgentTask) async -> Bool {
        var piece = piece
        piece.report = result.messages.last { $0.author == .agent }?.text
        piece.files = result.changes.map(\.path)
        guard !result.changes.isEmpty else { return end(piece, .done) }

        var conflicts = await copy.pass { await desk.collect(result.id) }
        for _ in 0..<Self.mostMerges where !conflicts.isEmpty && !isStopped() {
            await copy.pass { await desk.sendBackToMerge(result.id) }
            _ = await desk.finishPiece(result.id)
            conflicts = await copy.pass { await desk.collect(result.id) }
        }
        guard desk[result.id]?.stage == .kept else {
            let reason = conflicts.isEmpty ? desk[result.id]?.problem ?? "The changes couldn't be added." : "It clashes with another piece in \(conflicts.joined(separator: ", "))."
            return end(piece, .failed(reason))
        }
        // What an agent managed before it was cut off is still worth having, and the lead decides how to go on.
        return end(piece, result.problem.map { .failed("Stopped early, but its changes were added. \($0)") } ?? .done)
    }

    private func end(_ piece: Piece, _ state: Piece.State) -> Bool {
        var piece = piece
        piece.state = state
        tell(piece)
        return state == .done
    }
}
