import Foundation

/// One host's SFTP connection and the downloads pulled from it.
///
/// App-level rather than owned by the Files tab, because a transfer outlives the
/// screen it was started from: leaving the tab, or leaving the app, must not stop
/// bytes arriving.
@MainActor
final class FilesStore: ObservableObject {
    @Published private(set) var transfers: [FileTransfer] = []

    private let keys: SSHKeyStore
    private let knownHosts: KnownHostStore
    private var connections: [UUID: SFTPConnection] = [:]
    private var clients: [UUID: SFTPClient] = [:]

    init(keys: SSHKeyStore = .shared, knownHosts: KnownHostStore = .shared) {
        self.keys = keys
        self.knownHosts = knownHosts
    }

    /// The connection for a profile, dialled if there is not one already. A
    /// connection that has ended is replaced rather than reported: the user asked
    /// to see a directory, and reconnecting is what that takes.
    func client(for profile: ConnectionProfile) async throws -> SFTPClient {
        if let existing = clients[profile.id], existing.isLive { return existing }
        connections[profile.id]?.disconnect()

        let connection = SFTPConnection(profile: profile, keys: keys, knownHosts: knownHosts)
        connections[profile.id] = connection
        do {
            let client = try await connection.connect()
            clients[profile.id] = client
            return client
        } catch {
            // Release the failed login's event loop without closing a newer retry.
            if connections[profile.id] === connection { disconnect(profile) }
            throw error
        }
    }

    func disconnect(_ profile: ConnectionProfile) {
        connections[profile.id]?.disconnect()
        connections[profile.id] = nil
        clients[profile.id] = nil
    }

    // MARK: Transfers

    func download(_ entry: SFTPEntry, at path: String, from profile: ConnectionProfile) {
        // Asking twice for the same file is a mis-tap, not a second copy.
        guard !transfers.contains(where: { $0.path == path && $0.state != .finished }) else { return }
        let transfer = FileTransfer(name: entry.name, path: path, total: entry.size) { [weak self] in
            guard let self else { throw SFTPError.disconnected }
            return try await self.client(for: profile)
        }
        transfers.append(transfer)
        transfer.start()
    }

    /// The other direction. The file is already a copy in this app's own temporary
    /// directory by the time it gets here — see `FileListView.upload` — so there is
    /// no security-scoped URL to keep alive for the length of the transfer.
    func upload(_ local: URL, to directory: String, on profile: ConnectionProfile) {
        let name = local.lastPathComponent
        let path = directory.hasSuffix("/") ? directory + name : directory + "/" + name
        guard !transfers.contains(where: { $0.path == path && $0.state != .finished }) else { return }
        let size = (try? local.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
        let transfer = FileTransfer(
            name: name,
            path: path,
            total: UInt64(size),
            direction: .upload,
            destination: local
        ) { [weak self] in
            guard let self else { throw SFTPError.disconnected }
            return try await self.client(for: profile)
        }
        transfers.append(transfer)
        transfer.start()
    }

    func cancel(_ transfer: FileTransfer) {
        transfer.cancel()
        transfers.removeAll { $0 === transfer }
    }

    func clearFinished() {
        transfers.removeAll { $0.state == .finished }
    }

    /// The app came back to the foreground. Anything the connection took with it
    /// when it died picks up from the byte it stopped at.
    func resumeInterrupted() {
        for transfer in transfers where transfer.state.isInterrupted {
            transfer.start()
        }
    }
}

/// One transfer, from the tap that started it to the file at the other end.
///
/// Its own object rather than a struct in a list: it is long-lived, it publishes
/// progress several times a second, and redrawing the whole directory for each
/// chunk would be the most expensive thing on the screen.
@MainActor
final class FileTransfer: ObservableObject, Identifiable {
    enum State: Equatable {
        case running
        case interrupted(String)
        case finished

        var isInterrupted: Bool {
            if case .interrupted = self { return true }
            return false
        }
    }

    /// Which way the bytes go. The two share everything but the three lines that
    /// move them, which is why this is a flag rather than a second class.
    enum Direction {
        case download
        case upload
    }

    let id = UUID()
    let name: String
    /// The absolute remote path. Also what tells two transfers apart.
    let path: String
    let total: UInt64
    let direction: Direction
    /// The local end. Where the bytes land for a download, where they come from for
    /// an upload. A partial download keeps its name: the offset in it is what a
    /// resumed transfer asks from.
    let destination: URL

