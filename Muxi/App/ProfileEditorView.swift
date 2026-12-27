import SwiftUI

/// One screen, not a stack of sub-pages: the core fields, then the choices, then
/// tmux and environment, with the actions fixed at the foot where the design puts
/// them.
struct ProfileEditorView: View {
    @State var profile: ConnectionProfile
    let theme: TerminalTheme
    let onSave: (ConnectionProfile) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.languageMetrics) private var metrics
    @State private var portText: String
    @State private var environmentPairs: [EnvironmentPair]
    /// Read once: the Keychain is not something to query on every redraw, and the
    /// keys screen is not reachable from here without leaving this one.
    @State private var keys: [SSHKey] = SSHKeyStore.shared.keys

    init(profile: ConnectionProfile, theme: TerminalTheme, onSave: @escaping (ConnectionProfile) -> Void) {
        self.theme = theme
        _profile = State(initialValue: profile)
        _portText = State(initialValue: String(profile.port))
        _environmentPairs = State(initialValue: profile.environment
            .sorted { $0.key < $1.key }
            .map { EnvironmentPair(name: $0.key, value: $0.value) })
        self.onSave = onSave
    }

    private var canSave: Bool { !profile.host.isEmpty && !profile.username.isEmpty }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        fields
                            .padding(.bottom, 20)

                        SectionHeader(title: "Credential", theme: theme)
                            .padding(.bottom, 9)
                        DesignSegmentedControl(
                            theme: theme,
                            selection: $profile.credential,
                            options: CredentialKind.allCases.map { ($0, $0.label) },
                            // Choosing a key when there is no key to choose would only
                            // produce a profile that cannot connect.
                            isEnabled: { $0.isAvailable && ($0 != .privateKey || !keys.isEmpty) }
                        )
                        .padding(.bottom, 9)
                        .onChange(of: profile.credential) { _ in
                            if profile.credential == .privateKey, profile.keyID == nil {
                                profile.keyID = keys.first?.id
                            }
                        }
                        keyRow
                            .padding(.bottom, 20)

                        SectionHeader(title: "Transport", theme: theme)
                            .padding(.bottom, 9)
                        DesignSegmentedControl(
                            theme: theme,
                            selection: $profile.transportKind,
                            options: TransportKind.allCases.map { ($0, $0.label) },
                            monospaced: true,
                            isEnabled: { $0.isAvailable }
                        )
                        .padding(.bottom, 8)
                        note("Mosh takes its own transport, and it is not built yet. SSH is the only choice the app can honour.")
                            .padding(.bottom, 20)

                        tmux
                            .padding(.bottom, 20)

                        SectionHeader(title: "Environment", theme: theme)
                            .padding(.bottom, 9)
                        environment
                            .padding(.bottom, 22)
                    }
                    .padding(.horizontal, 18)
                }

                actions
            }
            .background(Color(theme.paper))
            .navigationTitle(Text(localized: profile.host.isEmpty ? "New host" : profile.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sessions") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!canSave)
                }
            }
        }
    }

    // MARK: Cards

    private var fields: some View {
        DesignCard(theme: theme, cornerRadius: 13, padding: EdgeInsets()) {
            VStack(spacing: 0) {
                field("Name", text: $profile.name)
                DesignHairline(theme: theme)
                field("Host", text: $profile.host)
                DesignHairline(theme: theme)
                field("Port", text: $portText, keyboard: .numberPad)
                DesignHairline(theme: theme)
                field("User", text: $profile.username)
                DesignHairline(theme: theme)
                // No counterpart in the design's four-row card, and needed: the
                // app authenticates by password.
                DesignRow(theme: theme, label: "Password", minHeight: 48) {
                    SecureField("", text: $profile.password)
                        .accessibilityIdentifier("profile.password")
                        .font(Design.mono(14, .medium))
                        .foregroundStyle(Color(theme.ink))
                }
            }
        }
    }

    private func field(_ label: String, text: Binding<String>, keyboard: UIKeyboardType = .default) -> some View {
        DesignRow(theme: theme, label: label, minHeight: 48) {
            TextField("", text: text)
                .accessibilityIdentifier("profile.\(label.lowercased())")
                .font(Design.mono(14, .medium))
                .foregroundStyle(Color(theme.ink))
                .keyboardType(keyboard)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
    }

    /// The design shows the selected key with its fingerprint. It is a menu when
    /// there is something to choose between, and a sentence pointing at the keys
    /// screen when there is not.
    private var keyRow: some View {
        DesignCard(theme: theme, cornerRadius: 13, padding: EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14)) {
            Menu {
                ForEach(keys) { key in
                    Button(key.name) { profile.keyID = key.id }
                }
            } label: {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        keyName
                            .font(Design.mono(13.5, .medium))
                            .foregroundStyle(Color(theme.ink))
                        keyDetail
                            .font(Design.mono(11))
                            .foregroundStyle(Color(theme.ink3))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    Spacer(minLength: 0)
                    Text(verbatim: "›")
                        .font(Design.text(15))
                        .foregroundStyle(Color(theme.ink3))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(keys.isEmpty)
        }
        // A key that is not being used should not look like a live choice, and
        // there is nothing to choose from when no key exists.
        .opacity(profile.credential == .privateKey && !keys.isEmpty ? 1 : 0.5)
    }

    private var selectedKey: SSHKey? {
        profile.keyID.flatMap { id in keys.first { $0.id == id } }
    }

    /// A key's own name and its fingerprint are the host's words; the two
    /// stand-ins for a missing key are this app's.
    private var keyName: Text {
        selectedKey.map { Text(verbatim: $0.name) } ?? Text("No key")
    }

    private var keyDetail: Text {
        selectedKey.map { Text(verbatim: $0.fingerprint) } ?? Text("Generate one in Keys and credentials")
    }

    private var tmux: some View {
        DesignCard(theme: theme, cornerRadius: 13, padding: EdgeInsets()) {
            VStack(spacing: 0) {
                DesignRow(theme: theme, minHeight: 50, spacing: 12) {
                    Text("Attach tmux automatically")
                        .font(Design.text(metrics.label))
                        .foregroundStyle(Color(theme.ink))
                    Spacer(minLength: 0)
                    Toggle("", isOn: $profile.attachesTmux)
                        .accessibilityIdentifier("profile.tmux")
                        .labelsHidden()
                        .tint(Color(theme.accent))
                }
                DesignHairline(theme: theme)
                DesignRow(theme: theme, label: "session", labelWidth: 78, minHeight: 48) {
                    TextField("", text: $profile.tmuxSession)
                        .accessibilityIdentifier("profile.tmuxSession")
                        .font(Design.mono(13.5, .medium))
                        .foregroundStyle(Color(theme.ink))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                DesignHairline(theme: theme)
                DesignRow(theme: theme, minHeight: 50, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Keep the connection in the background")
                            .font(Design.text(metrics.label))
                            .foregroundStyle(Color(theme.ink))
                        Text("Set for every session, not per host — see ADR-0001")
                            .font(Design.text(metrics.sub))
                            .foregroundStyle(Color(theme.ink3))
                    }
                    Spacer(minLength: 0)
                    Toggle("", isOn: .constant(true))
                        .labelsHidden()
                        .tint(Color(theme.accent))
                        .disabled(true)
                }
                .opacity(0.5)
            }
        }
    }

    private var environment: some View {
        SunkenBlock(theme: theme, fontSize: 12, lineHeight: 1.75) {
            VStack(alignment: .leading, spacing: 4) {
                ForEach($environmentPairs) { $pair in
                    HStack(spacing: 0) {
                        TextField("NAME", text: $pair.name)
                            .foregroundStyle(Color(theme.color(.ansi(4))))
                            .fixedSize()
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        Text(verbatim: "=")
                            .foregroundStyle(Color(theme.ink2))
                        TextField("value", text: $pair.value)
                            .foregroundStyle(Color(theme.ink2))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        Button {
                            environmentPairs.removeAll { $0.id == pair.id }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 10))
                                .foregroundStyle(Color(theme.ink3))
                                .padding(.leading, 6)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Remove \(pair.name)")
                    }
                }

                Button("+ Add variable") {
                    environmentPairs.append(EnvironmentPair(name: "", value: ""))
                }
                .font(Design.mono(12))
                .foregroundStyle(Color(theme.ink3))
                .buttonStyle(.plain)
            }
        }
    }

    private var actions: some View {
        HStack(spacing: 9) {
            // "Save and connect" in the design. The editor saves and closes; the
            // home screen is what starts a session, so the label says only what
            // the button does.
            Button("Save") { save() }
                .buttonStyle(DesignButtonStyle(kind: .primary, theme: theme))
                .disabled(!canSave)
                .opacity(canSave ? 1 : 0.4)

            // Disabled: a test would have to open a real connection, and the only
            // place that can do so is the session the home screen starts.
            Button("Test") {}
                .buttonStyle(DesignButtonStyle(kind: .secondary, theme: theme, fillsWidth: false))
                .disabled(true)
                .opacity(0.4)
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .padding(.bottom, 12)
        // The action bar is chrome over the form scrolling beneath it, so it takes
        // the material the rest of the app's bars take rather than a hairline.
        .glassEffect(.regular, in: .rect(cornerRadius: 0))
    }

    private func note(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(Design.text(metrics.caption))
            .lineSpacing(Design.lineSpacing(size: metrics.caption, lineHeight: metrics.captionLineHeight))
            .foregroundStyle(Color(theme.ink3))
            .padding(.horizontal, 2)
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
