import Foundation
import UIKit

enum SessionState: Equatable {
    case idle
    case connecting
    case connected
    case disconnected
    case failed(SessionFailure)

    var isLive: Bool { self == .connected }

    var isFailure: Bool {
        if case .failed = self { return true }
        return false
    }

    var label: String {
        switch self {
        case .idle: return "Not connected"
        case .connecting: return "Connecting"
        case .connected: return "Connected"
        case .disconnected: return "Disconnected"
        case .failed: return "Failed"
        }
    }
}

struct SessionFailure: Equatable {
    enum Kind {
        case authentication
        case hostKeyChanged
        case terminalRefused
        case other
    }

    var kind: Kind
    var summary: String
    /// The raw log. The failure screen shows it without asking.
    var detail: String

    init(_ error: Error) {
        detail = String(describing: error)
        switch error {
        case SSHTransportError.hostKeyChanged:
            kind = .hostKeyChanged
            summary = error.localizedDescription
        case SSHTransportError.pseudoTerminalRefused, SSHTransportError.shellRefused:
            kind = .terminalRefused
            summary = error.localizedDescription
        default:
            let described = error.localizedDescription
            if described.localizedCaseInsensitiveContains("auth") {
                kind = .authentication
                summary = "The host refused these credentials. It accepts a password for this account."
            } else {
                kind = .other
                summary = described
            }
        }
    }
}

@MainActor
final class TerminalSession: ObservableObject, Identifiable {
    let id = UUID()

    private let engine: TerminalEngine
    private let makeTransport: () -> TerminalTransport
    private let resizeDebounce: Duration
    /// How long the platform keeps scheduling the app after it leaves the
    /// foreground. Past this the connections are reclaimed; see ADR-0001.
    private let backgroundGrace: TimeInterval
    private var backgroundedAt: Date?
    private var backgroundTask = UIBackgroundTaskIdentifier.invalid
    private var transport: TerminalTransport?
    private weak var terminalView: TerminalView?
    private var currentWindow = TerminalWindowSize(cols: 80, rows: 24)
    private var pendingResize: Task<Void, Never>?
    private var graceExpiry: Task<Void, Never>?
    private var eventLoop: Task<Void, Never>?

    @Published private(set) var profile: ConnectionProfile
    @Published private(set) var state = SessionState.idle
    @Published private(set) var stages: [String] = []
    @Published private(set) var preview: [PreviewLine] = []
    @Published private(set) var connectedAt: Date?
    /// What the remote program set as the window title, shown as the path.
    @Published private(set) var remoteTitle: String?
    /// Stays empty until a transport that measures round trips exists. The
    /// sparkline draws a flat baseline from it rather than inventing values.
    @Published private(set) var latencySamples: [Double] = []
    /// How many windows the attached tmux session holds, once it has been asked.
    @Published private(set) var tmuxWindows: Int?
    /// Not published: it moves with every byte the host writes, and republishing
    /// at that rate would redraw the whole screen around the terminal. The one
    /// reader below is asked when the grid refreshes.
    private(set) var lastOutputAt: Date?
    /// Set by the remote program. Multi-line text written from the AI drawer is
    /// bracketed when it is on, so the shell does not run each line as it lands.
    @Published private(set) var bracketedPasteEnabled = false
    /// Set by the remote program (DECCKM); decides what the cursor keys send.
    /// Not published, for the same reason as `lastOutputAt`.
    private var applicationCursorKeys = false

    /// A shell that has stopped writing is sitting at a prompt. Read when the
    /// grid refreshes rather than on a timer — being told is worth less than not
    /// being interrupted.
    /// ponytail: quiet-output heuristic; a real answer needs the remote shell's
    /// job state, which nothing here can see.
    var isAwaitingInput: Bool {
        guard state == .connected, let lastOutputAt else { return false }
        return Date().timeIntervalSince(lastOutputAt) > 2
    }

    /// The directory the shell should start in, when the session was opened from
    /// somewhere that knows one — the Files tab. Written once, on connection.
    var openingDirectory: String?

    /// The Runbook being walked through, and how many of its steps have been
    /// written. Held by the session rather than the screen, so leaving the
    /// terminal and coming back finds the run where it was left.
    @Published private(set) var runbook: Runbook?
    @Published private(set) var runbookStep = 0

    /// A transport is built per connection rather than held, because a transport
    /// that has been disconnected cannot be reused.
    init(
        profile: ConnectionProfile,
        makeTransport: @escaping () -> TerminalTransport = { SSHTransport() },
        scrollbackRows: Int = 5000,
        resizeDebounce: Duration = .milliseconds(120),
        backgroundGrace: TimeInterval = 28
    ) {
        self.profile = profile
        self.engine = TerminalEngine(scrollbackRows: scrollbackRows)
        self.makeTransport = makeTransport
        self.resizeDebounce = resizeDebounce
        self.backgroundGrace = backgroundGrace
    }

