import SwiftUI

/// Keys and credentials. Trust on first use is only worth something if the user can
/// see what was trusted and compare it against what the machine itself reports, so
/// the known hosts are the half of this screen that carries real data.
struct KnownHostsView: View {
    let theme: TerminalTheme
    var store = KnownHostStore.shared

    @Environment(\.dismiss) private var dismiss
    @State private var hosts: [KnownHost] = []
    @State private var pendingRemoval: KnownHost?

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Keys and credentials", backTitle: "Sessions", theme: theme, back: { dismiss() })

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    inventory
                        .padding(.bottom, 14)

                    actions
                        .padding(.bottom, 20)

                    SectionHeader(title: "Known hosts", theme: theme)
                        .padding(.bottom, 9)

                    knownHosts
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
        }
        .background(Color(theme.paper))
        .alert(
            "Remove this host?",
            isPresented: Binding(get: { pendingRemoval != nil }, set: { if !$0 { pendingRemoval = nil } })
        ) {
            Button("Cancel", role: .cancel) { pendingRemoval = nil }
            Button("Remove", role: .destructive) {
                if let pendingRemoval {
                    store.forget(pendingRemoval)
                }
                pendingRemoval = nil
                hosts = store.hosts
            }
        } message: {
            Text("The next connection to it will be trusted on sight, as if for the first time.")
        }
        .onAppear { hosts = store.hosts }
    }

    /// The design leads with the user's own keys. The app has none: no generation,
    /// no import, no Keychain storage, no private key authentication. An empty card
    /// that says why is the honest version of this block — a fabricated key would
    /// be worse than no card at all.
    private var inventory: some View {
        DesignCard(theme: theme, cornerRadius: 13, padding: EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14)) {
            VStack(alignment: .leading, spacing: 5) {
                Text("No keys")
                    .font(Design.mono(14, .medium))
                    .foregroundStyle(Color(theme.ink))
                Text("Muxi authenticates by password. Key generation, import and Keychain storage are not built yet, so there is nothing to list here.")
                    .font(Design.text(11.5))
                    .lineSpacing(Design.lineSpacing(size: 11.5, lineHeight: 1.5))
                    .foregroundStyle(Color(theme.ink3))
            }
        }
    }

    private var actions: some View {
        HStack(spacing: 8) {
            // Both need the key material the app does not have.
            Button("Import") {}
                .buttonStyle(DesignButtonStyle(kind: .secondary, theme: theme, minHeight: 46))
            Button("Generate a key") {}
                .buttonStyle(DesignButtonStyle(kind: .primary, theme: theme, minHeight: 46))
        }
        .disabled(true)
        .opacity(0.5)
    }

    private var knownHosts: some View {
        SunkenBlock(theme: theme, fontSize: 11, lineHeight: 1.8) {
            VStack(alignment: .leading, spacing: 0) {
                if hosts.isEmpty {
                    Text("No hosts trusted yet.")
                        .foregroundStyle(Color(theme.ink3))
                }

                ForEach(hosts) { host in
                    HStack(alignment: .top, spacing: 6) {
                        VStack(alignment: .leading, spacing: 0) {
                            HStack(spacing: 6) {
                                Text("\(host.host):\(host.port)")
                                    .foregroundStyle(Color(theme.ink3))
                                Text(host.keyType)
                                    .foregroundStyle(Color(theme.ink2))
                            }
                            Text(host.fingerprint)
                                .foregroundStyle(Color(theme.ink2))
                                .textSelection(.enabled)
                        }

                        Spacer(minLength: 0)

                        Button {
                            pendingRemoval = host
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 10))
                                .foregroundStyle(Color(theme.ink3))
                                .padding(4)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Remove \(host.host)")
                    }
                }
            }
        }
    }
}
