import XCTest
@testable import Muxi

/// The terminal is presented over the tab bar rather than inside a tab, so the
/// store — not a view's local state — is what says a session is on screen. Any tab
/// can put one there.
@MainActor
final class SessionStoreTests: XCTestCase {
    private func makeStore() -> SessionStore {
        SessionStore { profile in TerminalSession(profile: profile, makeTransport: { FakeTransport() }) }
    }

    private var profile: ConnectionProfile {
        ConnectionProfile(host: "nas-home", port: 22, username: "im", password: "")
    }

    func testPresentingMarksTheSessionDisplayed() {
        let store = makeStore()
        let session = store.start(profile)
        let other = store.start(profile)
        XCTAssertEqual(store.displayed, other.id)

        store.present(session)

        XCTAssertIdentical(store.presented, session)
        XCTAssertEqual(store.displayed, session.id)
    }

    /// Closing the session the terminal is open on has to take the terminal with
    /// it; leaving it presented would keep a cover over a session that no longer
    /// exists.
    func testClosingThePresentedSessionClosesTheTerminal() {
        let store = makeStore()
        let session = store.start(profile)
        store.present(session)

        store.close(session)

        XCTAssertNil(store.presented)
        XCTAssertTrue(store.sessions.isEmpty)
    }

    func testClosingAnotherSessionLeavesTheTerminalOpen() {
        let store = makeStore()
        let shown = store.start(profile)
        let background = store.start(profile)
        store.present(shown)

        store.close(background)

        XCTAssertIdentical(store.presented, shown)
    }
}
