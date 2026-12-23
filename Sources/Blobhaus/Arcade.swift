import AppKit
import BlobhausConnections
import BlobhausCore
import Combine

/// The game's side of the app: the trip that is going on, and what the player owns.
@MainActor
final class Arcade: ObservableObject {
    @Published private(set) var isOutside = false
    @Published private(set) var wallet = Wallet()
    @Published var problem: String?

    private var quest = Quest()
    private var lastTick = Date()
    private let file: URL

    init(house: House) {
        file = house.savedGame
        load()
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.goHome() } }
    }

    func goOutside() {
        guard !isOutside else { return }
        let chosen = UserDefaults.standard.string(forKey: Preference.difficulty).flatMap(Difficulty.init(rawValue:)) ?? .hard
        quest = Quest(gear: wallet.gear, difficulty: chosen, seed: .random(in: 0...UInt64.max))
        lastTick = Date()
        isOutside = true
    }

    func goHome() {
        guard isOutside else { return }
        isOutside = false
        change { $0.bank(quest.finalHaul) }
    }

    func advance(_ controls: Controls, isPaused: Bool) {
        let now = Date()
        if !isPaused { quest.advance(by: now.timeIntervalSince(lastTick), controls: controls) }
        lastTick = now
        if quest.isOver { goHome() }
    }

    func painted(_ lighting: Lighting, notice: String?) -> QuestFrame { quest.painted(lighting, notice: notice) }

    // MARK: Shop

    func buy(_ upgrade: Upgrade) { change { $0.buy(upgrade) } }
    func trade() { change { $0.trade() } }
    func earnFromAd() { change { $0.earnFromAd() } }
    func redeem(_ tier: ModelTier) { change { $0.redeem(tier) } }

    // MARK: Saving

    private func change(_ update: (inout Wallet) -> Void) {
        update(&wallet)
        do { try JSONEncoder().encode(wallet).write(to: file, options: .atomic) } catch {
            problem = "Your game couldn't be saved. \(error.localizedDescription)"
        }
    }

    private func load() {
        guard let saved = try? Data(contentsOf: file) else { return }
        do { wallet = try JSONDecoder().decode(Wallet.self, from: saved) } catch {
            // Kept, so the next save doesn't wipe out something that could still be repaired.
            let spare = file.appendingPathExtension("unreadable")
            try? FileManager.default.removeItem(at: spare)
            try? FileManager.default.moveItem(at: file, to: spare)
            problem = "Your saved game couldn't be read, so you start fresh. The old file is \(spare.path)."
        }
    }
}
