import SwiftUI

@main
struct BlobhausApp: App {
    @StateObject private var office = Office()

    var body: some Scene {
        Window("Blobhaus", id: "office") {
            OfficeWindow(office: office)
        }
        .defaultSize(width: 1380, height: 820)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Agent…") { office.sheet = .newAgent }
                    .keyboardShortcut("n")
                Button("Add ChatGPT, Claude, or OpenCode…") { office.sheet = .addTools }
                    .keyboardShortcut("k")
                Button("Play Demo") { office.playDemo() }
                    .keyboardShortcut("d")
            }
        }

        Settings { SettingsView(office: office) }
    }
}
