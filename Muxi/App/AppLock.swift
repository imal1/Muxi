import LocalAuthentication
import SwiftUI

/// The door on the app itself. It covers the screen and nothing else: sessions
/// keep their connections while it is up, so declining the check costs the user
/// their view of a session and not the session.
///
/// The real boundary is the access control on the key items in `SSHKeyStore` —
/// this is the visible half, and on its own it would be a curtain.
@MainActor
final class AppLock: ObservableObject {
    @Published private(set) var isLocked: Bool
    /// What the last check said, so the lock screen can explain itself rather
    /// than sit there with a button that appears to do nothing.
    @Published private(set) var failure: String?

    private let policy: LAPolicy
    private var isChecking = false

    init() {
        // Device owner authentication is Face ID with the passcode behind it, so a
        // phone with no biometry enrolled is asked for the passcode instead.
        policy = .deviceOwnerAuthentication
        isLocked = UserDefaults.standard.bool(forKey: SettingsKey.appLock)
    }

    /// Leaving the app re-arms the lock. Nothing is torn down: the terminal is
    /// still connected behind the cover when the user comes back.
    func enterBackground() {
        guard UserDefaults.standard.bool(forKey: SettingsKey.appLock) else { return }
        isLocked = true
    }

    func unlockIfNeeded() async {
        guard UserDefaults.standard.bool(forKey: SettingsKey.appLock) else {
            isLocked = false
            return
        }
        guard isLocked, !isChecking else { return }

        // A device that can neither scan nor ask for a passcode cannot be asked at
        // all. Staying locked there would lock the user out of their own app.
        let context = LAContext()
        guard context.canEvaluatePolicy(policy, error: nil) else {
            isLocked = false
            return
        }

        isChecking = true
        defer { isChecking = false }
        do {
            let locale = AppLanguage.stored.locale
            let passed = try await context.evaluatePolicy(
                policy,
                localizedReason: String(localized: "Unlock Muxi", in: locale)
            )
            isLocked = !passed
            failure = passed ? nil : String(localized: "The check did not pass.", in: locale)
        } catch {
            failure = error.localizedDescription
        }
    }
}

/// What is on screen while the lock is up. It says which app it is — a bare
/// prompt over a blank screen reads as a crash — and offers the check again.
struct LockScreenView: View {
    let theme: TerminalTheme
    let failure: String?
    let unlock: () -> Void

    @Environment(\.languageMetrics) private var metrics

    var body: some View {
        VStack(spacing: 14) {
            DesignIcon(glyph: .keys, size: 34, strokeWidth: 1.6, color: Color(theme.ink3))
            Text("Muxi is locked")
                .font(Design.text(metrics.card, .semibold))
                .foregroundStyle(Color(theme.ink))
            if let failure {
                Text(verbatim: failure)
                    .font(Design.text(metrics.caption))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color(theme.ink3))
                    .padding(.horizontal, 46)
            }
            Button("Unlock", action: unlock)
                .buttonStyle(DesignButtonStyle(kind: .primary, theme: theme))
                .padding(.horizontal, 46)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(theme.paper))
    }
}
