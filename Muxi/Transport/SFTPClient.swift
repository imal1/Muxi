import Foundation

/// A directory entry, as SFTP describes one.
struct SFTPEntry: Identifiable, Equatable {
    var name: String
    var attributes: SFTPAttributes

    var id: String { name }
    var size: UInt64 { attributes.size }
    var modified: Date { attributes.modified }
    var isDirectory: Bool { attributes.isDirectory }
}

/// The subset of `SSH_FILEXFER_ATTRS` this client has a use for. Everything else
/// in the structure is read past rather than kept, because the fields are ordered
/// and skipping one would misread the rest.
struct SFTPAttributes: Equatable {
    var size: UInt64 = 0
    var permissions: UInt32 = 0
    var modified = Date(timeIntervalSince1970: 0)

    /// `S_IFMT`/`S_IFDIR` on the permission word. A host that sends no permissions
    /// leaves this false, which is the safer way round: a file offered as a
    /// directory is a dead end, a directory offered as a file is only unopenable.
    var isDirectory: Bool { permissions & 0xF000 == 0x4000 }
}

enum SFTPError: LocalizedError, Equatable {
    case unsupportedVersion(UInt32)
    case status(code: UInt32, message: String)
    case malformedPacket
    case subsystemRefused
    case disconnected

    var errorDescription: String? {
        switch self {
        case .unsupportedVersion(let version):
            return "This host speaks SFTP version \(version), and this client speaks version 3."
        case .status(let code, let message):
            return message.isEmpty ? Self.text(for: code) : message
        case .malformedPacket:
            return "The host sent an SFTP packet this client could not read."
        case .subsystemRefused:
            return "This host has no SFTP service. Files needs the host's SSH server to offer the sftp subsystem."
        case .disconnected:
            return "The connection to the host ended."
        }
    }

    private static func text(for code: UInt32) -> String {
        switch code {
        case 2: return "There is no such file or directory."
        case 3: return "Permission denied."
        case 8: return "The host does not support that operation."
        default: return "The host reported SFTP error \(code)."
        }
    }
}

/// The part of SFTP version 3 this app uses — list, read, write — with no transport
/// underneath it: packets
/// go out through `send` and come back through `receive`, so the whole protocol
/// can be driven from a test without a socket.
///
/// `SFTPConnection` is what puts it on a real subsystem channel.
/// Unchecked, because the lock is what makes it safe: bytes arrive on a NIO event
/// loop while requests are made from wherever the caller happens to be.
final class SFTPClient: @unchecked Sendable {
    private let send: ([UInt8]) -> Void
    private let lock = NSLock()
    private var inbox: [UInt8] = []
    private var pending: [UInt32: CheckedContinuation<SFTPResponse, Error>] = [:]
    private var negotiation: CheckedContinuation<Void, Error>?
    private var nextID: UInt32 = 1
    private var ended: Error?

    /// False once the channel under it has gone. A caller holding one of these
    /// asks before reusing it, rather than sending into a socket that is closed
    /// and waiting for an answer that cannot come.
    var isLive: Bool {
        lock.lock()
        defer { lock.unlock() }
        return ended == nil
    }

    /// `SSH_FX_EOF`. It ends a listing and ends a read, and is not a failure in
    /// either place.
    private static let eof: UInt32 = 1

    /// `SSH_FXF_READ`, `SSH_FXF_WRITE` and `SSH_FXF_CREAT`.
    private static let read: UInt32 = 0x1
    private static let write: UInt32 = 0x2
    private static let create: UInt32 = 0x8

    init(send: @escaping ([UInt8]) -> Void) {
        self.send = send
    }

    // MARK: Requests

