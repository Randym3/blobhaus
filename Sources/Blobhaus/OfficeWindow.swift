import BlobhausCore
import SwiftUI

struct OfficeWindow: View {
    @ObservedObject var office: Office
    @ObservedObject var arcade: Arcade
    @ObservedObject var board: TaskBoard
    @ObservedObject var chat: ChatBoard
    @AppStorage(Preference.showsChat) private var showsChat = true
    @AppStorage(Preference.appearance) private var appearance = Appearance.dark
    @AppStorage(Preference.showsNames) private var showsNames = true
    @AppStorage(Preference.showsCode) private var showsCode = true
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        NavigationSplitView {
            Sidebar(office: office, arcade: arcade, board: board).navigationSplitViewColumnWidth(min: 230, ideal: 280, max: 420)
        } detail: {
            if arcade.isOutside {
                QuestView(office: office, lighting: roomOptions.lighting).frame(minWidth: 560, minHeight: 420)
            } else {
                HSplitView {
                    RoomView(office: office, options: roomOptions).frame(minWidth: 480, minHeight: 420)
                    if let task = board.current {
                        TaskPanel(task: task, board: board, office: office, talk: chat).frame(minWidth: 380, idealWidth: 460)
                    } else if showsChat {
                        ChatPanel(office: office, board: board, talk: chat).frame(minWidth: 380, idealWidth: 460)
                    }
                }
            }
        }
        .onAppear { appearance.apply() }
        .onChange(of: appearance) { _, chosen in chosen.apply() }
        .sheet(item: $office.sheet) { sheet in
            switch sheet {
            case .newAgent: NewAgentSheet(office: office, board: board)
            case .addTools: AddToolsSheet(office: office)
            case .memory: MemorySheet(library: office.library)
            case .shop: ShopSheet(arcade: arcade)
            case .enemies: EnemyListSheet(arcade: arcade)
            }
        }
        .alert("Something went wrong", isPresented: hasProblem) {
            Button("OK") { forgetProblem() }
        } message: {
            Text(office.problem ?? arcade.problem ?? "")
        }
    }

    private var roomOptions: RoomOptions {
        var options = RoomOptions()
        options.lighting = colorScheme == .dark ? .night : .day
        options.showsNames = showsNames
        options.showsCode = showsCode
        options.highlighted = office.selected
        options.beacon = arcade.beacon
        return options
    }

    private var hasProblem: Binding<Bool> {
        Binding(
            get: { (office.problem != nil || arcade.problem != nil) && office.sheet == nil },
            set: { if !$0 { forgetProblem() } }
        )
    }

    private func forgetProblem() {
        office.problem = nil
        arcade.problem = nil
    }
}
