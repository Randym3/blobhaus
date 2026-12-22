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
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastProvider") private var providerName = Provider.claude.rawValue
    @AppStorage("lastProject") private var projectPath = ""
    @StateObject private var draft = Draft()

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Start an agent").font(.title2.bold())
            Picker("Agent", selection: $providerName) {
                ForEach(Provider.allCases, id: \.self) { Text($0.displayName).tag($0.rawValue) }
            }
            .pickerStyle(.segmented)
            HStack {
                Text(projectPath.isEmpty ? "No folder chosen" : projectPath)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .foregroundStyle(projectPath.isEmpty ? .secondary : .primary)
                Spacer()
                Button("Choose Folder…") { draft.isChoosingFolder = true }
            }
            TextField("What should it do? Leave empty to just open it.", text: $draft.task, axis: .vertical)
                .lineLimit(3...8)
            if let provider, !office.connected.contains(provider) {
                HStack {
                    Text("\(provider.displayName) isn't added yet, so it won't get a blob.").font(.callout)
                    Spacer()
                    Button("Add \(provider.displayName)") { office.add(provider) }
                }
            }
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Start in Terminal", action: start)
                    .keyboardShortcut(.defaultAction)
                    .disabled(projectPath.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 520)
        .fileImporter(isPresented: $draft.isChoosingFolder, allowedContentTypes: [.folder]) { choice in
            if case .success(let folder) = choice { projectPath = folder.path }
        }
    }

    private var provider: Provider? { Provider(rawValue: providerName) }

    private func start() {
        guard let provider else { return }
        office.startAgent(provider, in: URL(fileURLWithPath: projectPath), task: draft.task)
        dismiss()
    }
}