    @Published private(set) var received: UInt64 = 0
    @Published private(set) var state: State = .running
    /// Bytes a second over the last sample, or nil until there is one.
    @Published private(set) var speed: Double?

    private let client: () async throws -> SFTPClient
    private var task: Task<Void, Never>?
    private var sampledAt = Date()
    private var sampledBytes: UInt64 = 0

    init(
        name: String,
        path: String,
        total: UInt64,
        direction: Direction = .download,
        destination: URL? = nil,
        client: @escaping () async throws -> SFTPClient
    ) {
        self.name = name
        self.path = path
        self.total = total
        self.direction = direction
        self.destination = destination ?? Self.downloads.appendingPathComponent(name)
        self.client = client
    }

    static var downloads: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let downloads = base.appendingPathComponent("Downloads", isDirectory: true)
        try? FileManager.default.createDirectory(at: downloads, withIntermediateDirectories: true)
        return downloads
    }

    var fraction: Double {
        guard total > 0 else { return 0 }
        return min(1, Double(received) / Double(total))
    }

    /// Nil while there is no speed to divide by, and while the answer would be a
    /// guess from one sample.
    var remaining: TimeInterval? {
        guard let speed, speed > 0, total > received else { return nil }
        return Double(total - received) / speed
    }

    /// Starts, or picks up where a dropped connection left it. The file on disk is
    /// the record of what already arrived, so there is no state to restore beyond
    /// its size.
    func start() {
        guard task == nil else { return }
        state = .running
        task = Task { [weak self] in
            await self?.run()
            await MainActor.run { self?.task = nil }
        }
    }

    func cancel() {
        task?.cancel()
        task = nil
        // A partial file that keeps the name of a whole one is worse than no file:
        // it is the one a user would open a week later and believe. Only ours to
        // delete on the way down — on the way up the local file is the user's.
        if direction == .download {
            try? FileManager.default.removeItem(at: destination)
        }
    }

    /// One pass over the file, from whatever is already at the far end to the end
    /// of it. Not private, so a test can await a transfer rather than race its
    /// `Task`.
    func run() async {
        do {
            let client = try await client()
            switch direction {
            case .download: try await pull(from: client)
            case .upload: try await push(to: client)
            }
            state = .finished
        } catch {
            guard !Task.isCancelled else { return }
            state = .interrupted(error.localizedDescription)
        }
    }

    private func pull(from client: SFTPClient) async throws {
        let handle = try await client.open(path)
        defer { Task { await client.close(handle) } }

        let file = try openFile()
        defer { try? file.close() }
        received = UInt64(try file.seekToEnd())
        sample(reset: true)

        while received < total {
            if Task.isCancelled { return }
            let chunk = try await client.read(handle, offset: received, length: 32_768)
            if chunk.isEmpty { break }
            try file.write(contentsOf: chunk)
            received += UInt64(chunk.count)
            sample(reset: false)
        }
    }

    /// The host's own copy is the record of what already arrived, the same way the
    /// file on disk is on the way down: a resumed upload asks the host how far it
    /// got and carries on from there rather than starting the file again.
    private func push(to client: SFTPClient) async throws {
        let handle = try await client.create(path)
        defer { Task { await client.close(handle) } }

        let file = try FileHandle(forReadingFrom: destination)
        defer { try? file.close() }
        received = min((try? await client.stat(path).size) ?? 0, total)
        try file.seek(toOffset: received)
        sample(reset: true)

        while received < total {
            if Task.isCancelled { return }
            guard let chunk = try file.read(upToCount: 32_768), !chunk.isEmpty else { break }
            try await client.write(handle, offset: received, bytes: [UInt8](chunk))
            received += UInt64(chunk.count)
            sample(reset: false)
        }
    }

    private func openFile() throws -> FileHandle {
        if !FileManager.default.fileExists(atPath: destination.path) {
            FileManager.default.createFile(atPath: destination.path, contents: nil)
        }
        return try FileHandle(forWritingTo: destination)
    }

    /// Over a second at a time rather than per chunk: a figure recomputed from a
    /// 32 kB read jumps around too much to read.
    private func sample(reset: Bool) {
        let now = Date()
        let elapsed = now.timeIntervalSince(sampledAt)
        if reset {
            sampledAt = now
            sampledBytes = received
            speed = nil
            return
        }
        guard elapsed >= 1 else { return }
        speed = Double(received - sampledBytes) / elapsed
        sampledAt = now
        sampledBytes = received
    }
}