    func attach(_ view: TerminalView) {
        terminalView = view
        view.inputSink = { [weak self] bytes in
            self?.write(bytes)
        }
        view.resizeSink = { [weak self] cols, rows in
            Task { @MainActor in
                self?.resize(cols: cols, rows: rows)
            }
        }
        view.titleSink = { [weak self] title in
            Task { @MainActor in
                self?.remoteTitle = title
            }
        }
        view.isDimmed = state != .connected && state != .connecting
        engine.snapshot { [weak self] snapshot in
            Task { @MainActor [weak self] in
                self?.deliver(snapshot)
            }
        }
    }

    func detach(_ view: TerminalView) {
        guard terminalView === view else { return }
        view.inputSink = nil
        view.resizeSink = nil
        terminalView = nil
    }

    func update(password: String) {
        profile.password = password
    }

    func connect() async {
        guard state != .connecting, state != .connected else { return }
        graceExpiry?.cancel()
        state = .connecting
        stages = []
        let transport = makeTransport()
        self.transport = transport

        eventLoop?.cancel()
        eventLoop = Task { [weak self] in
            for await event in transport.events {
                guard !Task.isCancelled else { return }
                self?.handle(event)
            }
        }

        do {
            try await transport.connect(profile, window: currentWindow)
        } catch {
            state = .failed(SessionFailure(error))
            self.transport = nil
        }
    }

    func write(_ bytes: [UInt8]) {
        let signpost = TerminalSignposts.begin("TerminalSession.transportWrite")
        defer { TerminalSignposts.end("TerminalSession.transportWrite", signpost) }

        transport?.write(TerminalInputEncoder.applyingCursorKeyMode(bytes, applicationCursorKeys: applicationCursorKeys))
    }

    // MARK: Runbooks

    func startRunbook(_ runbook: Runbook) {
        self.runbook = runbook
        runbookStep = 0
    }

    /// Writes one step and then waits. Whether it worked is not something the app
    /// can tell — a command's exit status is not on the wire and its output is on
    /// the screen — so nothing here reports a step as succeeded or failed. The
    /// user reads the terminal and taps again.
    func advanceRunbook() {
        guard let runbook, runbookStep < runbook.steps.count else { return }
        write(Array((runbook.steps[runbookStep] + "\r").utf8))
        runbookStep += 1
    }

    /// Ends the run and nothing else. What already ran, ran: the app has no idea
    /// what those commands did and will not pretend to undo them.
    func stopRunbook() {
        runbook = nil
        runbookStep = 0
    }

    func disconnect() {
        pendingResize?.cancel()
        pendingResize = nil
        graceExpiry?.cancel()
        graceExpiry = nil
        eventLoop?.cancel()
        eventLoop = nil
        transport?.disconnect()
        transport = nil
        connectedAt = nil
        tmuxWindows = nil
        state = .disconnected
        terminalView?.isDimmed = true
    }

    /// The buffer resizes at once so the screen is never stale, while the message
    /// to the host is debounced — the keyboard appearing, or a drag through font
    /// sizes, otherwise makes full-screen remote programs redraw on every step.
    func resize(cols: Int, rows: Int) {
        let next = TerminalWindowSize(cols: max(cols, 1), rows: max(rows, 1))
        guard next != currentWindow else { return }
        currentWindow = next
        pendingResize?.cancel()
        pendingResize = Task { [weak self, resizeDebounce] in
            try? await Task.sleep(for: resizeDebounce)
            guard !Task.isCancelled, let self else { return }
            self.transport?.resize(self.currentWindow)
        }
        engine.resize(cols: next.cols, rows: next.rows) { [weak self] snapshot in
            Task { @MainActor [weak self] in
                self?.deliver(snapshot)
            }
        }
    }

    func refreshPreview() {
        engine.tail(rows: 4) { [weak self] lines in
            Task { @MainActor [weak self] in
                self?.preview = lines
            }
        }
    }

