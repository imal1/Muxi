import SwiftUI

struct ConnectionView: View {
    @State private var host = "localhost"
    @State private var port = "22"
    @State private var username = ""
    @State private var password = ""
    @State private var activeProfile: ConnectionProfile?

    var body: some View {
        Group {
            if let activeProfile {
                TerminalScreen(profile: activeProfile) {
                    self.activeProfile = nil
                }
            } else {
                form
            }
        }
        .preferredColorScheme(.dark)
    }

    private var form: some View {
        NavigationStack {
            Form {
                Section("SSH") {
                    TextField("Host", text: $host)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Port", text: $port)
                        .keyboardType(.numberPad)
                    TextField("User", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Password", text: $password)
                }

                Section {
                    Button("Connect") {
                        activeProfile = ConnectionProfile(
                            host: host.trimmingCharacters(in: .whitespacesAndNewlines),
                            port: Int(port) ?? 22,
                            username: username.trimmingCharacters(in: .whitespacesAndNewlines),
                            password: password
                        )
                    }
                    .disabled(host.isEmpty || username.isEmpty)
                }
            }
            .navigationTitle("Muxi")
        }
    }
}

private struct TerminalScreen: View {
    let profile: ConnectionProfile
    let disconnect: () -> Void
    @StateObject private var session = TerminalSession()

    var body: some View {
        ZStack(alignment: .topTrailing) {
            TerminalHostView(session: session)
                .ignoresSafeArea()

            Button("Disconnect", action: disconnect)
                .font(.system(size: 13, weight: .semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(.black.opacity(0.65), in: Capsule())
                .padding(12)
        }
        .task {
            await session.connect(profile)
        }
        .onDisappear {
            session.disconnect()
        }
    }
}
