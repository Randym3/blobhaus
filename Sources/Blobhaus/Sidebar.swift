import BlobhausCore
import SwiftUI

/// The room in words: what you can do, who is at work, and what happened lately.
struct Sidebar: View {
    @ObservedObject var office: Office

    var body: some View {
        List(selection: $office.selected) {
            Section {
                Button { office.sheet = .newAgent } label: { Label("New Agent", systemImage: "plus") }
                Button { office.sheet = .addTools } label: { Label("Add Tools", systemImage: "person.badge.plus") }
                Button { office.playDemo() } label: { Label("Play Demo", systemImage: "play") }
            }
            .buttonStyle(.plain)
            .selectionDisabled()

            if office.crew.agents.isEmpty {
                Text("Nobody is at work yet. Start an agent and a blob walks in.")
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

private struct Portrait: View {
    let persona: Persona
    let size: CGFloat

    var body: some View {
        if let picture = ArtLibrary.shared.portrait(of: persona) {
            Image(decorative: picture, scale: 1).resizable().frame(width: size, height: size)
        }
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