    /// Sends `SSH_FXP_INIT` and waits for the host's `SSH_FXP_VERSION`.
    func start() async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            lock.lock()
            negotiation = continuation
            lock.unlock()
            var writer = SFTPWriter()
            writer.uint32(3)
            send(writer.packet(type: .initialise))
        }
    }

    /// The entries of a directory, gathered over as many `SSH_FXP_READDIR` round
    /// trips as the host takes to run out. `.` and `..` are dropped: they are the
    /// directory the caller already asked for and the one it came from.
    func list(_ path: String) async throws -> [SFTPEntry] {
        let handle = try await openHandle(.opendir, path: path)
        defer { closeQuietly(handle) }

        var entries: [SFTPEntry] = []
        while true {
            switch try await request(.readdir, { $0.string(handle) }) {
            case .names(let batch):
                // A host that answers with nothing and no EOF would otherwise be
                // asked again forever.
                if batch.isEmpty { return entries }
                entries += batch.filter { $0.name != "." && $0.name != ".." }
            case .status(let code, _) where code == Self.eof:
                return entries
            case .status(let code, let message):
                throw SFTPError.status(code: code, message: message)
            default:
                throw SFTPError.malformedPacket
            }
        }
    }

    /// One `SSH_FXP_READ` at the offset the caller names. The offset is the
    /// interface rather than an implementation detail: a transfer that was cut off
    /// resumes by asking again from where the bytes stopped arriving.
    ///
    /// The answer may be shorter than `length` without meaning the end of the file,
    /// so a caller reading a whole file keeps asking until it comes back empty.
    func read(_ path: String, offset: UInt64, length: UInt32 = 32_768) async throws -> [UInt8] {
        let handle = try await open(path)
        defer { closeQuietly(handle) }
        return try await read(handle, offset: offset, length: length)
    }

    /// A file kept open across many reads. Downloading a few hundred megabytes in
    /// 32 kB pieces is thousands of round trips, and opening the file for each one
    /// would double them.
    func open(_ path: String) async throws -> [UInt8] {
        try await openHandle(.open, path: path, flags: Self.read)
    }

    /// The same handle, opened to write. No `SSH_FXF_TRUNC`: an upload that was cut
    /// off resumes by writing at the offset the host already has, and truncating
    /// would throw away the bytes that got there.
    func create(_ path: String) async throws -> [UInt8] {
        try await openHandle(.open, path: path, flags: Self.write | Self.create)
    }

    func write(_ handle: [UInt8], offset: UInt64, bytes: [UInt8]) async throws {
        let response = try await request(.write) { writer in
            writer.string(handle)
            writer.uint64(offset)
            writer.string(bytes)
        }
        switch response {
        // `SSH_FX_OK`. A write reports nothing else on success.
        case .status(0, _):
            return
        case .status(let code, let message):
            throw SFTPError.status(code: code, message: message)
        default:
            throw SFTPError.malformedPacket
        }
    }

    func read(_ handle: [UInt8], offset: UInt64, length: UInt32 = 32_768) async throws -> [UInt8] {
        let response = try await request(.read) { writer in
            writer.string(handle)
            writer.uint64(offset)
            writer.uint32(length)
        }
        switch response {
        case .data(let bytes):
            return bytes
        case .status(let code, _) where code == Self.eof:
            return []
        case .status(let code, let message):
            throw SFTPError.status(code: code, message: message)
        default:
            throw SFTPError.malformedPacket
        }
    }

    func close(_ handle: [UInt8]) async {
        closeQuietly(handle)
    }

    /// What the host calls a path once it has resolved it. `.` is the user's home
    /// directory, and this is what turns it into something a shell could `cd` to.
    func realPath(_ path: String) async throws -> String {
        switch try await request(.realpath, { $0.string(path) }) {
        case .names(let entries):
            guard let first = entries.first else { throw SFTPError.malformedPacket }
            return first.name
        case .status(let code, let message):
            throw SFTPError.status(code: code, message: message)
        default:
            throw SFTPError.malformedPacket
        }
    }

    func stat(_ path: String) async throws -> SFTPAttributes {
        switch try await request(.stat, { $0.string(path) }) {
        case .attributes(let attributes):
            return attributes
        case .status(let code, let message):
            throw SFTPError.status(code: code, message: message)
        default:
            throw SFTPError.malformedPacket
        }
    }

    private func openHandle(
        _ type: SFTPPacketType,
        path: String,
        flags: UInt32 = 0
    ) async throws -> [UInt8] {
        let response = try await request(type) { writer in
            writer.string(path)
            if type == .open {
                writer.uint32(flags)
                writer.uint32(0)    // No attributes to set on the way in.
            }
        }
        switch response {
        case .handle(let handle):
            return handle
        case .status(let code, let message):
            throw SFTPError.status(code: code, message: message)
        default:
            throw SFTPError.malformedPacket
        }
    }

    /// The host frees the handle either way; there is nothing a caller could do
    /// about a refused close, and waiting for it would only delay the answer it
    /// actually asked for.
    private func closeQuietly(_ handle: [UInt8]) {
        Task { _ = try? await request(.close, { $0.string(handle) }) }
    }

    private func request(
        _ type: SFTPPacketType,
        _ body: (inout SFTPWriter) -> Void
    ) async throws -> SFTPResponse {
        lock.lock()
        if let ended {
            lock.unlock()
            throw ended
        }
        let id = nextID
        nextID &+= 1
        lock.unlock()

        var writer = SFTPWriter()
        writer.uint32(id)
        body(&writer)
        let packet = writer.packet(type: type)

        return try await withCheckedThrowingContinuation { continuation in
            lock.lock()
            pending[id] = continuation
            lock.unlock()
            // Outside the lock: a test's fake host answers inside `send`, and the
            // answer takes the lock again.
            send(packet)
        }
    }

    // MARK: Responses

    /// Bytes off the channel, in whatever sizes they arrived in. Packets are
    /// length-framed, so this reassembles before it parses.
    func receive(_ more: [UInt8]) {
        var resumptions: [() -> Void] = []
        lock.lock()
        inbox += more
        while let body = takePacket() {
            resumptions.append(handle(body))
        }
        lock.unlock()
        resumptions.forEach { $0() }
    }

    /// The channel ended with requests outstanding. Without this they would wait
    /// for a host that is gone.
    func fail(_ error: Error) {
        lock.lock()
        ended = error
        let waiting = Array(pending.values)
        pending.removeAll()
        let negotiating = negotiation
        negotiation = nil
        lock.unlock()
        waiting.forEach { $0.resume(throwing: error) }
        negotiating?.resume(throwing: error)
    }

    private func takePacket() -> [UInt8]? {
        guard inbox.count >= 4 else { return nil }
        let length = Int(inbox[0]) << 24 | Int(inbox[1]) << 16 | Int(inbox[2]) << 8 | Int(inbox[3])
        guard length > 0, inbox.count >= 4 + length else { return nil }
        defer { inbox.removeFirst(4 + length) }
        return Array(inbox[4..<(4 + length)])
    }

    /// Returns the resumption rather than performing it, so the caller can leave
    /// the lock before waking anybody.
    private func handle(_ body: [UInt8]) -> () -> Void {
        var reader = SFTPReader(body)
        do {
            let type = SFTPPacketType(rawValue: try reader.uint8())
            if type == .version {
                let version = try reader.uint32()
                let waiting = negotiation
                negotiation = nil
                guard version == 3 else {
                    return { waiting?.resume(throwing: SFTPError.unsupportedVersion(version)) }
                }
                return { waiting?.resume() }
            }

            let id = try reader.uint32()
            let response = try Self.response(type, &reader)
            // A reply to a request nobody is waiting for is the close this client
            // deliberately stopped listening for.
            guard let waiting = pending.removeValue(forKey: id) else { return {} }
            return { waiting.resume(returning: response) }
        } catch {
            // The stream is framed by lengths this client can no longer trust, so
            // one unreadable packet ends the conversation rather than just the
            // request it belonged to.
            ended = SFTPError.malformedPacket
            let waiting = Array(pending.values)
            pending.removeAll()
            let negotiating = negotiation
            negotiation = nil
            return {
                waiting.forEach { $0.resume(throwing: SFTPError.malformedPacket) }
                negotiating?.resume(throwing: SFTPError.malformedPacket)
            }
        }
    }

    private static func response(_ type: SFTPPacketType?, _ reader: inout SFTPReader) throws -> SFTPResponse {
        switch type {
        case .handle:
            return .handle(try reader.string())
        case .data:
            return .data(try reader.string())
        case .attributes:
            return .attributes(try reader.attributes())
        case .name:
            var entries: [SFTPEntry] = []
            for _ in 0..<(try reader.uint32()) {
                let name = try reader.text()
                _ = try reader.string()  // The `ls -l` line. Nothing here parses it.
                entries.append(SFTPEntry(name: name, attributes: try reader.attributes()))
            }
            return .names(entries)
        case .status:
            let code = try reader.uint32()
            // Version 3 says a message and a language tag follow, and enough hosts
            // stop after the code that a missing one cannot be an error.
            let message = reader.isAtEnd ? "" : try reader.text()
            return .status(code: code, message: message)
        default:
            throw SFTPError.malformedPacket
        }
    }
}

