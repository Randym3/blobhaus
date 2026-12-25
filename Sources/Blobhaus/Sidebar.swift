import BlobhausCore
import BlobhausTasks
import SwiftUI

/// The room in words: what you can do, who is at work, and what happened lately.
struct Sidebar: View {
    @ObservedObject var office: Office
    @ObservedObject var arcade: Arcade
    @ObservedObject var board: TaskBoard
    @AppStorage(Preference.difficulty) private var difficulty = Difficulty.hard
    @AppStorage(Preference.showsChat) private var showsChat = true
    @AppStorage(Preference.heroClass) private var heroClass = HeroClass.knight
    @AppStorage(Preference.gameMode) private var gameMode = GameMode.story

    var body: some View {
        List(selection: $office.selected) {
            Section {
                Button { openChat() } label: { Label("Chat", systemImage: "bubble.left.and.bubble.right") }
                Button { office.sheet = .newAgent } label: { Label("New Task", systemImage: "plus") }
                Button { office.sheet = .addTools } label: { Label("Add Tools", systemImage: "person.badge.plus") }
                Button { office.sheet = .memory } label: { Label("Memory", systemImage: "brain") }
                Button { office.playDemo() } label: { Label("Play Demo", systemImage: "play") }
            }
            .buttonStyle(.plain)
            .selectionDisabled()

            Section("Outside") {
                if arcade.isOutside {
                    Button { arcade.goHome() } label: { Label("Go Home", systemImage: "house") }
                } else {
                    Button { arcade.goOutside() } label: { Label("Go Outside", systemImage: "figure.walk") }
                }
                // Both count from the next trip on.
                Picker("Game", selection: $gameMode) {
                    ForEach(GameMode.allCases) { Text($0.name).tag($0) }
                }
                .disabled(arcade.isOutside)
                .help(gameMode.summary)
                if gameMode == .gunfights {
                    Picker("Class", selection: $heroClass) {
                        ForEach(HeroClass.allCases) { Text($0.name).tag($0) }
                    }
                    .disabled(arcade.isOutside)
                    .help(heroClass.summary)
                }
                Picker("Difficulty", selection: $difficulty) {
                    ForEach(Difficulty.allCases) { Text($0.name).tag($0) }
                }
                .disabled(arcade.isOutside)
                .help(difficulty.summary)
                Button { office.sheet = .shop } label: {
                    Label("Shop: \(arcade.wallet.gold) gold, \(arcade.wallet.credits) credits", systemImage: "cart")
                }
            }
            .buttonStyle(.plain)
            .selectionDisabled()

            if !ownTasks.isEmpty {
                Section("Tasks") {
                    ForEach(ownTasks.reversed()) { task in
                        Button { open(task) } label: { TaskRow(task: task, isOpen: board.openTask == task.id) }
                    }
                }
                .buttonStyle(.plain)
                .selectionDisabled()
            }

            if office.crew.agents.isEmpty {
                Text("Nobody is at work yet. Give an agent a task and a blob walks in.")
                    .foregroundStyle(.secondary)
                    .selectionDisabled()
            }
            ForEach(Status.allCases, id: \.self) { status in
                let agents = office.crew.agents(status)
                if !agents.isEmpty {
                    Section(title(of: status)) {
                        ForEach(agents) { agent in
                            AgentRow(agent: agent, summary: office.crew.summary(of: agent)).tag(agent.id)
                        }
                    }
                }
            }
            if !log.isEmpty {
                Section(logTitle) {
                    ForEach(log) { LogRow(entry: $0) }
                }
                .selectionDisabled()
            }
        }
        .listStyle(.sidebar)
        .safeAreaInset(edge: .bottom) { SidebarFooter() }
    }

    private func title(of status: Status) -> String {
        switch status {
        case .needsYou: return "Needs you"
        case .working: return "Working"
        case .resting: return "Done"
        }
    }

    /// Teams and their pieces are in the chat.
    private var ownTasks: [AgentTask] { board.tasks.filter { $0.role == nil } }

    private func openChat() {
        arcade.goHome()
        board.open(nil)
        showsChat = true
    }

    /// Shows the task next to the room and points out its blob.
    private func open(_ task: AgentTask) {
        arcade.goHome()
        board.open(task.id)
        office.selected = task.agent.flatMap { office.crew[$0]?.id }
    }

    private var selectedAgent: Agent? { office.selected.flatMap { office.crew[$0] } }

    private var logTitle: String { selectedAgent.map { "What \($0.persona.name) did" } ?? "Latest" }

    private var log: [Log.Entry] {
        let entries = office.crew.log.entries
        guard let selectedAgent else { return entries }
        return entries.filter { $0.agent == selectedAgent.id }
    }
}

private struct AgentRow: View {
    let agent: Agent
    let summary: String

    var body: some View {
        HStack(spacing: 8) {
            Portrait(persona: agent.persona, size: 28)
            VStack(alignment: .leading, spacing: 1) {
                HStack {
                    Text(agent.persona.name).font(.headline)
                    Spacer()
                    Text(agent.id.provider.displayName).font(.caption).foregroundStyle(.secondary)
                }
                Text(summary)
                    .font(.callout)
                    .foregroundStyle(agent.bugs.isEmpty ? .secondary : Color.orange)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(agent.project).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .padding(.vertical, 2)
        .help(summary)
    }
}

private struct TaskRow: View {
    let task: AgentTask
    let isOpen: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(task.title).fontWeight(isOpen ? .bold : .regular).lineLimit(1)
            Text("\(task.folder.lastPathComponent), \(task.summary)")
                .font(.caption)
                .foregroundStyle(task.stage == .waiting ? Color.orange : .secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .help(task.title)
    }
}

private struct LogRow: View {
    let entry: Log.Entry

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Portrait(persona: entry.persona, size: 14)
            Text("\(entry.persona.name) \(entry.words)")
                .foregroundStyle(entry.isTrouble ? Color.orange : .primary)
                .lineLimit(2)
            Spacer()
            Text(entry.date, style: .time).foregroundStyle(.secondary)
        }
        .font(.callout)
        .help(entry.words)
    }
}

/// A blob as small as text allows.
private struct Portrait: View {
    let persona: Persona
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle().fill(Color(persona.color))
            HStack(spacing: size * 0.16) {
                ForEach(0..<2, id: \.self) { _ in
                    Capsule().fill(Color.black).frame(width: size * 0.12, height: size * 0.3)
                }
            }
        }
        .frame(width: size, height: size)
    }
}

private extension Color {
    init(_ ink: Ink) {
        self.init(red: Double(ink.red) / 255, green: Double(ink.green) / 255, blue: Double(ink.blue) / 255)
    }
}

private struct SidebarFooter: View {
    @AppStorage(Preference.appearance) private var appearance = Appearance.dark
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack {
            SettingsLink { Label("Settings", systemImage: "gearshape") }
            Spacer()
            Button { appearance = isDark ? .light : .dark } label: {
                Label(isDark ? "Light Mode" : "Dark Mode", systemImage: isDark ? "sun.max" : "moon")
            }
        }
        .buttonStyle(.plain)
        .padding(12)
        .background(.bar)
    }

    private var isDark: Bool { colorScheme == .dark }
}
