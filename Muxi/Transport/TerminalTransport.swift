import Foundation

enum TransportEvent {
    /// One establishment step finished. A transport yields these as it goes and
    /// the UI appends them; nothing declares up front how many there will be.
    case stage(String)
    case connected
    case data([UInt8])
    case disconnected(Error?)
}

protocol TerminalTransport: AnyObject {
    var events: AsyncStream<TransportEvent> { get }
    func connect(_ profile: ConnectionProfile, window: TerminalWindowSize) async throws
    func write(_ bytes: [UInt8])
    func resize(_ window: TerminalWindowSize)
    func disconnect()
}

struct TerminalWindowSize: Equatable {
    var cols: Int
    var rows: Int
}
