import BlobhausCore
import SwiftUI

struct ConnectionsSheet: View {
    @ObservedObject var office: Office
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Who works here?").font(.title2.bold())
            Text("Blobhaus watches the official command line tools, so you use the subscriptions you already have. It never sees your passwords or tokens.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(Provider.allCases, id: \.self) { provider in
                ConnectionRow(provider: provider, office: office)
                Divider()
            }
            if let problem = office.problem {
                Text(problem).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Spacer()
                Button("Done") {
                    office.problem = nil
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 520)
    }
}

private struct ConnectionRow: View {
    let provider: Provider
    @ObservedObject var office: Office

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(provider.displayName).font(.headline)
                Text(note).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Button("Sign In…") { office.signIn(to: provider) }
                .help("Opens the tool's own sign-in in Terminal")
            Toggle("Show \(provider.displayName) agents", isOn: isConnected)
                .toggleStyle(.switch)
                .labelsHidden()
        }
    }

    private var isConnected: Binding<Bool> {
        Binding(
            get: { office.connected.contains(provider) },
            set: { office.setConnection(to: provider, on: $0) }
        )
    }

    private var note: String {
        switch provider {
        case .claude: return "Uses your Claude subscription. Adds hooks to ~/.claude/settings.json."
        case .codex: return "Uses your ChatGPT subscription. After you turn this on, type /hooks in Codex once and trust the Blobhaus hooks."
        case .openCode: return "Uses whichever model you set up in OpenCode. Adds a small plugin. Restart OpenCode afterwards."
        }
    }
}
