import AppKit
import BlobhausChat
import BlobhausConnections
import BlobhausCore
import BlobhausTasks
import Combine

/// The app's side of the chat: what the window shows of it, and who may do what.
@MainActor
final class ChatBoard: ObservableObject {
    @Published private(set) var chats: [Chat] = []
    @Published var draft = ""
    /// Which model each tool uses for each level of difficulty.
    @Published var menu: ModelMenu { didSet { save(menu) } }

    private let desk: ChatDesk

    init(house: House, tasks: TaskDesk) {
        desk = ChatDesk(house: house, desk: tasks)
        menu = Self.savedMenu
        chats = desk.chats
        desk.onChange = { [weak self] in self?.refresh() }
        // Bounces the Dock icon once, and only if another app is in front.
        desk.onDone = { NSApplication.shared.requestUserAttention(.informationalRequest) }
    }

    func chat(about folder: URL) -> Chat? { desk.chat(about: folder) }
    func isBusy(_ chat: Chat) -> Bool { desk.isBusy(chat.id) }

    /// The chat that a team works for.
    func chat(ofTeam team: UUID) -> Chat? { chats.first { $0.team == team } }

    func remember(with memory: ChatMemory?) {
        desk.memory = memory
        objectWillChange.send()
    }

    var remembers: Bool { desk.memory != nil }

    /// Nil when no tool is connected. Without a choice of the person's, the first connected tool leads.
    func options(connected: Set<Provider>, lead: Provider?, letsOpenCodeWork: Bool, mayDownload: Bool) -> ChatOptions? {
        let tools = Provider.allCases.filter(connected.contains)
        guard let leader = tools.first(where: { $0 == lead }) ?? tools.first else { return nil }
        let helpers = tools.filter { $0.hasSandbox || letsOpenCodeWork }
        return ChatOptions(lead: leader, helpers: helpers, menu: menu, mayDownload: mayDownload)
    }

    func send(about folder: URL, _ options: ChatOptions) {
        let words = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !words.isEmpty else { return }
        draft = ""
        desk.send(words, about: folder, options)
    }

    func stop(_ chat: Chat) { desk.stop(chat.id) }
    func clear(_ chat: Chat) { desk.clear(chat.id) }
    func combine(_ chat: Chat, _ options: ChatOptions) { Task { await desk.combine(chat.id, options) } }
    func stopEverything() { desk.stopEverything() }

    private func refresh() { chats = desk.chats }

    private static var savedMenu: ModelMenu {
        UserDefaults.standard.data(forKey: Preference.models).flatMap { try? JSONDecoder().decode(ModelMenu.self, from: $0) } ?? .usual
    }

    private func save(_ menu: ModelMenu) {
        // Someone who never changed anything gets the newer models of the next version.
        let changed = menu == .usual ? nil : try? JSONEncoder().encode(menu)
        UserDefaults.standard.set(changed, forKey: Preference.models)
    }
}
