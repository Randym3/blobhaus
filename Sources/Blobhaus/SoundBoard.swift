import AVFoundation
import BlobhausCore

/// Plays the sounds and the music of the turn-based game. The files come from Tools/make_sounds.py.
@MainActor
final class SoundBoard {
    private enum Limit {
        /// How often the same sound can overlap itself.
        static let voices = 3
        /// Seconds in which one piece of music gives way to another.
        static let fade = 1.4
        /// Each round of the music is lined up this long before it starts.
        static let ahead = 2.0
    }

    /// One piece of music. Every round is a player of its own, because the end of one rings on under the start of the next.
    private struct Tune {
        let track: Track
        /// Seconds from the start of one round to the start of the next.
        let round: Double
        var players: [AVAudioPlayer]
        var nextStart: Double
    }

    private let folder: URL?
    /// Every cue has at least one file. Those that are heard often have more, and take turns.
    private var files: [Cue: [Data]] = [:]
    private var players: [Cue: [AVAudioPlayer]] = [:]
    private var turns: [Cue: Int] = [:]
    private var rounds: [String: Double] = [:]
    private var tune: Tune?
    /// Where each piece was interrupted, so it goes on from there.
    private var places: [Track: Double] = [:]
    private var settings = GameSettings()

    init(folder: URL? = Bundle.main.resourceURL) {
        self.folder = folder
    }

    /// Reads the files, away from the main thread. Until they are there, the game is silent.
    func load() {
        guard files.isEmpty, let folder else { return }
        Task {
            let (files, rounds) = await Task.detached(priority: .userInitiated) { (Self.readSounds(in: folder), Self.readRounds(in: folder)) }.value
            self.files = files
            self.rounds = rounds
        }
    }

    private nonisolated static func readSounds(in folder: URL) -> [Cue: [Data]] {
        let sounds = folder.appendingPathComponent("Sounds")
        return Dictionary(uniqueKeysWithValues: Cue.allCases.map { cue in
            let names = [cue.rawValue] + (2...6).map { "\(cue.rawValue)-\($0)" }
            return (cue, names.compactMap { try? Data(contentsOf: sounds.appendingPathComponent($0 + ".wav")) })
        })
    }

    private nonisolated static func readRounds(in folder: URL) -> [String: Double] {
        let file = folder.appendingPathComponent("Music/rounds.json")
        return (try? JSONDecoder().decode([String: Double].self, from: Data(contentsOf: file))) ?? [:]
    }

    // MARK: Every frame

    /// Plays what just happened, and keeps the right music going.
    func play(_ cues: [Cue], over track: Track, settings: GameSettings) {
        if settings.music != self.settings.music { tune?.players.forEach { $0.setVolume(Self.volume(settings.music), fadeDuration: 0.1) } }
        self.settings = settings
        if settings.sounds > 0 { Set(cues).forEach(play) }
        guard settings.music > 0 else { return rest() }
        if tune?.track != track {
            rest()
            start(track)
        }
        lineUpNextRound()
    }

    /// The music fades out, and remembers where it was.
    func rest() {
        guard let tune else { return }
        self.tune = nil
        if let current = tune.players.last(where: { $0.isPlaying && $0.deviceCurrentTime >= tune.nextStart - tune.round }) ?? tune.players.first {
            places[tune.track] = current.currentTime.truncatingRemainder(dividingBy: tune.round)
        }
        tune.players.forEach { $0.setVolume(0, fadeDuration: Limit.fade) }
        Task {
            try? await Task.sleep(for: .seconds(Limit.fade + 0.1))
            tune.players.forEach { $0.stop() }
        }
    }

    /// People hear loudness in steps, not in amounts, so the lower settings are closer together.
    private static func volume(_ setting: Int) -> Float {
        let share = Float(setting) / Float(GameSettings.loudest)
        return share * share
    }

    // MARK: Sounds

    private func play(_ cue: Cue) {
        guard let variants = files[cue], !variants.isEmpty else { return }
        let turn = turns[cue, default: 0]
        turns[cue] = turn + 1
        let voices = max(Limit.voices, variants.count)
        if players[cue, default: []].count < voices {
            guard let player = try? AVAudioPlayer(data: variants[turn % variants.count]) else { return }
            players[cue, default: []].append(player)
        }
        guard let voice = players[cue]?[turn % voices] else { return }
        voice.volume = Self.volume(settings.sounds)
        voice.currentTime = 0
        voice.play()
    }

    // MARK: Music

    private func start(_ track: Track) {
        guard let round = rounds[track.rawValue], let player = player(for: track) else { return }
        let place = places[track, default: 0]
        player.currentTime = place
        player.volume = 0
        player.play()
        player.setVolume(Self.volume(settings.music), fadeDuration: Limit.fade)
        tune = Tune(track: track, round: round, players: [player], nextStart: player.deviceCurrentTime + round - place)
    }

    private func lineUpNextRound() {
        guard let tune, let now = tune.players.last?.deviceCurrentTime, now > tune.nextStart - Limit.ahead, let player = player(for: tune.track) else { return }
        player.volume = Self.volume(settings.music)
        // Late only if the Mac slept. Then it simply starts now.
        let start = max(tune.nextStart, now + 0.05)
        player.play(atTime: start)
        self.tune?.players.removeAll { !$0.isPlaying }
        self.tune?.players.append(player)
        self.tune?.nextStart = start + tune.round
    }

    private func player(for track: Track) -> AVAudioPlayer? {
        guard let folder else { return nil }
        let player = try? AVAudioPlayer(contentsOf: folder.appendingPathComponent("Music/\(track.rawValue).m4a"))
        player?.prepareToPlay()
        return player
    }
}
