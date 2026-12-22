import SwiftUI

struct OfficeWindow: View {
    @ObservedObject var office: Office

    var body: some View {
        RoomView(office: office)
            .frame(minWidth: 760, minHeight: 540)
            .toolbar {
                Button("New Agent", systemImage: "plus") { office.sheet = .newAgent }
                    .help("Start an agent in Terminal")
                Button("Connections", systemImage: "cable.connector") { office.sheet = .connections }
                    .help("Choose which agents show up as blobs")
                Button("Play Demo", systemImage: "play") { office.playDemo() }
                    .help("Watch a pretend work day")
            }
            .sheet(item: $office.sheet) { sheet in
                switch sheet {
                case .newAgent: NewAgentSheet(office: office)
                case .connections: ConnectionsSheet(office: office)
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
