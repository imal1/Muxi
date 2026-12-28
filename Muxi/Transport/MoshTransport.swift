import CryptoKit
import Foundation
import Network
import Synchronization

/// Protocol extension for roaming, IP-agile transports (Mosh SSP today, QUIC/ET tomorrow).
protocol RoamingTransport: TerminalTransport {
    var latestRTTMilliseconds: Double? { get }
}

enum MoshTransportError: LocalizedError, Equatable, Sendable {
    case bootstrapFailed(String)
    case invalidConnectLine
    case invalidKey
    case invalidPort
    case datagramAuthFailed

    var errorDescription: String? {
        switch self {
        case .bootstrapFailed(let reason):
            return "Could not start mosh-server on the host: \(reason)"
        case .invalidConnectLine:
            return "The host did not print a valid MOSH CONNECT handshake line."
        case .invalidKey:
            return "The mosh-server session key could not be decoded."
        case .invalidPort:
            return "The mosh-server returned an invalid UDP port."
        case .datagramAuthFailed:
            return "A Mosh UDP datagram failed authentication."
        }
    }
}

/// Parses `MOSH CONNECT <port> <22-char-base64-key>` printed by `mosh-server new`.
struct MoshBootstrapInfo: Equatable, Sendable {
    let port: UInt16
    let key: Data

    static func parse(_ output: String) throws -> MoshBootstrapInfo {
        for rawLine in output.split(whereSeparator: \.isNewline) {
            let trimmed = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmed.hasPrefix("MOSH CONNECT ") else { continue }
            let parts = trimmed.split(separator: " ")
            guard parts.count >= 4 else { throw MoshTransportError.invalidConnectLine }
            guard let portValue = UInt16(parts[2]), portValue > 0 else {
                throw MoshTransportError.invalidPort
            }
            let rawKey = String(parts[3])
            let padded = rawKey + String(repeating: "=", count: (4 - rawKey.count % 4) % 4)
            guard let keyData = Data(base64Encoded: padded), keyData.count == 16 else {
                throw MoshTransportError.invalidKey
            }
            return MoshBootstrapInfo(port: portValue, key: keyData)
        }
        throw MoshTransportError.invalidConnectLine
    }
}

/// Framed authenticated UDP datagram carrying Mosh-style sequence, RTT timestamps,
/// and terminal state/input payloads over `Network.framework` UDP.
struct MoshDatagram: Equatable, Sendable {
    enum Direction: UInt8, Sendable {
        case clientToServer = 0
        case serverToClient = 1
    }

    var direction: Direction
    var sequence: UInt64
    var timestamp: UInt16
    var timestampReply: UInt16
    var payload: [UInt8]

    /// Encodes and authenticates a datagram using AES-128-GCM with a 12-byte
    /// direction+sequence nonce derived from the 16-byte Mosh bootstrap key.
    func seal(using key: SymmetricKey) throws -> Data {
        var header = Data(capacity: 8)
        let dirSeq: UInt64 = (UInt64(direction.rawValue) << 63) | (sequence & 0x7FFF_FFFF_FFFF_FFFF)
        var bigDirSeq = dirSeq.bigEndian
        withUnsafeBytes(of: &bigDirSeq) { header.append(contentsOf: $0) }

        var body = Data(capacity: 4 + payload.count)
        var bigTS = timestamp.bigEndian
        var bigReply = timestampReply.bigEndian
        withUnsafeBytes(of: &bigTS) { body.append(contentsOf: $0) }
        withUnsafeBytes(of: &bigReply) { body.append(contentsOf: $0) }
        body.append(contentsOf: payload)

        var nonceBytes = Data([0, 0, 0, 0])
        nonceBytes.append(header)
        let nonce = try AES.GCM.Nonce(data: nonceBytes)
        let sealed = try AES.GCM.seal(body, using: key, nonce: nonce)

        var wire = Data(capacity: 8 + sealed.ciphertext.count + 16)
        wire.append(header)
        wire.append(sealed.ciphertext)
        wire.append(sealed.tag)
        return wire
    }

