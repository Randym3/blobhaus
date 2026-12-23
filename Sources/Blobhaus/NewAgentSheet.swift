import BlobhausConnections
import BlobhausCore
import SwiftUI
import UniformTypeIdentifiers

/// SwiftUI's @State needs a compiler plugin that Apple ships only with the full Xcode app since macOS 27,
/// so the sheet keeps its state here to build with the command line tools alone.
private final class Draft: ObservableObject {
    @Published var task = ""
    @Published var isChoosingFolder = false
}

struct NewAgentSheet: View {
    @ObservedObject var office: Office
    @ObservedObject var board: TaskBoard
    @Environment(\.dismiss) private var dismiss
    /// Empty when Blobhaus picks.
    @AppStorage("lastProvider") private var providerName = ""
    @AppStorage("lastProject") private var projectPath = ""
    @AppStorage("mayDownload") private var mayDownload = false
    @StateObject private var draft = Draft()

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What needs doing?").font(.title2.bold())
            TextField("Describe the task", text: $draft.task, axis: .vertical)
                .lineLimit(4...10)
                .textFieldStyle(.roundedBorder)
            HStack {
                Text(projectPath.isEmpty ? "No project folder chosen" : projectPath)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .foregroundStyle(projectPath.isEmpty ? .secondary : .primary)
                Spacer()
                Button("Choose Folder…") { draft.isChoosingFolder = true }
            }
            Picker("Agent", selection: $providerName) {
                Text("Whoever is free").tag("")
                ForEach(Provider.allCases, id: \.self) { Text($0.displayName).tag($0.rawValue) }
            }
            if let provider { details(of: provider) } else {
                HStack {
                    Text("No tool is added yet.").font(.callout)
                    Spacer()
                    Button("Add Tools…") { office.sheet = .addTools }
                }
            }
            HStack {
                Button("Open in Terminal", action: openInTerminal)
                    .help("Works in the project itself, and asks for permission there")
                    .disabled(provider == nil || projectPath.isEmpty)
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Start", action: start)
                    .keyboardShortcut(.defaultAction)
                    .disabled(provider == nil || projectPath.isEmpty || request.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 520)
        .fileImporter(isPresented: $draft.isChoosingFolder, allowedContentTypes: [.folder]) { choice in
            if case .success(let folder) = choice { projectPath = folder.path }
        }
    }

    @ViewBuilder private func details(of provider: Provider) -> some View {
        if provider.hasSandbox {
            Toggle("Let commands download packages", isOn: $mayDownload)
        }
        Text(promise(by: provider))
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        if !office.connected.contains(provider) {
            HStack {
                Text("\(provider.displayName) isn't added yet, so its blob won't show what it does.").font(.callout)
                Spacer()
                Button("Add \(provider.displayName)") { office.add(provider) }
            }
        }
    }

    private func promise(by provider: Provider) -> String {
        let copy = "\(provider.displayName) works in its own copy. Your project changes only when you press Keep."
        return provider.hasSandbox ? copy : copy + " \(provider.displayName) has no sandbox, though, so its commands could reach files outside that copy."
    }

    private var provider: Provider? {
        providerName.isEmpty ? board.pick(from: office.connected) : Provider(rawValue: providerName)
    }

    private var project: URL { URL(fileURLWithPath: projectPath) }
    private var request: String { draft.task.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func start() {
        guard let provider else { return }
        office.arcade.goHome()
        board.give(request, to: provider, in: project, mayDownload: mayDownload)
        dismiss()
    }

    private func openInTerminal() {
        guard let provider else { return }
        office.startAgent(provider, in: project, task: request)
        dismiss()
    }
}
