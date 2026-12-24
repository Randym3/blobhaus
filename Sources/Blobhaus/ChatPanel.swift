import BlobhausChat
import BlobhausConnections
import BlobhausCore
import BlobhausTasks
import SwiftUI
import UniformTypeIdentifiers

/// Not @State, for the reason explained in NewAgentSheet.
private final class Choosing: ObservableObject {
    @Published var isChoosingFolder = false
}

/// Where you say what you want. The lead answers, or hands the work to the other agents.
struct ChatPanel: View {
    @ObservedObject var office: Office
    @ObservedObject var board: TaskBoard
    @ObservedObject var talk: ChatBoard
    @AppStorage("lastProject") private var projectPath = ""
    @AppStorage("mayDownload") private var mayDownload = false
    @AppStorage(Preference.lead) private var leadName = ""
    @AppStorage(Preference.letsOpenCodeWork) private var letsOpenCodeWork = false
    @AppStorage(Preference.showsChat) private var showsChat = true
    @StateObject private var choosing = Choosing()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header.padding(16)
            Divider()
            if let chat, !chat.messages.isEmpty { conversation(chat) } else { welcome }
            Divider()
            footer.padding(16)
        }
        .background(.background)
        .fileImporter(isPresented: $choosing.isChoosingFolder, allowedContentTypes: [.folder]) { choice in
            if case .success(let folder) = choice { projectPath = folder.path }
        }
    }

    private var project: URL? { projectPath.isEmpty ? nil : URL(fileURLWithPath: projectPath) }
    private var chat: Chat? { project.flatMap { talk.chat(about: $0) } }
    private var isBusy: Bool { if let chat { return talk.isBusy(chat) } else { return false } }

    private var options: ChatOptions? {
        talk.options(connected: office.connected, lead: Provider(rawValue: leadName), letsOpenCodeWork: letsOpenCodeWork, mayDownload: mayDownload)
    }

    // MARK: Header

    private var header: some View {
        HStack {
            Button { choosing.isChoosingFolder = true } label: {
                Label(project?.lastPathComponent ?? "Choose a Project…", systemImage: "folder").font(.headline)
            }
            .buttonStyle(.borderless)
            .help(project?.path ?? "The folder that you want to work on")
            Spacer()
            Menu {
                Picker("Lead", selection: $leadName) {
                    Text("First Connected Tool").tag("")
                    ForEach(Provider.allCases, id: \.self) { Text($0.displayName).tag($0.rawValue) }
                }
                Toggle("Let Commands Download Packages", isOn: $mayDownload)
                if office.connected.contains(.openCode) {
                    Toggle("Let OpenCode Change Files (It Has No Sandbox)", isOn: $letsOpenCodeWork)
                }
                Divider()
                Button("Memory…") { office.sheet = .memory }
                Button("Clear This Conversation") { if let chat { talk.clear(chat) } }.disabled(chat == nil || isBusy)
            } label: {
                Label("Options", systemImage: "ellipsis.circle")
            }
            .labelStyle(.iconOnly)
            .menuStyle(.borderlessButton)
            .fixedSize()
            Button { showsChat = false } label: { Label("Close", systemImage: "xmark") }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .help("Close. Command-J brings it back.")
        }
    }

    // MARK: Conversation

    private func conversation(_ chat: Chat) -> some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                ForEach(chat.messages) { message in
                    ChatRow(message: message) { board.open($0) }
                }
                if isBusy, !isCrewAtWork(chat) { ProgressView("Thinking…").controlSize(.small) }
                if !isBusy, let team = chat.team, let work = board.tasks.first(where: { $0.id == team }) {
                    ResultCard(work: work, board: board)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .defaultScrollAnchor(.bottom)
    }

    /// The pieces show their own progress.
    private func isCrewAtWork(_ chat: Chat) -> Bool {
        chat.messages.last?.pieces.contains { $0.state == .working || $0.state == .waiting } ?? false
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What do you want to build?").font(.title2.bold())
            Text("Say it in your own words. The lead splits the work, picks a tool and a model for each piece, and puts the results together. Your project changes only when you press Keep.")
                .foregroundStyle(.secondary)
            if !talk.remembers {
                Text("The memory is off, so the chat knows only its latest messages. With memory, it finds everything you ever talked about here. The memory is a file on this Mac, but what fits a request is sent to the tools you connected.")
                    .foregroundStyle(.secondary)
                Button("Turn On Memory") { office.library.turn(on: true) }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: Footer

    @ViewBuilder private var footer: some View {
        if let options {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .bottom) {
                    TextField(project == nil ? "Choose a project first" : "Give a task or ask something", text: $talk.draft, axis: .vertical)
                        .lineLimit(1...8)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { send(options) }
                        .disabled(project == nil)
                    if isBusy {
                        Button("Stop") { if let chat { talk.stop(chat) } }
                    }
                    Button("Send") { send(options) }.disabled(project == nil || talk.draft.isEmpty)
                }
                Text(cast(options)).font(.caption).foregroundStyle(.secondary)
            }
        } else {
            HStack {
                Text("Add a tool first. The chat runs on your own subscriptions.").foregroundStyle(.secondary)
                Spacer()
                Button("Add Tools…") { office.sheet = .addTools }
            }
        }
    }

    private func cast(_ options: ChatOptions) -> String {
        let workers = options.helpers.map(\.displayName).joined(separator: " and ")
        return "\(options.lead.displayName) leads. " + (workers.isEmpty ? "Nobody may change files yet. See the options at the top." : "Work goes to \(workers).")
    }

    private func send(_ options: ChatOptions) {
        guard let project else { return }
        talk.send(about: project, options)
    }
}