enum SFTPResponse: Equatable {
    case handle([UInt8])
    case data([UInt8])
    case names([SFTPEntry])
    case attributes(SFTPAttributes)
    case status(code: UInt32, message: String)
}

/// Only the packet types this client sends or reads. The rest of version 3 is
/// writing, which is out of scope.
enum SFTPPacketType: UInt8 {
    case initialise = 1
    case version = 2
    case open = 3
    case close = 4
    case read = 5
    case write = 6
    case opendir = 11
    case readdir = 12
    case realpath = 16
    case stat = 17
    case status = 101
    case handle = 102
    case data = 103
    case name = 104
    case attributes = 105
}

/// SFTP's wire primitives: big-endian integers, and strings that are a length and
/// then bytes. Strings are *not* text — a filename is whatever bytes the host's
/// file system holds, which is why they are read as bytes and decoded separately.
struct SFTPReader {
    private let bytes: [UInt8]
    private var index = 0

    init(_ bytes: [UInt8]) {
        self.bytes = bytes
    }

    var isAtEnd: Bool { index >= bytes.count }

    mutating func uint8() throws -> UInt8 {
        guard index < bytes.count else { throw SFTPError.malformedPacket }
        defer { index += 1 }
        return bytes[index]
    }

    mutating func uint32() throws -> UInt32 {
        guard index + 4 <= bytes.count else { throw SFTPError.malformedPacket }
        defer { index += 4 }
        return bytes[index..<(index + 4)].reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
    }

