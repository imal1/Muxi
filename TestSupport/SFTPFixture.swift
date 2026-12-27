import NIOCore

/// Minimal SFTP v3 peer, intentionally independent of the app's packet codec.
/// The home directory contains an empty directory and two small files.
final class SFTPFixture {
    static let contents = Array("hello from Muxi\n".utf8)
    private var inbox = ByteBuffer()
    private var directory = ""
    private var listed = false

    func receive(_ bytes: ByteBuffer, uploaded: ([UInt8]) -> Void, reply: (ByteBuffer) -> Void) {
        inbox.writeImmutableBuffer(bytes)
        while let length: UInt32 = inbox.getInteger(at: inbox.readerIndex),
              inbox.readableBytes >= Int(length) + 4 {
            inbox.moveReaderIndex(forwardBy: 4)
            guard var body = inbox.readSlice(length: Int(length)),
                  let type: UInt8 = body.readInteger(), let id: UInt32 = body.readInteger() else { return }
            var packet = ByteBuffer()
            packet.writeInteger(UInt32(0))
            switch type {
            case 1: // INIT
                packet.writeInteger(UInt8(2))
                packet.writeInteger(UInt32(3))
            case 16: // REALPATH
                packet.names(id, [("/home/tester", 0o040755)])
            case 11: // OPENDIR
                directory = body.path() ?? ""
                listed = false
                packet.handle(id)
            case 12: // READDIR
                if listed || directory.hasSuffix("/docs") {
                    packet.status(id, 1)
                } else {
                    packet.names(id, [("hello.txt", 0o100644), ("docs", 0o040755), ("private.txt", 0o100600)])
                    listed = true
                }
            case 3: // OPEN
                packet.handle(id)
            case 5: // READ
                _ = body.path()
                let offset = body.readInteger(as: UInt64.self) ?? .max
                let count = body.readInteger(as: UInt32.self) ?? 0
                if offset < Self.contents.count {
                    packet.header(103, id)
                    let slice = Self.contents.dropFirst(Int(offset)).prefix(Int(count))
                    packet.writeInteger(UInt32(slice.count))
                    packet.writeBytes(slice)
                } else {
                    packet.status(id, 1)
                }
            case 6: // WRITE
                _ = body.path()
                _ = body.readInteger(as: UInt64.self)
                guard let size: UInt32 = body.readInteger(), let data = body.readBytes(length: Int(size)) else { return }
                uploaded(data)
                packet.status(id, 0)
            case 4: // CLOSE
                packet.status(id, 0)
            case 17: // STAT of a new upload
                packet.status(id, 2)
            default:
                packet.status(id, 8)
            }
            packet.setInteger(UInt32(packet.readableBytes - 4), at: 0)
            reply(packet)
        }
        inbox.discardReadBytes()
    }
}

private extension ByteBuffer {
    mutating func path() -> String? {
        guard let count: UInt32 = readInteger() else { return nil }
        return readString(length: Int(count))
    }

    mutating func field(_ string: String) {
        writeInteger(UInt32(string.utf8.count))
        writeString(string)
    }

    mutating func header(_ type: UInt8, _ id: UInt32) {
        writeInteger(type)
        writeInteger(id)
    }

    mutating func handle(_ id: UInt32) {
        header(102, id)
        field("h")
    }

    mutating func status(_ id: UInt32, _ code: UInt32) {
        header(101, id)
        writeInteger(code)
        field("")
        field("")
    }

    mutating func names(_ id: UInt32, _ entries: [(String, UInt32)]) {
        header(104, id)
        writeInteger(UInt32(entries.count))
        for (name, permissions) in entries {
            field(name)
            field(name)
            writeInteger(UInt32(5)) // SIZE and PERMISSIONS
            writeInteger(UInt64(SFTPFixture.contents.count))
            writeInteger(permissions)
        }
    }
}
