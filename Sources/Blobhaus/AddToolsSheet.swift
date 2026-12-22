import BlobhausConnections
import BlobhausCore
import SwiftUI

/// Not @State, for the reason explained in NewAgentSheet.
private final class ToolSearch: ObservableObject {
    @Published var text = ""
}

/// Type "ChatGPT" or "Claude", press Return, done.
struct AddToolsSheet: View {
    @ObservedObject var office: Office
    @StateObject private var search = ToolSearch()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Who works here?").font(.title2.bold())
            TextField("Type ChatGPT, Claude, Codex, or OpenCode", text: $search.text)
                .textFieldStyle(.roundedBorder)
            if matches.isEmpty {
                Text("Blobhaus doesn't know that one. It works with ChatGPT, Claude, and OpenCode.")
                    .foregroundStyle(.secondary)
            }
            ForEach(matches, id: \.self) { provider in
                ToolRow(provider: provider, office: office)
            }
            if let problem = office.problem {
                Text(problem).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
            }
            Text("Each tool signs in on its own page, with the subscription you already have. Blobhaus never sees your password.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("Done") { close() }.keyboardShortcut(.cancelAction)
                if !offers.isEmpty {
                    Button(offerTitle) {
                        for provider in offers { office.add(provider) }
                    }
                        .keyboardShortcut(.defaultAction)
                }
            }
        }
        .padding(24)
        .frame(width: 520)
        .onAppear { office.checkTools() }
    }

    private var matches: [Provider] { Provider.matching(search.text) }

    /// What Return adds: whatever the person typed or, before that, every tool already on this Mac.
    private var offers: [Provider] {
        matches.filter { provider in
            guard !office.connected.contains(provider) else { return false }
            let isOnThisMac = office.readiness[provider].map { $0 != .notInstalled } ?? false
            return !search.text.isEmpty || isOnThisMac
        }
    }

    private var offerTitle: String {
        "Add " + offers.map(\.displayName).joined(separator: " and ")
    }

    private func close() {
        office.problem = nil
        dismiss()
    }
}

private struct ToolRow: View {
    let provider: Provider
    @ObservedObject var office: Office

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(provider.displayName).font(.headline)
                Text(status).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            if office.connected.contains(provider) {
                Button("Remove") { office.remove(provider) }
            } else {
                Button("Add") { office.add(provider) }
            }
        }
    }

    private var status: String {
        if office.connected.contains(provider) {
            let trustReminder = provider == .codex ? " If no blob appears, type /hooks in Codex and trust the Blobhaus hooks." : ""
            return "Added. Its agents show up as blobs. Restart any that are already running." + trustReminder
        }
        switch office.readiness[provider] {
        case .ready: return "\(subscription) Ready on this Mac."
        case .signedOut: return "\(subscription) Adding it opens the sign-in page."
        case .notInstalled: return "\(subscription) Adding it installs it first, then opens the sign-in page."
        case nil: return subscription
        }
    }

    private var subscription: String {
        switch provider {
        case .claude: return "Uses your Claude subscription."
        case .codex: return "Uses your ChatGPT subscription."
        case .openCode: return "Uses any model you choose."
        }
    }
}