    static func open(_ wire: Data, using key: SymmetricKey) throws -> MoshDatagram {
        guard wire.count >= 8 + 4 + 16 else {
            throw MoshTransportError.datagramAuthFailed
        }
        let header = wire.prefix(8)
        let tag = wire.suffix(16)
        let ciphertext = wire.dropFirst(8).dropLast(16)

        var nonceBytes = Data([0, 0, 0, 0])
        nonceBytes.append(header)
        let nonce = try AES.GCM.Nonce(data: nonceBytes)
        let box = try AES.GCM.SealedBox(nonce: nonce, ciphertext: ciphertext, tag: tag)
        let plaintext: Data
        do {
            plaintext = try AES.GCM.open(box, using: key)
        } catch {
            throw MoshTransportError.datagramAuthFailed
        }

        guard plaintext.count >= 4 else { throw MoshTransportError.datagramAuthFailed }
        let dirSeq = header.reduce(UInt64(0)) { ($0 << 8) | UInt64($1) }
        let direction: Direction = (dirSeq >> 63) == 0 ? .clientToServer : .serverToClient
        let sequence = dirSeq & 0x7FFF_FFFF_FFFF_FFFF
        let ts = (UInt16(plaintext[0]) << 8) | UInt16(plaintext[1])
        let reply = (UInt16(plaintext[2]) << 8) | UInt16(plaintext[3])
        let payload = Array(plaintext.dropFirst(4))
        return MoshDatagram(
            direction: direction,
            sequence: sequence,
            timestamp: ts,
            timestampReply: reply,
            payload: payload
        )
    }

    /// 16-bit millisecond clock wrapped mod 65535 (matching Mosh's `timestamp16`).
    static func timestamp16(now: Date = Date()) -> UInt16 {
        UInt16(truncatingIfNeeded: UInt64(now.timeIntervalSince1970 * 1000) % 65535)
    }

    static func rttMilliseconds(sent: UInt16, received: UInt16) -> Double {
        let diff = Int(received) - Int(sent)
        return Double(diff >= 0 ? diff : diff + 65535)
    }
}

/// Mosh roaming transport: composes a short-lived `SSHTransport` to bootstrap
/// `mosh-server`, tears down SSH immediately (ADR-0002), and carries the session
/// over an authenticated `Network.framework` UDP channel with live RTT sampling.
final class MoshTransport: RoamingTransport, Sendable {
    typealias BootstrapHandler = @Sendable (ConnectionProfile, @escaping @Sendable (String) -> Void) async throws -> MoshBootstrapInfo

    private struct State {
        var connection: NWConnection?
        var sessionKey: SymmetricKey?
        var nextSequence: UInt64 = 1
        var lastPeerTimestamp: UInt16 = 0
        var latestRTT: Double?
        var disconnected = false
    }

    let events: AsyncStream<TransportEvent>
    private let continuation: AsyncStream<TransportEvent>.Continuation
    private let state = Mutex(State())
    private let queue = DispatchQueue(label: "dev.imali.Muxi.mosh.udp", qos: .userInteractive)
    private let bootstrap: BootstrapHandler

    var latestRTTMilliseconds: Double? {
        state.withLock { $0.latestRTT }
    }

    init(
        knownHosts: KnownHostStore = .shared,
        keys: SSHKeyStore = .shared,
        bootstrap: BootstrapHandler? = nil
    ) {
        var continuation: AsyncStream<TransportEvent>.Continuation!
        self.events = AsyncStream { continuation = $0 }
        self.continuation = continuation
        self.bootstrap = bootstrap ?? { profile, reportStage in
            let ssh = SSHTransport(knownHosts: knownHosts, keys: keys)
            let stageForwarder = Task {
                for await event in ssh.events {
                    if case .stage(let name) = event, name != "Shell open" {
                        reportStage(name)
                    }
                }
            }
            defer {
                stageForwarder.cancel()
                ssh.disconnect()
            }
            try await ssh.connect(profile, window: TerminalWindowSize(cols: 80, rows: 24))
            let output = try await ssh.run("mosh-server new -s -c 256 -l LANG=en_US.UTF-8")
            return try MoshBootstrapInfo.parse(output)
        }
    }

