import Foundation
import Synchronization
@testable import Muxi

/// Stands in for a real transport: records what it was asked to do and emits
/// events on demand, so session behaviour is exercised without a network.
final class FakeTransport: TerminalTransport, Sendable {
    private struct State {
        var connectedProfiles: [ConnectionProfile] = []
        var writes: [[UInt8]] = []
        var resizes: [TerminalWindowSize] = []
        var disconnectCount = 0
        var connectError: Error?
        var commands: [String] = []
        var commandOutput: String?
    }

    let events: AsyncStream<TransportEvent>
    private let continuation: AsyncStream<TransportEvent>.Continuation
    private let state = Mutex(State())

    var connectedProfiles: [ConnectionProfile] { state.withLock { $0.connectedProfiles } }
    var writes: [[UInt8]] { state.withLock { $0.writes } }
    var resizes: [TerminalWindowSize] { state.withLock { $0.resizes } }
    var disconnectCount: Int { state.withLock { $0.disconnectCount } }
    var connectError: Error? {
        get { state.withLock { $0.connectError } }
        set { state.withLock { $0.connectError = newValue } }
    }
    var commands: [String] { state.withLock { $0.commands } }
    /// What a `run` returns. Nil is a host that refuses the command — the case
    /// the tmux window count has to survive. A host that ran the command and
    /// printed nothing is `""`, which is a different thing and also survivable.
    var commandOutput: String? {
        get { state.withLock { $0.commandOutput } }
        set { state.withLock { $0.commandOutput = newValue } }
    }

    init() {
        var continuation: AsyncStream<TransportEvent>.Continuation!
        self.events = AsyncStream { continuation = $0 }
        self.continuation = continuation
    }

    func connect(_ profile: ConnectionProfile, window: TerminalWindowSize) async throws {
        let error = state.withLock { state -> Error? in
            state.connectedProfiles.append(profile)
            return state.connectError
        }
        if let error {
            throw error
        }
    }

    func write(_ bytes: [UInt8]) {
        state.withLock { $0.writes.append(bytes) }
    }

    func resize(_ window: TerminalWindowSize) {
        state.withLock { $0.resizes.append(window) }
    }

    func disconnect() {
        state.withLock { $0.disconnectCount += 1 }
        continuation.yield(.disconnected(nil))
    }

    func run(_ command: String) async throws -> String {
        let output = state.withLock { state -> String? in
            state.commands.append(command)
            return state.commandOutput
        }
        guard let output else { throw SSHTransportError.execRefused }
        return output
    }

    func emit(_ event: TransportEvent) {
        continuation.yield(event)
    }
}