    mutating func uint64() throws -> UInt64 {
        guard index + 8 <= bytes.count else { throw SFTPError.malformedPacket }
        defer { index += 8 }
        return bytes[index..<(index + 8)].reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
    }

    mutating func string() throws -> [UInt8] {
        let length = Int(try uint32())
        guard index + length <= bytes.count else { throw SFTPError.malformedPacket }
        defer { index += length }
        return Array(bytes[index..<(index + length)])
    }

    mutating func text() throws -> String {
        String(decoding: try string(), as: UTF8.self)
    }

    mutating func attributes() throws -> SFTPAttributes {
        var attributes = SFTPAttributes()
        let flags = try uint32()
        if flags & 0x1 != 0 { attributes.size = try uint64() }
        if flags & 0x2 != 0 {
            _ = try uint32()  // uid
            _ = try uint32()  // gid
        }
        if flags & 0x4 != 0 { attributes.permissions = try uint32() }
        if flags & 0x8 != 0 {
            _ = try uint32()  // atime
            attributes.modified = Date(timeIntervalSince1970: TimeInterval(try uint32()))
        }
        if flags & 0x8000_0000 != 0 {
            for _ in 0..<(try uint32()) {
                _ = try string()
                _ = try string()
            }
        }
        return attributes
    }
}

struct SFTPWriter {
    private(set) var bytes: [UInt8] = []

    mutating func uint32(_ value: UInt32) {
        for shift in stride(from: 24, through: 0, by: -8) {
            bytes.append(UInt8(truncatingIfNeeded: value >> shift))
        }
    }

    mutating func uint64(_ value: UInt64) {
        for shift in stride(from: 56, through: 0, by: -8) {
            bytes.append(UInt8(truncatingIfNeeded: value >> shift))
        }
    }

    mutating func string(_ value: [UInt8]) {
        uint32(UInt32(value.count))
        bytes += value
    }

    mutating func string(_ value: String) {
        string(Array(value.utf8))
    }

    /// A length, the type, then the body — the framing every SFTP packet shares.
    func packet(type: SFTPPacketType) -> [UInt8] {
        var head = SFTPWriter()
        head.uint32(UInt32(bytes.count + 1))
        return head.bytes + [type.rawValue] + bytes
    }
}
