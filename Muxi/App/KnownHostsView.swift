import SwiftUI

/// Trust on first use is only worth something if the user can see what was
/// trusted and compare it against what the machine itself reports.
struct KnownHostsView: View {
    let theme: TerminalTheme
    /// Reached from the home screen as a sheet, and from the profile editor as a
    /// push — which already has a navigation stack of its own.
    var embedded = false
    var store = KnownHostStore.shared

    @Environment(\.dismiss) private var dismiss
    @State private var hosts: [KnownHost] = []
    @State private var pendingRemoval: KnownHost?

    var body: some View {
        if embedded {
            list
        } else {
            NavigationStack {
                list
            }
        }
    }

    private var list: some View {
            List {
                ForEach(hosts) { host in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(host.host):\(host.port)")
                        Text(host.keyType)
                            .font(.caption)
                            .foregroundStyle(Color(theme.dimForeground))
                        Text(host.fingerprint)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(Color(theme.dimForeground))
                            .textSelection(.enabled)
                    }
                    .swipeActions {
                        Button("Remove", role: .destructive) {
                            pendingRemoval = host
                        }
                    }
                }

                if hosts.isEmpty {
                    Text("No hosts trusted yet.")
                        .foregroundStyle(Color(theme.dimForeground))
                }
            }
            .navigationTitle("Known hosts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !embedded {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
            }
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
}
