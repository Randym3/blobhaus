import BlobhausCore
import SwiftUI

struct OfficeWindow: View {
    @ObservedObject var office: Office
    @AppStorage(Preference.appearance) private var appearance = Appearance.dark
    @AppStorage(Preference.showsNames) private var showsNames = true
    @AppStorage(Preference.showsCode) private var showsCode = true
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        NavigationSplitView {
            Sidebar(office: office).navigationSplitViewColumnWidth(min: 230, ideal: 280, max: 420)
        } detail: {
            RoomView(office: office, options: stageOptions).frame(minWidth: 560, minHeight: 420)
        }
        .onAppear { appearance.apply() }
        .onChange(of: appearance) { _, chosen in chosen.apply() }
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

    private var stageOptions: StageOptions {
        var options = StageOptions()
        options.lighting = colorScheme == .dark ? .night : .day
        options.showsNames = showsNames
        options.showsCode = showsCode
        options.highlighted = office.selected
        return options
    }

    private var hasProblem: Binding<Bool> {
        Binding(get: { office.problem != nil && office.sheet == nil }, set: { if !$0 { office.problem = nil } })
    }
}
