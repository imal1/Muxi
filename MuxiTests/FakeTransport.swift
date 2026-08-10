import Foundation
@testable import Muxi

/// Stands in for a real transport: records what it was asked to do and emits
/// events on demand, so session behaviour is exercised without a network.
final class FakeTransport: TerminalTransport {
    let events: AsyncStream<TransportEvent>
    private let continuation: AsyncStream<TransportEvent>.Continuation

    private(set) var connectedProfiles: [ConnectionProfile] = []
    private(set) var writes: [[UInt8]] = []
    private(set) var resizes: [TerminalWindowSize] = []
    private(set) var disconnectCount = 0
    var connectError: Error?
    private(set) var commands: [String] = []
    /// What a `run` returns. Nil is a host that refuses the command — the case
    /// the tmux window count has to survive. A host that ran the command and
    /// printed nothing is `""`, which is a different thing and also survivable.
    var commandOutput: String?

    init() {
        var continuation: AsyncStream<TransportEvent>.Continuation!
        self.events = AsyncStream { continuation = $0 }
        self.continuation = continuation
    }

    func connect(_ profile: ConnectionProfile, window: TerminalWindowSize) async throws {
        connectedProfiles.append(profile)
        if let connectError {
            throw connectError
        }
    }

    func write(_ bytes: [UInt8]) {
        writes.append(bytes)
    }

    func resize(_ window: TerminalWindowSize) {
        resizes.append(window)
    }

    func disconnect() {
        disconnectCount += 1
        continuation.yield(.disconnected(nil))
    }

    func run(_ command: String) async throws -> String {
        commands.append(command)
        guard let commandOutput else { throw SSHTransportError.execRefused }
        return commandOutput
    }

    func emit(_ event: TransportEvent) {
        continuation.yield(event)
    }
}
