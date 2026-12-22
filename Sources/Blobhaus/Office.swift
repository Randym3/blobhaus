import AppKit
import BlobhausConnections
import BlobhausCore
import Combine

/// The app's state. Reads the mail, moves the world, and opens Terminal.
@MainActor
final class Office: ObservableObject {
    enum Sheet: String, Identifiable {
        case newAgent, connections
        var id: String { rawValue }
    }

    @Published var sheet: Sheet?
    @Published var problem: String?
    @Published private(set) var connected: Set<Provider> = []

    private var world = World(seed: .random(in: 0...UInt64.max))
    private var demo: DemoShift?
    private var lastTick = Date()
    private let house = House()
    private let mailbox: Mailbox

    /// A Mac that wakes from sleep should not play hours of walking in one frame.
    private static let longestStep = 0.2

    init() {
        mailbox = Mailbox(house: house)
        attempt { try house.open() }
        mailbox.throwAwayOldMail()
        refreshConnections()
        for provider in connected { setConnection(to: provider, on: true) }
        closeHouseOnQuit()
        if connected.isEmpty { sheet = .connections }
    }

    func nextFrame() -> AsciiCanvas {
        let now = Date()
        let step = min(now.timeIntervalSince(lastTick), Self.longestStep)
        lastTick = now
        for event in mailbox.collect() { world.hear(event) }
        for event in demo?.advance(by: step) ?? [] { world.hear(event) }
        if demo?.isOver == true { demo = nil }
        world.advance(by: step)
        return world.painted()
    }

    func playDemo() {
        guard demo == nil else { return }
        demo = DemoShift()
    }

    func setConnection(to provider: Provider, on: Bool) {
        problem = nil
        let connection = Connection(provider: provider, house: house)
        attempt { try on ? connection.turnOn() : connection.turnOff() }
        refreshConnections()
    }

    func startAgent(_ provider: Provider, in project: URL, task: String) {
        openTerminal(.startAgent(provider, in: project, task: task))
    }

    func signIn(to provider: Provider) {
        openTerminal(.signIn(to: provider))
    }

    private func closeHouseOnQuit() {
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { [house] _ in house.close() }
    }

    private func openTerminal(_ script: TerminalScript) {
        problem = nil
        attempt {
            let file = try script.save(in: house)
            if !NSWorkspace.shared.open(file) { problem = "Terminal didn't open." }
        }
    }

    private func refreshConnections() {
        connected = Set(Provider.allCases.filter { Connection(provider: $0, house: house).isOn })
    }

    private func attempt(_ work: () throws -> Void) {
        do { try work() } catch { problem = error.localizedDescription }
    }
}
