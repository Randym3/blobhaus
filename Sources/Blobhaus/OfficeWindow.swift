import SwiftUI

struct OfficeWindow: View {
    @ObservedObject var office: Office

    var body: some View {
        RoomView(office: office)
            .frame(minWidth: 760, minHeight: 540)
            .toolbar {
                Button("New Agent", systemImage: "plus") { office.sheet = .newAgent }
                    .help("Start an agent in Terminal")
                Button("Add Tools", systemImage: "person.badge.plus") { office.sheet = .addTools }
                    .help("Add ChatGPT, Claude, or OpenCode")
                Button("Play Demo", systemImage: "play") { office.playDemo() }
                    .help("Watch a pretend work day")
            }
            .sheet(item: $office.sheet) { sheet in
                switch sheet {
                case .newAgent: NewAgentSheet(office: office)
                case .addTools: AddToolsSheet(office: office)
                }
            }
            .alert("Something went wrong", isPresented: hasProblem) {
                Button("OK") { office.problem = nil }
            } message: {
                Text(office.problem ?? "")
            }
    }

    private var hasProblem: Binding<Bool> {
        Binding(get: { office.problem != nil && office.sheet == nil }, set: { if !$0 { office.problem = nil } })
    }
}
