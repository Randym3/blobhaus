import BlobhausMemory
import SwiftUI

/// Not @State, for the reason explained in NewAgentSheet.
private final class Browsing: ObservableObject {
    @Published var search = ""
    @Published var editing: Memory?
    @Published var newWords = ""
    @Published var isForgettingEverything = false
}

/// Everything the agents remember, for the person to check, fix, and delete.
struct MemorySheet: View {
    @ObservedObject var library: Library
    @StateObject private var browsing = Browsing()
    @Environment(\.dismiss) private var dismiss

    private static let refreshes = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("What your agents remember").font(.title2.bold())
                Spacer()
                Toggle("Remember", isOn: Binding(get: { library.isOn }, set: { library.turn(on: $0) })).toggleStyle(.switch)
            }
            Text("Claude Code, Codex, and OpenCode share these notes. Everything stays on this Mac.")
                .font(.callout)
                .foregroundStyle(.secondary)
            TextField("Search", text: $browsing.search).textFieldStyle(.roundedBorder)
            if matches.isEmpty { emptyMessage } else { list }
            if let problem = library.problem {
                Text(problem).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Button("Forget Everything…", role: .destructive) { browsing.isForgettingEverything = true }
                Spacer()
                Button("Done") { close() }.keyboardShortcut(.cancelAction)
            }
        }
        .padding(24)
        .frame(width: 680, height: 620)
        .onAppear { library.refresh() }
        .onReceive(Self.refreshes) { _ in library.refresh() }
        .alert("Change this memory", isPresented: isEditing) {
            TextField("Memory", text: $browsing.newWords)
            Button("Save") { if let memory = browsing.editing { library.rewrite(memory, as: browsing.newWords) } }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Forget everything?", isPresented: $browsing.isForgettingEverything) {
            Button("Forget Everything", role: .destructive) { library.forgetEverything() }
        } message: {
            Text("This deletes every memory and every saved conversation, for all projects. It can't be undone.")
        }
    }

    private var list: some View {
        List {
            ForEach(projects, id: \.self) { project in
                Section(project.map { URL(fileURLWithPath: $0).lastPathComponent } ?? "Every project") {
                    ForEach(matches.filter { $0.project == project }) { memory in
                        MemoryRow(memory: memory, library: library) {
                            browsing.newWords = memory.text
                            browsing.editing = memory
                        }
                    }
                }
            }
        }
        .listStyle(.inset)
    }

    private var emptyMessage: some View {
        Text(library.memories.isEmpty
            ? "Nothing yet. Agents save what is worth keeping as they work. To save something yourself, start a line to any agent with \"Remember:\"."
            : "No memory has those words.")
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .multilineTextAlignment(.center)
    }

    private var matches: [Memory] {
        let search = browsing.search.trimmingCharacters(in: .whitespaces)
        guard !search.isEmpty else { return library.memories }
        return library.memories.filter { $0.text.localizedCaseInsensitiveContains(search) || $0.project?.localizedCaseInsensitiveContains(search) == true }
    }

    /// What holds everywhere comes first.
    private var projects: [String?] {
        let names = Set(matches.compactMap(\.project)).sorted()
        return (matches.contains { $0.project == nil } ? [nil] : []) + names
    }

    private var isEditing: Binding<Bool> {
        Binding(get: { browsing.editing != nil }, set: { if !$0 { browsing.editing = nil } })
    }

    private func close() {
        library.problem = nil
        dismiss()
    }
}

private struct MemoryRow: View {
    let memory: Memory
    let library: Library
    let edit: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(memory.text).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                Text(details).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button { library.setPinned(!memory.isPinned, memory) } label: {
                Label(memory.isPinned ? "Unpin" : "Pin", systemImage: memory.isPinned ? "pin.fill" : "pin")
            }
            .help(memory.isPinned ? "Unpin" : "Pin, so agents always see it first")
            Button(action: edit) { Label("Change", systemImage: "pencil") }.help("Change")
            Button { library.forget(memory) } label: { Label("Forget", systemImage: "trash") }.help("Forget")
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
        .padding(.vertical, 4)
    }

    private var details: String {
        "\(memory.kind.rawValue.capitalized), from \(memory.agent ?? "you"), \(memory.date.formatted(date: .abbreviated, time: .shortened))"
    }
}
