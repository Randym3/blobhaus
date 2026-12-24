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

    /// Which of the two games the current trip is.
    private(set) var mode = GameMode.turns
    private var quest = Quest()
    private var adventure = Adventure()
    private let sounds = SoundBoard()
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
        mode = UserDefaults.standard.string(forKey: Preference.gameMode).flatMap(GameMode.init(rawValue:)) ?? .turns
        switch mode {
        case .turns:
            adventure = Adventure(stories: wallet.stories, settings: wallet.settings, gold: wallet.gold, difficulty: chosen, seed: .random(in: 0...UInt64.max))
            sounds.load()
        case .action: quest = Quest(gear: wallet.gear, difficulty: chosen, seed: .random(in: 0...UInt64.max))
        }
        lastTick = Date()
        isOutside = true
    }

    func goHome() {
        guard isOutside else { return }
        isOutside = false
        sounds.rest()
        switch mode {
        case .turns: saveAdventure()
        case .action: change { $0.bank(quest.finalHaul) }
        }
    }

    func advance(_ controls: Controls, isPaused: Bool) {
        let now = Date()
        let step = now.timeIntervalSince(lastTick)
        lastTick = now
        switch mode {
        case .turns:
            if !isPaused { adventure.advance(by: step, controls: controls) }
            if adventure.needsSaving { saveAdventure() }
            let cues = adventure.takeCues()
            if isPaused { sounds.rest() } else { sounds.play(cues, over: adventure.track, settings: adventure.settings) }
        case .action:
            if !isPaused { quest.advance(by: step, controls: controls) }
            if quest.isOver { goHome() }
        }
    }

    func painted(_ lighting: Lighting, notice: String?) -> PictureFrame {
        mode == .turns ? adventure.painted(lighting, notice: notice) : quest.painted(lighting, notice: notice)
    }

    /// The turn-based game saves after every fight and purchase, so a crash never costs more than one fight.
    private func saveAdventure() {
        change {
            $0.keep(adventure.stories, gold: adventure.gold, defeated: adventure.defeated)
            $0.settings = adventure.settings
        }
        adventure.markSaved()
    }

    /// An agent finished something. The hero hears about it, on the road or at home.
    func deliver(_ letter: Letter) {
        if isOutside, mode == .turns { return adventure.receive(letter) }
        // Nobody writes to somebody who never left.
        guard wallet.stories.journey != nil else { return }
        change { $0.stories.receive(letter) }
    }

    /// What the story has left in the window of the workroom.
    var beacon: Beacon { wallet.stories.journey?.beacon ?? .none }

    // MARK: Shop

    func buy(_ upgrade: Upgrade) { change { $0.buy(upgrade) } }
    func trade() { change { $0.trade() } }
    func earnFromAd() { change { $0.earnFromAd() } }
    func redeem(_ tier: ModelTier) { change { $0.redeem(tier) } }

    // MARK: Saving

    private func change(_ update: (inout Wallet) -> Void) {
        update(&wallet)
        // The shop can be open while the turn-based game is on.
        adventure.gold = wallet.gold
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