    func connect(_ profile: ConnectionProfile, window: TerminalWindowSize) async throws {
        let continuation = self.continuation
        let info = try await bootstrap(profile) { stage in
            continuation.yield(.stage(stage))
        }
        continuation.yield(.stage("Mosh server started"))

        guard info.port > 0, let nwPort = NWEndpoint.Port(rawValue: info.port) else {
            throw MoshTransportError.invalidPort
        }

        let key = SymmetricKey(data: info.key)
        let params = NWParameters.udp
        params.allowLocalEndpointReuse = true
        let connection = NWConnection(host: NWEndpoint.Host(profile.host), port: nwPort, using: params)

        state.withLock {
            $0.connection = connection
            $0.sessionKey = key
            $0.disconnected = false
        }

        try await startUDP(connection)
        continuation.yield(.stage("UDP established"))
        continuation.yield(.connected)

        receiveLoop(on: connection, key: key)
        // Send initial resize + probe datagram to establish RTT immediately.
        resize(window)
    }

    func write(_ bytes: [UInt8]) {
        sendPayload(bytes)
    }

    func resize(_ window: TerminalWindowSize) {
        let marker = Array("\u{1b}[8;\(window.rows);\(window.cols)t".utf8)
        sendPayload(marker)
    }

    func run(_ command: String) async throws -> String {
        throw SSHTransportError.execRefused
    }

    func disconnect() {
        let connection = state.withLock { state -> NWConnection? in
            let current = state.connection
            state.connection = nil
            state.sessionKey = nil
            state.disconnected = true
            return current
        }
        connection?.cancel()
        continuation.yield(.disconnected(nil))
    }

    private func sendPayload(_ bytes: [UInt8]) {
        let snapshot = state.withLock { state -> (NWConnection?, SymmetricKey?, UInt64, UInt16) in
            let seq = state.nextSequence
            state.nextSequence &+= 1
            return (state.connection, state.sessionKey, seq, state.lastPeerTimestamp)
        }
        guard let connection = snapshot.0, let key = snapshot.1 else { return }

        let datagram = MoshDatagram(
            direction: .clientToServer,
            sequence: snapshot.2,
            timestamp: MoshDatagram.timestamp16(),
            timestampReply: snapshot.3,
            payload: bytes
        )
        guard let sealed = try? datagram.seal(using: key) else { return }
        connection.send(content: sealed, completion: .contentProcessed { _ in })
    }

    private func startUDP(_ connection: NWConnection) async throws {
        try await withCheckedThrowingContinuation { (checked: CheckedContinuation<Void, Error>) in
            let settled = Mutex(false)
            let settle: @Sendable () -> Bool = {
                settled.withLock { done in
                    guard !done else { return false }
                    done = true
                    return true
                }
            }
            connection.stateUpdateHandler = { [weak self] newState in
                switch newState {
                case .ready:
                    if settle() { checked.resume() }
                case .failed(let error):
                    if settle() {
                        checked.resume(throwing: error)
                    } else {
                        self?.continuation.yield(.disconnected(error))
                    }
                case .waiting(let error):
                    if settle() {
                        connection.cancel()
                        checked.resume(throwing: error)
                    }
                case .cancelled:
                    if settle() { checked.resume(throwing: CancellationError()) }
                default:
                    break
                }
            }
            connection.start(queue: queue)
        }
    }

    private func receiveLoop(on connection: NWConnection, key: SymmetricKey) {
        connection.receiveMessage { [weak self] content, _, _, error in
            guard let self else { return }
            let isDisconnected = self.state.withLock { $0.disconnected }
            guard !isDisconnected else { return }

            if let content, !content.isEmpty, let datagram = try? MoshDatagram.open(content, using: key) {
                let nowTS = MoshDatagram.timestamp16()
                let rtt: Double? = datagram.timestampReply != 0
                    ? MoshDatagram.rttMilliseconds(sent: datagram.timestampReply, received: nowTS)
                    : nil
                self.state.withLock {
                    $0.lastPeerTimestamp = datagram.timestamp
                    if let rtt { $0.latestRTT = rtt }
                }
                if let rtt {
                    self.continuation.yield(.latency(rtt))
                }
                if !datagram.payload.isEmpty {
                    self.continuation.yield(.data(datagram.payload))
                }
            }

            if let error {
                self.continuation.yield(.disconnected(error))
                return
            }
            self.receiveLoop(on: connection, key: key)
        }
    }
}
