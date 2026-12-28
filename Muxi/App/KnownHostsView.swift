import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Keys and credentials. Trust on first use is only worth something if the user can
/// see what was trusted and compare it against what the machine itself reports, so
/// the known hosts are the half of this screen that carries real data.
struct KnownHostsView: View {
    let theme: TerminalTheme
    var store = KnownHostStore.shared
    var keyStore = SSHKeyStore.shared

    @Environment(ProfileStore.self) private var profiles
    @Environment(\.languageMetrics) private var metrics
    @Environment(\.locale) private var locale
    @State private var hosts: [KnownHost] = []
    @State private var keys: [SSHKey] = []
    @State private var pendingRemoval: KnownHost?
    @State private var pendingKeyRemoval: SSHKey?
    @State private var failure: String?
    @State private var importing = false
    /// The key just made, waiting to be told it is only half done.
    @State private var generated: SSHKey?

    var body: some View {
        VStack(spacing: 0) {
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
        .navigationTitle(Text("Keys and credentials"))
        .navigationBarTitleDisplayMode(.inline)
        .alert(
            "Remove the saved fingerprint?",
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
            Text("Your host profile will be kept. Muxi will trust the key it receives on the next connection.")
        }
        .alert(
            "Delete this key?",
            isPresented: Binding(get: { pendingKeyRemoval != nil }, set: { if !$0 { pendingKeyRemoval = nil } })
        ) {
            Button("Cancel", role: .cancel) { pendingKeyRemoval = nil }
            Button("Delete", role: .destructive) {
                if let pendingKeyRemoval {
                    keyStore.delete(pendingKeyRemoval)
                    profiles.forgetKey(pendingKeyRemoval.id)
                }
                pendingKeyRemoval = nil
                keys = keyStore.keys
            }
        } message: {
            Text("The private half is erased from this device and cannot be recovered. Hosts holding its public half will no longer let it in.")
        }
        .alert("Could not add the key", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
            Button("OK", role: .cancel) { failure = nil }
        } message: {
            Text(verbatim: failure ?? "")
        }
        // Half of a rotation is the app's, and the app says so rather than
        // leaving the user to find out that the key it made reaches nothing.
        .alert(
            "The host does not have this key yet",
            isPresented: Binding(get: { generated != nil }, set: { if !$0 { generated = nil } })
        ) {
            Button("Copy public key") {
                UIPasteboard.general.string = generated?.publicKeyLine
                generated = nil
            }
            Button("Later", role: .cancel) { generated = nil }
        } message: {
            Text("Muxi cannot install it for you. Add the public half to ~/.ssh/authorized_keys on the host yourself, then pick this key on the Profile.")
        }
        // The private half, which is the file with no .pub on the end. The type
        // is `.data`: an OpenSSH key file has no extension, so anything narrower
        // would grey out the very file being looked for.
        .fileImporter(isPresented: $importing, allowedContentTypes: [.data]) { result in
            importKey(result)
        }
        .onAppear {
            hosts = store.hosts
            keys = keyStore.keys
        }
    }

    /// The design leads with the user's own keys, one row each, divided by a
    /// hairline. With none stored the card says so in the same shape rather than
    /// vanishing.
    private var inventory: some View {
        DesignCard(theme: theme, cornerRadius: 13, padding: EdgeInsets()) {
            VStack(alignment: .leading, spacing: 0) {
                if keys.isEmpty {
                    empty
                }

                ForEach(Array(keys.enumerated()), id: \.element.id) { index, key in
                    if index > 0 {
                        DesignHairline(theme: theme)
                    }
                    keyRow(key)
                }
            }
        }
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("No keys")
                .font(Design.mono(14, .medium))
                .foregroundStyle(Color(theme.ink))
            Text("Generate one below and Muxi will sign with it instead of a password. The private half stays in this device's Keychain.")
                .font(Design.text(metrics.caption))
                .lineSpacing(Design.lineSpacing(size: metrics.caption, lineHeight: metrics.captionLineHeight))
                .foregroundStyle(Color(theme.ink3))
        }
        .padding(EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14))
    }

    private func keyRow(_ key: SSHKey) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                // A key's name, its type and its fingerprint are the host's words.
                Text(verbatim: key.name)
                    .font(Design.mono(14, .medium))
                    .foregroundStyle(Color(theme.ink))
                DesignChip(text: shortType(key), theme: theme, fontSize: 10)
                Spacer(minLength: 0)
                Text(verbatim: hostCount(key))
                    .font(Design.mono(11))
                    .foregroundStyle(Color(theme.ink3))
            }

            Text(verbatim: key.fingerprint)
                .font(Design.mono(11.5))
                .lineSpacing(Design.lineSpacing(size: 11.5, lineHeight: 1.5))
                .foregroundStyle(Color(theme.ink3))
                .textSelection(.enabled)
                .padding(.top, 5)

            HStack(spacing: 6) {
                Circle()
                    .fill(Color(theme.accent))
                    .frame(width: 5, height: 5)
                // The design says "Face ID unlock". The Keychain item is guarded by
                // the device passcode, not by a biometric prompt of its own, so the
                // line says what is true of it.
                Text("Stored in Keychain · this device only")
                    .font(Design.text(metrics.sub))
                    .foregroundStyle(Color(theme.ink2))
            }
            .padding(.top, 7)
        }
        .padding(EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14))
        .contentShape(Rectangle())
        .contextMenu {
            Button("Copy public key") {
                UIPasteboard.general.string = key.publicKeyLine
            }
            Button("Delete", role: .destructive) { pendingKeyRemoval = key }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: "\(key.name), \(shortType(key)), \(hostCount(key)), \(key.fingerprint)"))
    }

    /// `ssh-ed25519` is how the wire names it and how the row above the
    /// fingerprint would rather not read.
    private func shortType(_ key: SSHKey) -> String {
        key.keyType.hasPrefix("ssh-") ? String(key.keyType.dropFirst(4)) : key.keyType
    }

    /// A key is only worth anything to a host that has its public half, and the
    /// app cannot install it. Copying the `authorized_keys` line is the one step
    /// it can take, so it rides on the row's context menu — the design draws no
    /// control for it, and the menu is where this app's row actions already live.
    private func hostCount(_ key: SSHKey) -> String {
        let count = profiles.profiles.filter { $0.keyID == key.id }.count
        // The singular is its own key: English needs "1 host" where Chinese does
        // not care.
        return count == 1
            ? String(localized: "1 host", in: locale)
            : String(localized: "\(count) hosts", in: locale)
    }

    private var actions: some View {
        HStack(spacing: 8) {
            Button("Import") { importing = true }
                .buttonStyle(DesignButtonStyle(kind: .secondary, theme: theme, minHeight: 46))
            Button("Generate a key") {
                do {
                    generated = try keyStore.generate()
                    keys = keyStore.keys
                } catch {
                    failure = error.localizedDescription
                }
            }
            .buttonStyle(DesignButtonStyle(kind: .primary, theme: theme, minHeight: 46))
        }
    }

    /// The file keeps its own name, which is how a user with several keys tells
    /// them apart afterwards.
    private func importKey(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            // A file from the document picker is outside the app's container, and
            // reading it without this comes back empty.
            let opened = url.startAccessingSecurityScopedResource()
            defer { if opened { url.stopAccessingSecurityScopedResource() } }
            try keyStore.importKey(String(contentsOf: url, encoding: .utf8), name: url.lastPathComponent)
            keys = keyStore.keys
        } catch {
            failure = error.localizedDescription
        }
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
                                // Address, key type and fingerprint are the host's
                                // own and read the same in either language.
                                Text(verbatim: "\(host.host):\(host.port)")
                                    .foregroundStyle(Color(theme.ink3))
                                Text(verbatim: host.keyType)
                                    .foregroundStyle(Color(theme.ink2))
                            }
                            Text(verbatim: host.fingerprint)
                                .foregroundStyle(Color(theme.ink2))
                                .textSelection(.enabled)
                        }

                        Spacer(minLength: 0)

                        Button {
                            pendingRemoval = host
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Color(theme.ink3))
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Remove \(host.host)")
                        .accessibilityIdentifier("knownHost.remove.\(host.id)")
                    }
                }
            }
        }
    }
}
