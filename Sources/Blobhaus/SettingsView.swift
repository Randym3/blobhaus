import BlobhausConnections
import BlobhausCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var office: Office
    @ObservedObject var talk: ChatBoard
    @AppStorage(Preference.appearance) private var appearance = Appearance.dark
    @AppStorage(Preference.showsNames) private var showsNames = true
    @AppStorage(Preference.showsCode) private var showsCode = true

    var body: some View {
        Form {
            Section("Room") {
                Picker("Appearance", selection: $appearance) {
                    ForEach(Appearance.allCases) { Text($0.title).tag($0) }
                }
                Toggle("Show names above blobs", isOn: $showsNames)
                Toggle("Let code sprinkle out of laptops", isOn: $showsCode)
            }
            Section("Tools") {
                ForEach(Provider.allCases, id: \.self) { ToolRow(provider: $0, office: office) }
            }
            Section {
                ForEach(Provider.allCases, id: \.self) { provider in
                    ForEach(Level.allCases, id: \.self) { level in
                        TextField("\(provider.displayName), \(level.rawValue)", text: model(provider, level), prompt: Text("The tool's own choice"))
                    }
                }
                Button("Use the Usual Models") { talk.menu = .usual }.disabled(talk.menu == .usual)
            } header: {
                Text("Models for the chat's work")
            } footer: {
                Text("The lead rates each piece as light, standard, or deep. If your subscription doesn't have a model, the tool's own choice steps in.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 480, height: 640)
        .onAppear { office.checkTools() }
    }

    private func model(_ provider: Provider, _ level: Level) -> Binding<String> {
        Binding(get: { talk.menu[provider, level] ?? "" }, set: { talk.menu[provider, level] = $0 })
    }
}