    /// A short trip to another app leaves the session alone. The grace window is
    /// bought with a background task, because otherwise the app stops being
    /// scheduled within seconds and no timer here would fire at all. Past it the
    /// platform has reclaimed the connection anyway, so the session moves to
    /// disconnected and keeps its last screen — see ADR-0001.
    func enterBackground() {
        guard state == .connected else { return }
        backgroundedAt = Date()
        graceExpiry?.cancel()
        backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "Muxi.sessionGrace") { [weak self] in
            Task { @MainActor in
                self?.expireGrace()
            }
        }
        graceExpiry = Task { [weak self, backgroundGrace] in
            try? await Task.sleep(for: .seconds(backgroundGrace))
            guard !Task.isCancelled else { return }
            self?.expireGrace()
        }
    }

    /// The timer may never have run — the app can be suspended before it fires —
    /// so how long the trip actually took is what decides.
    func returnToForeground() {
        graceExpiry?.cancel()
        graceExpiry = nil
        endBackgroundTask()
        let away = backgroundedAt.map { Date().timeIntervalSince($0) } ?? 0
        backgroundedAt = nil
        if away > backgroundGrace, state == .connected {
            disconnect()
        }
    }

    private func expireGrace() {
        endBackgroundTask()
        guard state == .connected else { return }
        disconnect()
    }

    private func endBackgroundTask() {
        guard backgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTask)
        backgroundTask = .invalid
    }

    var connectionDuration: TimeInterval? {
        connectedAt.map { Date().timeIntervalSince($0) }
    }

    var connectionDurationLabel: String? {
        guard let connectionDuration else { return nil }
        let seconds = Int(connectionDuration)
        if seconds < 60 { return "\(seconds)s" }
        if seconds < 3600 { return "\(seconds / 60)m" }
        return "\(seconds / 3600)h \((seconds % 3600) / 60)m"
    }

    /// Every snapshot comes through here, the host's output included. That path
    /// used to hand snapshots straight to the view, so the drawer never learned
    /// that a program had switched bracketed paste on.
    private func deliver(_ snapshot: TerminalSnapshot) {
        // Assigning a published property announces a change even when the value
        // is the same, and this runs for every chunk the host writes.
        if bracketedPasteEnabled != snapshot.bracketedPasteEnabled {
            bracketedPasteEnabled = snapshot.bracketedPasteEnabled
        }
        applicationCursorKeys = snapshot.applicationCursorKeys
        // The terminal's answers to the host's queries — cursor position, device
        // attributes — go back as they are, not through the keyboard's rewriting.
        if !snapshot.replies.isEmpty {
            transport?.write(snapshot.replies)
        }
        terminalView?.apply(snapshot)
    }

    private func handle(_ event: TransportEvent) {
        switch event {
        case .stage(let name):
            stages.append(name)
        case .connected:
            state = .connected
            connectedAt = Date()
            terminalView?.isDimmed = false
            attachTmuxIfNeeded()
        case .data(let bytes):
            lastOutputAt = Date()
            engine.feed(bytes) { [weak self] snapshot in
                Task { @MainActor [weak self] in
                    self?.deliver(snapshot)
                }
            }
        case .disconnected(let error):
            connectedAt = nil
            tmuxWindows = nil
            terminalView?.isDimmed = true
            // `connect` may already have said why — a changed host key — and the
            // end of the connection that follows must not overwrite it.
            if state.isFailure {
                break
            }
            if let error, state == .connecting {
                state = .failed(SessionFailure(error))
            } else {
                state = .disconnected
            }
        }
    }

    /// Not a stage: it is the first command written into the shell, and its
    /// output — including tmux not being installed — belongs in the terminal.
    ///
    /// `new -A -s` honours the profile's session: attach to it if it is there,
    /// create it if it is not. Attaching to whatever happened to be running last
    /// would ignore the name the user typed. The design writes this as
    /// `tmux -A -s`, which no tmux accepts — `-A` is an option of `new-session`,
    /// not of tmux itself, and a real host answers `unknown option -- A`.
    private func attachTmuxIfNeeded() {
        if profile.attachesTmux {
            var command = "tmux new -A -s \(Self.shellQuoted(profile.tmuxSession))"
            // Folded into tmux's own command rather than written after it: a `cd`
            // sent straight afterwards would race the attach and land in whatever
            // the terminal was showing at the time. `-A` ignores it when the
            // session already exists, which is the same directory the user left.
            if let openingDirectory {
                command += " -c \(Self.shellQuoted(openingDirectory))"
            }
            write(Array((command + "\n").utf8))
        } else if let openingDirectory {
            write(Array("cd \(Self.shellQuoted(openingDirectory))\n".utf8))
        }
    }

    /// The design's card footer counts tmux windows, and tmux is the only thing
    /// that knows. It is asked over a channel of its own so the question never
    /// lands in the user's scrollback. A session that is not up yet answers
    /// nothing, and nothing is left as nothing rather than shown as zero.
    func refreshTmuxWindows() async {
        guard profile.attachesTmux, state == .connected, let transport else { return }
        let output = try? await transport.run(
            "tmux list-windows -t \(Self.shellQuoted(profile.tmuxSession)) -F x | wc -l"
        )
        let count = output.flatMap { Int($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        tmuxWindows = (count ?? 0) > 0 ? count : nil
    }

    /// The session name is the user's text and it is being pasted into a command
    /// line, so it is quoted rather than trusted.
    static func shellQuoted(_ value: String) -> String {
        "'\(value.replacingOccurrences(of: "'", with: "'\\''"))'"
    }
}
