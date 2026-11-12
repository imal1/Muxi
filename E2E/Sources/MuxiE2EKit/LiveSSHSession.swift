import Foundation
@testable import Muxi

/// Where the SSH tests log in. The bench container runs an OpenSSH server on
/// 127.0.0.1:2222 with a throwaway account; any other host can be named with
/// the environment, e.g. to run the same suite against a real server.
public struct SSHBenchHost {
    public var host: String
    public var port: Int
    public var username: String
    public var password: String

    public static var configured: SSHBenchHost {
        let env = ProcessInfo.processInfo.environment
        return SSHBenchHost(
            host: env["MUXI_E2E_SSH_HOST"] ?? "127.0.0.1",
            port: Int(env["MUXI_E2E_SSH_PORT"] ?? "") ?? 2222,
            username: env["MUXI_E2E_SSH_USER"] ?? "muxi",
            password: env["MUXI_E2E_SSH_PASSWORD"] ?? "muxi-e2e"
        )
    }

    /// Whether something answers on the port. The SSH suites skip, rather than
    /// fail, on a machine with no host to talk to.
    public var isReachable: Bool {
        let result = try? Command.run(["bash", "-c", "exec 3<>/dev/tcp/\(host)/\(port) && head -c 4 <&3"], check: false)
        return result?.text.hasPrefix("SSH-") == true
    }

    var profile: ConnectionProfile {
        ConnectionProfile(host: host, port: port, username: username, password: password)
    }
}

/// A Muxi session over a real SSH connection, wired the way `TerminalSession`
/// wires one: transport events into the engine, the engine's snapshots into the
/// view's grid, keys out through the transport, and the terminal's own answers to
/// the host's queries written back.
final class LiveSSHSession {
    let transport: SSHTransport
    let muxi: MuxiTerminal
    let knownHosts: KnownHostStore
    private let lock = NSLock()
    private var _stages: [String] = []
    private var _connected = false
    private var _disconnected = false
    private var _disconnectError: Error?
    private var pending: [UInt8] = []
    private var pumpTask: Task<Void, Never>?
    private(set) var typed: [UInt8] = []

    var stages: [String] { lock.lock(); defer { lock.unlock() }; return _stages }
    var connected: Bool { lock.lock(); defer { lock.unlock() }; return _connected }
    var disconnected: Bool { lock.lock(); defer { lock.unlock() }; return _disconnected }

    init(cols: Int = 80, rows: Int = 24, knownHosts: KnownHostStore? = nil) {
        let defaults = UserDefaults(suiteName: "muxi-e2e-\(UUID().uuidString)")!
        self.knownHosts = knownHosts ?? KnownHostStore(defaults: defaults)
        transport = SSHTransport(knownHosts: self.knownHosts)
        muxi = MuxiTerminal(cols: cols, rows: rows)
        let events = transport.events
        pumpTask = Task.detached { [weak self] in
            for await event in events {
                self?.handle(event)
            }
        }
    }

    deinit {
        pumpTask?.cancel()
        transport.disconnect()
    }

    private func handle(_ event: TransportEvent) {
        lock.lock()
        defer { lock.unlock() }
        switch event {
        case .stage(let stage): _stages.append(stage)
        case .connected: _connected = true
        case .data(let bytes): pending += bytes
        case .disconnected(let error):
            _disconnected = true
            _disconnectError = error
        }
    }

    func connect(_ host: SSHBenchHost, term: String = "xterm-256color", environment: [String: String]? = nil) async throws {
        var profile = host.profile
        profile.term = term
        if let environment { profile.environment = environment }
        try await transport.connect(profile, window: TerminalWindowSize(cols: muxi.cols, rows: muxi.rows))
    }

    // MARK: Output

    /// Feeds Muxi what has arrived until the host has been quiet for a while, and
    /// writes back whatever Muxi answered.
    @discardableResult
    func pump(quiet: TimeInterval = 0.15, timeout: TimeInterval = 8) -> Int {
        let start = Date()
        var lastGrowth = Date()
        var total = 0
        var answered = muxi.replies.count
        while Date().timeIntervalSince(start) < timeout {
            lock.lock()
            let fresh = pending
            pending.removeAll()
            lock.unlock()
            if !fresh.isEmpty {
                muxi.feed(fresh, chunking: .whole)
                total += fresh.count
                lastGrowth = Date()
                if muxi.replies.count > answered {
                    transport.write(Array(muxi.replies[answered...]))
                    answered = muxi.replies.count
                }
            } else if Date().timeIntervalSince(lastGrowth) >= quiet {
                break
            }
            Thread.sleep(forTimeInterval: 0.01)
        }
        return total
    }

    func waitFor(_ text: String, timeout: TimeInterval = 8) throws {
        let start = Date()
        while Date().timeIntervalSince(start) < timeout {
            pump(quiet: 0.05, timeout: 0.5)
            if muxi.screen.text.contains(text) { return }
        }
        throw Command.Failure(arguments: ["waitFor", text], result: .init(status: 1, stdout: Data(muxi.screen.text.utf8), stderr: Data("timed out waiting for \(text)".utf8)))
    }

    // MARK: Input

    func send(_ strokes: Keystroke..., quiet: TimeInterval = 0.15) {
        send(strokes, quiet: quiet)
    }

    func send(_ strokes: [Keystroke], quiet: TimeInterval = 0.15) {
        for stroke in strokes {
            if case .pause(let seconds) = stroke {
                Thread.sleep(forTimeInterval: seconds)
                continue
            }
            pump(quiet: 0.01, timeout: 0.3)
            let bytes = VirtualKeyboard.bytes(for: stroke, modes: muxi.screen.modes)
            typed += bytes
            transport.write(bytes)
            Thread.sleep(forTimeInterval: VirtualKeyboard.needsGap(after: stroke) ? 0.12 : 0.01)
        }
        pump(quiet: quiet)
    }

    /// Runs a command on its own channel — the side channel the app uses for
    /// questions whose answers belong on a card, not in the terminal.
    func run(_ command: String) async throws -> String {
        try await transport.run(command)
    }

    /// What tmux shows for exactly the bytes this session received.
    func oracle() throws -> Screen {
        guard let tmux = Tmux.shared else { throw Command.Failure(arguments: ["tmux"], result: .init(status: 127, stdout: Data(), stderr: Data())) }
        return try tmux.render(muxi.transcript, cols: muxi.cols, rows: muxi.rows)
    }
}
