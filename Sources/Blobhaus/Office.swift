import AppKit
import BlobhausConnections
import BlobhausCore
import Combine

/// The app's state. Reads the mail, moves the world, and opens Terminal.
@MainActor
final class Office: ObservableObject {
    enum Sheet: String, Identifiable {
        case newAgent, addTools, memory, shop, enemies
        var id: String { rawValue }
    }

    @Published var sheet: Sheet?
    @Published var problem: String?
    /// The agent picked in the sidebar.
    @Published var selected: AgentID?
    /// Lags the world a little, so the sidebar isn't rebuilt for every frame.
    @Published private(set) var crew = Crew()
    private var nextCrewUpdate = Date()
    @Published private(set) var connected: Set<Provider> = []
    @Published private(set) var readiness: [Provider: Readiness] = [:]

    let arcade: Arcade
    let library: Library
    /// Tasks given in this window.
    private(set) lazy var board = TaskBoard(house: house) { [weak self] in self?.hear($0) }
    private(set) lazy var chat = ChatBoard(house: house, tasks: board.desk)
    private var world = World(seed: .random(in: 0...UInt64.max))
    private var demo: DemoShift?
    private var lastTick = Date()
    private var nextMailCheck = Date()
    private let house = House()
    private let mailbox: Mailbox

    /// A Mac that wakes from sleep should not play hours of walking in one frame.
    private static let longestStep = 0.2

    init() {
        mailbox = Mailbox(house: house)
        arcade = Arcade(house: house)
        library = Library(house: house)
        attempt { try house.open() }
        library.onMemory = { [weak self] in self?.chat.remember(with: $0) }
        library.open()
        mailbox.throwAwayOldMail()
        refreshConnections()
        for provider in connected { attempt { try connection(to: provider).turnOn() } }
        closeHouseOnQuit()
        if connected.isEmpty { sheet = .addTools }
    }

    /// Called for every frame, whichever screen is showing, so agents are followed while you play.
    func advance() {
        let now = Date()
        let step = min(now.timeIntervalSince(lastTick), Self.longestStep)
        lastTick = now
        collectMail(now: now)
        for event in demo?.advance(by: step) ?? [] { world.hear(event) }
        if demo?.isOver == true { demo = nil }
        world.advance(by: step)
        updateSidebar(now: now)
    }

    func painted(_ options: RoomOptions) -> PictureFrame { world.painted(options) }

    /// What to shout into the game when an agent waits for an answer.
    var callForYou: String? {
        crew.agents(.needsYou).first.map { "\($0.persona.name) needs you. Press H to go home." }
    }

    /// Looking into the folder takes longer than drawing some frames, so not every frame does it.
    private func collectMail(now: Date) {
        guard now >= nextMailCheck else { return }
        nextMailCheck = now.addingTimeInterval(0.2)
        for event in mailbox.collect().compactMap({ board.screen($0) }) { hear(event) }
    }

    /// Finished work also reaches the game. The crew has to be asked first, because afterward everybody is resting already.
    private func hear(_ event: AgentEvent) {
        let letter = world.crew.letter(about: event)
        world.hear(event)
        if let letter { arcade.deliver(letter) }
    }

    private func updateSidebar(now: Date) {
        guard now >= nextCrewUpdate else { return }
        nextCrewUpdate = now.addingTimeInterval(0.25)
        if crew != world.crew { crew = world.crew }
        if let gone = selected, crew[gone] == nil { selected = nil }
    }

    func playDemo() {
        guard demo == nil else { return }
        demo = DemoShift()
    }

    func add(_ provider: Provider) {
        problem = nil
        attempt {
            try connection(to: provider).turnOn()
            let needsPerson = readiness[provider] != .ready || provider == .codex
            if needsPerson { openTerminal(.setUp(provider)) }
        }
        refreshConnections()
    }

    func remove(_ provider: Provider) {
        problem = nil
        attempt { try connection(to: provider).turnOff() }
        refreshConnections()
    }

    /// Finds out which tools are installed and signed in. The answers arrive one by one.
    func checkTools() {
        for provider in Provider.allCases {
            Task {
                readiness[provider] = await Task.detached { Readiness.check(provider) }.value
            }
        }
    }

    func startAgent(_ provider: Provider, in project: URL, task: String) {
        problem = nil
        openTerminal(.startAgent(provider, in: project, task: task))
    }

    private func closeHouseOnQuit() {
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { [weak self, house] _ in
            MainActor.assumeIsolated {
                self?.chat.stopEverything()
                self?.board.stopEverything()
            }
            house.close()
        }
    }

    private func openTerminal(_ script: TerminalScript) {
        attempt {
            let file = try script.save(in: house)
            if !NSWorkspace.shared.open(file) { problem = "Terminal didn't open." }
        }
    }

    private func connection(to provider: Provider) -> Connection {
        Connection(provider: provider, house: house)
    }

    private func refreshConnections() {
        connected = Set(Provider.allCases.filter { connection(to: $0).isOn })
    }

    private func attempt(_ work: () throws -> Void) {
        do { try work() } catch { problem = error.localizedDescription }
    }
}
