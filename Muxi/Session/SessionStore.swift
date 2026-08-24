import Foundation

/// Owns the live sessions. They stay resident for as long as the app runs, which
/// is what the home screen and the session grid render from.
@MainActor
final class SessionStore: ObservableObject {
    @Published private(set) var sessions: [TerminalSession] = []
    /// The session the user is looking at — the only one reconnected on return.
    @Published var displayed: TerminalSession.ID?
    /// The session the terminal is open over, if any. The terminal is presented
    /// above the tab bar rather than inside a tab, so this is what asks for it: any
    /// tab can put a session on screen without first sending the user to Sessions.
    @Published var presented: TerminalSession?

    private let makeSession: (ConnectionProfile) -> TerminalSession

    init(makeSession: ((ConnectionProfile) -> TerminalSession)? = nil) {
        self.makeSession = makeSession ?? { profile in
            let stored = UserDefaults.standard.integer(forKey: SettingsKey.scrollbackRows)
            return TerminalSession(
                profile: profile,
                scrollbackRows: stored > 0 ? stored : SettingsDefault.scrollbackRows
            )
        }
    }

    @discardableResult
    func start(_ profile: ConnectionProfile) -> TerminalSession {
        let session = makeSession(profile)
        sessions.append(session)
        displayed = session.id
        return session
    }

    func session(_ id: TerminalSession.ID?) -> TerminalSession? {
        guard let id else { return nil }
        return sessions.first { $0.id == id }
    }

    /// Opens the terminal on a session that already exists.
    func present(_ session: TerminalSession) {
        displayed = session.id
        presented = session
    }

    func close(_ session: TerminalSession) {
        session.disconnect()
        sessions.removeAll { $0 === session }
        if presented === session {
            presented = nil
        }
        if displayed == session.id {
            displayed = sessions.last?.id
        }
    }

    /// Called when the list of sessions comes back into view. The window count is
    /// asked for here rather than when a card first appears, because a card
    /// appears while its session is still connecting and tmux has nothing to say
    /// until it is up.
    func refreshPreviews() async {
        for session in sessions {
            session.refreshPreview()
            await session.refreshTmuxWindows()
        }
    }

    func enterBackground() {
        for session in sessions {
            session.enterBackground()
        }
    }

    /// Only the session on screen reconnects. Reconnecting the rest would stack
    /// up authentication prompts for sessions the user cannot even see.
    func returnToForeground() {
        for session in sessions {
            session.returnToForeground()
        }
        guard let session = session(displayed), session.state == .disconnected else { return }
        Task { await session.connect() }
    }
}
