import BlobhausCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var office: Office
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
        }
        .formStyle(.grouped)
        .frame(width: 480, height: 460)
        .onAppear { office.checkTools() }
    }
}
