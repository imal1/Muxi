import SwiftUI

/// One screen, not a stack of sub-pages: the core fields, then the choices, then
/// tmux and environment.
struct ProfileEditorView: View {
    @State var profile: ConnectionProfile
    let theme: TerminalTheme
    let onSave: (ConnectionProfile) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var portText: String
    @State private var environmentPairs: [EnvironmentPair]

    init(profile: ConnectionProfile, theme: TerminalTheme, onSave: @escaping (ConnectionProfile) -> Void) {
        self.theme = theme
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
                    // Visible, so the shape of the app is honest, but not
                    // selectable: the transport cannot use them yet.
                    OptionRow(options: CredentialKind.allCases, selection: $profile.credential)
                    Text("Private key and agent credentials arrive with Keychain storage.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    NavigationLink("Known hosts") {
                        KnownHostsView(theme: theme, embedded: true)
                    }
                }

                Section("Transport") {
                    OptionRow(options: TransportKind.allCases, selection: $profile.transportKind)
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

/// A choice where some options exist but cannot be picked yet. A segmented
/// picker cannot disable one of its segments, so this is spelt out.
struct OptionRow<Option: SelectableOption>: View {
    let options: [Option]
    @Binding var selection: Option

    var body: some View {
        HStack(spacing: 6) {
            ForEach(options) { option in
                Button {
                    selection = option
                } label: {
                    Text(option.label)
                        .font(.system(size: 13))
                        .frame(maxWidth: .infinity, minHeight: 30)
                        .background(
                            selection == option ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.08),
                            in: RoundedRectangle(cornerRadius: 7)
                        )
                }
                .buttonStyle(.plain)
                .disabled(!option.isAvailable)
                .opacity(option.isAvailable ? 1 : 0.4)
            }
        }
    }
}

protocol SelectableOption: Hashable, Identifiable {
    var label: String { get }
    var isAvailable: Bool { get }
}

extension CredentialKind: SelectableOption {}
extension TransportKind: SelectableOption {}

private struct EnvironmentPair: Identifiable {
    let id = UUID()
    var name: String
    var value: String
}
