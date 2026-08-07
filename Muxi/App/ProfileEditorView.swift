import SwiftUI

/// One screen, not a stack of sub-pages: the core fields, then the choices, then
/// tmux and environment.
struct ProfileEditorView: View {
    @State var profile: ConnectionProfile
    let onSave: (ConnectionProfile) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var portText: String
    @State private var environmentPairs: [EnvironmentPair]

    init(profile: ConnectionProfile, onSave: @escaping (ConnectionProfile) -> Void) {
        _profile = State(initialValue: profile)
        _portText = State(initialValue: String(profile.port))
        _environmentPairs = State(initialValue: profile.environment
            .sorted { $0.key < $1.key }
            .map { EnvironmentPair(name: $0.key, value: $0.value) })
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Host") {
                    TextField("Name", text: $profile.name)
                    TextField("Address", text: $profile.host)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Port", text: $portText)
                        .keyboardType(.numberPad)
                    TextField("User", text: $profile.username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Password", text: $profile.password)
                }

                Section("Credential") {
                    Picker("Credential", selection: $profile.credential) {
                        ForEach(CredentialKind.allCases) { kind in
                            Text(kind.label).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: profile.credential) { _, kind in
                        // Nothing the transport cannot use may be chosen.
                        if !kind.isAvailable {
                            profile.credential = .password
                        }
                    }
                    Text("Private key and agent credentials arrive with Keychain storage.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Transport") {
                    Picker("Transport", selection: $profile.transportKind) {
                        ForEach(TransportKind.allCases) { kind in
                            Text(kind.label).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: profile.transportKind) { _, kind in
                        if !kind.isAvailable {
                            profile.transportKind = .ssh
                        }
                    }
                }

                Section("tmux") {
                    Toggle("Attach on connect", isOn: $profile.attachesTmux)
                }

                Section("Environment") {
                    ForEach($environmentPairs) { $pair in
                        HStack {
                            TextField("NAME", text: $pair.name)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                            Text("=")
                                .foregroundStyle(.secondary)
                            TextField("value", text: $pair.value)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                    }
                    .onDelete { environmentPairs.remove(atOffsets: $0) }

                    Button("Add variable") {
                        environmentPairs.append(EnvironmentPair(name: "", value: ""))
                    }
                }
            }
            .navigationTitle(profile.host.isEmpty ? "New host" : profile.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(profile.host.isEmpty || profile.username.isEmpty)
                }
            }
        }
    }

    private func save() {
        var edited = profile
        edited.port = Int(portText) ?? 22
        edited.environment = Dictionary(
            environmentPairs
                .filter { !$0.name.isEmpty }
                .map { ($0.name, $0.value) },
            uniquingKeysWith: { _, last in last }
        )
        onSave(edited)
        dismiss()
    }
}

private struct EnvironmentPair: Identifiable {
    let id = UUID()
    var name: String
    var value: String
}
