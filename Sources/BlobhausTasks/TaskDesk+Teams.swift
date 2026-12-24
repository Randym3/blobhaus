import BlobhausCore
import Foundation

/// Several agents on one request. The team has a copy of the project, and every piece works in a copy of that copy.
/// Finished pieces are kept in the team's copy, so a later piece starts with them, and the person reviews everything at once.
extension TaskDesk {
    /// Returns when the team's copy is ready, or has a problem.
    public func openTeam(_ words: String, lead: Provider, in folder: URL, mayDownload: Bool) async -> UUID {
        let team = AgentTask(provider: lead, role: .team, folder: folder, words: words, mayDownload: mayDownload)
        tasks.append(team)
        change(team.id) { _ in }
        await prepareIfNeeded(team.id)
        return team.id
    }

    /// More work on a team whose result the person hasn't kept yet. False if there is no such team.
    public func reopenTeam(_ id: UUID) -> Bool {
        guard let team = self[id], team.stage == .waiting, team.start != nil else { return false }
        change(id) { $0.stage = .working; $0.problem = nil; $0.conflicts = []; $0.end = nil }
        return true
    }

    /// The app was closed before the work could be counted.
    public func wasCutOff(_ id: UUID) -> Bool { self[id].map { $0.stage == .waiting && $0.start != nil && $0.end == nil } ?? false }

    /// Shows the person what the team has done so far.
    public func closeTeam(_ id: UUID) async {
        guard let team = self[id], team.stage == .working || team.stage == .waiting, let start = team.start else { return }
        // Nobody can keep the changes while they are being counted.
        change(id) { $0.stage = .working }
        await attempt(id) { copy in
            let end = try copy.snapshotOfCopy(after: start)
            return (end, try copy.changes(from: start, to: end))
        } then: { team, work in
            (team.end, team.changes) = work
            team.stage = .waiting
            team.problem = nil
        }
    }

    /// Where the team's copy of the chosen folder is.
    public func desk(ofTeam id: UUID) -> URL? { self[id].flatMap(copy(for:))?.desk }

    public func pieces(ofTeam id: UUID) -> [AgentTask] { tasks.filter { $0.role == .piece(team: id) } }

    /// Returns when the piece has its own copy and the agent is starting. Nothing else may change the team's copy until then.
    public func startPiece(_ words: String, for provider: Provider, model: String?, team id: UUID) async -> UUID? {
        guard let team = self[id], let folder = desk(ofTeam: id) else { return nil }
        let piece = AgentTask(
            provider: provider, model: model, role: .piece(team: id), folder: folder, words: words, mayDownload: team.mayDownload
        )
        tasks.append(piece)
        change(piece.id) { _ in }
        await prepareIfNeeded(piece.id)
        if self[piece.id]?.stage == .working { work(on: piece.id) }
        return piece.id
    }

    /// Returns when the agent has finished.
    public func finishPiece(_ id: UUID) async -> AgentTask? {
        await finishTurn(of: id)
        return self[id]
    }

    /// Puts a finished piece into the team's copy. Returns the files that another piece changed in the same places.
    public func collect(_ id: UUID) async -> [String] {
        await keep(id)
        return self[id]?.conflicts ?? []
    }

    /// Brings the team's newer state into the piece and asks its agent to make both fit. Returns when it is ready to run.
    public func sendBackToMerge(_ id: UUID) async { await askToMerge(id) }
}