private struct ChatRow: View {
    let message: Chat.Message
    let open: (UUID) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(author).font(.caption.bold()).foregroundStyle(.secondary)
            if !message.text.isEmpty {
                Text(styled)
                    .foregroundStyle(message.author == .app ? Color.orange : Color.primary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(message.pieces) { piece in
                Button { if let task = piece.task { open(task) } } label: { PieceRow(piece: piece) }
                    .buttonStyle(.plain)
                    .disabled(piece.task == nil)
            }
        }
    }

    private var author: String {
        switch message.author {
        case .person: return "You"
        case .lead(let provider): return provider.displayName
        case .app: return "Blobhaus"
        }
    }

    /// Bold words, code, and links look right. Lines stay as they are.
    private var styled: AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: message.text, options: options)) ?? AttributedString(message.text)
    }
}

/// One piece of work, who does it, and how it goes.
private struct PieceRow: View {
    let piece: Piece

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            mark.frame(width: 16)
            VStack(alignment: .leading, spacing: 2) {
                Text(piece.title).lineLimit(2)
                Text(details).font(.caption).foregroundStyle(.secondary).lineLimit(3)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
        .help(piece.task == nil ? piece.title : "Show what the agent said and changed")
    }

    @ViewBuilder private var mark: some View {
        switch piece.state {
        case .waiting: Image(systemName: "clock").foregroundStyle(.secondary)
        case .working: ProgressView().controlSize(.small)
        case .done: Image(systemName: "checkmark.circle").foregroundStyle(Color.green)
        case .failed: Image(systemName: "exclamationmark.triangle").foregroundStyle(Color.orange)
        }
    }

    private var details: String {
        let who = "\(piece.provider.displayName), \(piece.model ?? "its usual model")"
        switch piece.state {
        case .waiting: return "\(who). Waiting."
        case .working: return who
        case .done: return piece.files.isEmpty ? who : "\(who). Changed \(piece.files.joined(separator: ", "))."
        case .failed(let reason): return "\(who). \(reason)"
        }
    }
}

/// What the whole team changed, waiting for the person.
private struct ResultCard: View {
    let work: AgentTask
    let board: TaskBoard

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(headline).font(.headline)
            if let problem = work.problem { Text(problem).foregroundStyle(Color.orange) }
            HStack {
                Button(work.stage == .kept ? "Show Changes" : "Review Changes") { board.open(work.id) }
                Spacer()
                if work.stage == .waiting, work.conflicts.isEmpty {
                    Button("Keep Changes") { board.keep(work.id) }.buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
    }

    private var headline: String {
        switch work.stage {
        case .kept: return "The changes are in your project, not committed yet."
        case .keeping: return "Saving to your project…"
        case .preparing, .working: return "Counting the changes…"
        case .waiting:
            if !work.conflicts.isEmpty { return "You and the team changed the same lines." }
            return work.changes.count == 1 ? "1 file changed, not in your project yet." : "\(work.changes.count) files changed, not in your project yet."
        }
    }
}
