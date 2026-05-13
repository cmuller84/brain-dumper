import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("anthropic_api_key") private var apiKey: String = ""
    @State private var showKey = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if showKey {
                        TextField("sk-ant-…", text: $apiKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } else {
                        SecureField("sk-ant-…", text: $apiKey)
                    }
                    Toggle("Show key", isOn: $showKey)
                } header: {
                    Text("Anthropic API Key")
                } footer: {
                    Text("Stored on this device only (UserDefaults). Get a key at console.anthropic.com.")
                }

                Section {
                    Link("Anthropic Console", destination: URL(string: "https://console.anthropic.com")!)
                }

                Section {
                    Text("Brain Dumper v0.1")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    SettingsView()
}
