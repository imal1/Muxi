import Foundation

enum TransportEvent: Sendable {
    /// One establishment step finished. A transport yields these as it goes and
    /// the UI appends them; nothing declares up front how many there will be.
    case stage(String)
    case connected
    case data([UInt8])
    /// Measured round-trip latency in milliseconds (emitted by roaming transports such as Mosh).
    case latency(Double)
    case disconnected(Error?)
}

protocol TerminalTransport: AnyObject, Sendable {
    var events: AsyncStream<TransportEvent> { get }
    func connect(_ profile: ConnectionProfile, window: TerminalWindowSize) async throws
    func write(_ bytes: [UInt8])
    func resize(_ window: TerminalWindowSize)
    func disconnect()

    /// Runs one command on the same connection, out of sight of the terminal, and
    /// returns what it wrote to stdout. This is how the app asks a question — how
    /// many tmux windows are open — whose answer belongs on a card rather than in
    /// the user's scrollback.
    func run(_ command: String) async throws -> String
}

struct TerminalWindowSize: Equatable, Sendable {
    var cols: Int
    var rows: Int
}
