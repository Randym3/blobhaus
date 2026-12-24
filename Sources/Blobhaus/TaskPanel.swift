import BlobhausChat
import BlobhausConnections
import BlobhausCore
import BlobhausTasks
import SwiftUI

/// One task: the conversation, the changed files, and the choice to keep them.
struct TaskPanel: View {
    let task: AgentTask
    @ObservedObject var board: TaskBoard
    let office: Office
    @ObservedObject var talk: ChatBoard
    @AppStorage("mayDownload") private var mayDownload = false
    @AppStorage(Preference.lead) private var leadName = ""
    @AppStorage(Preference.letsOpenCodeWork) private var letsOpenCodeWork = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header.padding(16)
            Divider()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    // A team's conversation is in the chat.
                    if task.role != .team {
                        ForEach(task.messages) { MessageRow(message: $0, provider: task.provider) }
                    }
                    if task.isBusy { ProgressView(task.summary.capitalizedFirstLetter + "…").controlSize(.small) }
                    if let problem = task.problem { Notice(text: problem) }
                    if !task.conflicts.isEmpty { conflictNotice }
                    if !task.changes.isEmpty { changes }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Divider()
            footer.padding(16)
        }
        .background(.background)
        .confirmationDialog("Throw this work away?", isPresented: $board.isDiscarding) {
            Button("Discard", role: .destructive) { board.remove() }
        } message: {
            Text("The agent's changes are deleted. Your project stays as it is.")
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title).font(.headline).lineLimit(2)
                Text(subtitle).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            Button { board.open(nil) } label: { Label("Close", systemImage: "xmark") }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .help(task.role == nil ? "Close. The task stays in the sidebar." : "Back to the chat")
        }
    }

    private var subtitle: String {
        let place = task.folder.lastPathComponent
        return task.role == .team ? "Everything the team changed in \(place)" : "\(task.provider.displayName) in \(place)"
    }

    /// The chat that this team or piece belongs to.
    private var chat: Chat? {
        switch task.role {
        case nil: return nil
        case .team: return talk.chat(ofTeam: task.id)
        case .piece(let team): return talk.chat(ofTeam: team)
        }
    }

    private var conflictNotice: some View {
        VStack(alignment: .leading, spacing: 8) {
            Notice(text: "Nothing was saved. You and the agent both changed \(task.conflicts.joined(separator: ", ")).")
            Button("Ask the Agent to Combine Them") { combine() }
        }
    }

    private func combine() {
        guard task.role == .team else { return board.askToMerge() }
        let options = talk.options(
            connected: office.connected, lead: Provider(rawValue: leadName), letsOpenCodeWork: letsOpenCodeWork, mayDownload: mayDownload
        )
        guard let chat, let options else { return }
        talk.combine(chat, options)
        board.open(nil)
    }

    private var changes: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Changed files").font(.headline)
            ForEach(task.changes) { file in
                Button { board.toggle(file) } label: { FileRow(file: file, isOpen: board.openFile == file.path) }
                    .buttonStyle(.plain)
                if board.openFile == file.path {
                    if let patch = board.patch { PatchView(patch: patch) } else { ProgressView().controlSize(.small) }
                }
            }
        }
    }

    @ViewBuilder private var footer: some View {
        if case .piece = task.role {
            backToChat("This is one piece of the chat's work. You review all of it together.")
        } else if let chat, talk.isBusy(chat) {
            backToChat("The team is still at work.")
        } else {
            decision
        }
    }

    private func backToChat(_ explanation: String) -> some View {
        HStack {
            Text(explanation).font(.callout).foregroundStyle(.secondary)
            Spacer()
            Button("Back to Chat") { board.open(nil) }.keyboardShortcut(.cancelAction)
        }
    }

    @ViewBuilder private var decision: some View {
        switch task.stage {
        case .preparing, .working:
            HStack {
                Text("The agent works in its own copy of your project.").font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button("Stop") { board.stop() }
            }
        case .keeping:
            Text("Saving to your project…").foregroundStyle(.secondary)
        case .kept:
            HStack {
                Text("The changes are in your project, not committed yet.").font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button("Undo") { board.undo() }.help("Takes these changes out of your project again")
                Button("Done") { board.remove() }.keyboardShortcut(.defaultAction)
            }
        case .waiting:
            VStack(spacing: 12) {
                if task.role == nil { replyField }
                HStack {
                    if task.changes.isEmpty {
                        Spacer()
                        Button("Done") { board.remove() }
                    } else {
                        Button("Discard…", role: .destructive) { board.isDiscarding = true }
                        Spacer()
                        Button("Keep Changes") { board.keep() }.buttonStyle(.borderedProminent)
                    }
                }
            }
        }
    }

    private var replyField: some View {
        HStack {
            TextField("Ask for changes, or answer the agent", text: $board.reply, axis: .vertical)
                .lineLimit(1...5)
                .textFieldStyle(.roundedBorder)
                .onSubmit { board.sendReply() }
            Button("Send") { board.sendReply() }.disabled(board.reply.isEmpty)
        }
    }
}

private struct MessageRow: View {
    let message: AgentTask.Message
    let provider: Provider

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(message.author == .person ? "You" : provider.displayName).font(.caption.bold()).foregroundStyle(.secondary)
            Text(message.text).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct Notice: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "exclamationmark.triangle")
            .foregroundStyle(Color.orange)
            .fixedSize(horizontal: false, vertical: true)
    }
}

private struct FileRow: View {
    let file: FileChange
    let isOpen: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: isOpen ? "chevron.down" : "chevron.right").font(.caption).foregroundStyle(.secondary)
            Text(file.path).font(.system(.callout, design: .monospaced)).lineLimit(1).truncationMode(.middle)
            Spacer()
            if file.kind != .edited { Text(file.kind == .added ? "new" : "deleted").foregroundStyle(.secondary) }
            if let added = file.added, let removed = file.removed {
                Text("+\(added)").foregroundStyle(Color.green)
                Text("−\(removed)").foregroundStyle(Color.red)
            } else {
                Text("not text").foregroundStyle(.secondary)
            }
        }
        .font(.callout)
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

private struct PatchView: View {
    let patch: Patch

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            if patch.lines.isEmpty { Text("There is no text to show.").foregroundStyle(.secondary) }
            ForEach(patch.lines) { PatchLine(line: $0) }
            if patch.hiddenLines > 0 { Text("\(patch.hiddenLines) more lines aren't shown.").foregroundStyle(.secondary) }
        }
        .font(.system(.caption, design: .monospaced))
        .textSelection(.enabled)
        .padding(.leading, 16)
    }
}

private struct PatchLine: View {
    let line: Patch.Line

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(line.number.map(String.init) ?? "⋯").foregroundStyle(.secondary).frame(width: 40, alignment: .trailing)
            Text(mark).foregroundStyle(.secondary)
            Text(line.text).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .background(tint)
    }

    private var mark: String {
        switch line.kind {
        case .added: return "+"
        case .removed: return "−"
        case .same, .gap: return " "
        }
    }

    private var tint: Color {
        switch line.kind {
        case .added: return Color.green.opacity(0.15)
        case .removed: return Color.red.opacity(0.15)
        case .same, .gap: return Color.clear
        }
    }
}

private extension String {
    var capitalizedFirstLetter: String { prefix(1).uppercased() + dropFirst() }
}
