import SwiftUI

@main
struct BlobhausApp: App {
    @StateObject private var office = Office()
    @AppStorage(Preference.showsChat) private var showsChat = true

    var body: some Scene {
        Window("Blobhaus", id: "office") {
            OfficeWindow(office: office, arcade: office.arcade, board: office.board, chat: office.chat)
        }
        .defaultSize(width: 1380, height: 820)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button(showsChat ? "Hide Chat" : "Show Chat") { showsChat.toggle() }
                    .keyboardShortcut("j")
                Button("New Task…") { office.sheet = .newAgent }
                    .keyboardShortcut("n")
                Button("Add ChatGPT, Claude, or OpenCode…") { office.sheet = .addTools }
                    .keyboardShortcut("k")
                Button("Memory…") { office.sheet = .memory }
                    .keyboardShortcut("y")
                Button("Play Demo") { office.playDemo() }
                    .keyboardShortcut("d")
            }
            CommandMenu("Game") {
                Button("Go Outside") { office.arcade.goOutside() }
                    .keyboardShortcut("g")
                Button("Go Home") { office.arcade.goHome() }
                    .keyboardShortcut("h", modifiers: [.command, .shift])
                Button("Shop…") { office.sheet = .shop }
                    .keyboardShortcut("b")
            }
            CommandMenu("Admin") {
                Button("Enemy List…") { office.sheet = .enemies }
                    .keyboardShortcut("e")
            }
        }

        Settings { SettingsView(office: office, talk: office.chat) }
    }
}
