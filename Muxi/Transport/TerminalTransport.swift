import Foundation

enum TransportEvent {
    case connected
    case data([UInt8])
    case disconnected(Error?)
}

protocol TerminalTransport: AnyObject {
    var events: AsyncStream<TransportEvent> { get }
    func connect(_ profile: ConnectionProfile, window: TerminalWindowSize) async throws
    func write(_ bytes: ArraySlice<UInt8>)
    func resize(_ window: TerminalWindowSize)
    func disconnect()
}

struct TerminalWindowSize: Equatable {
    var cols: Int
    var rows: Int
}
