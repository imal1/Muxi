import CryptoKit
import NIOSSH
import Security
import Synchronization
import XCTest
@testable import Muxi

@MainActor
final class SSHIntegrationTests: XCTestCase {
    private var knownHosts: KnownHostStore!

    override func setUpWithError() throws {
        let suite = "SSHIntegrationTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        knownHosts = KnownHostStore(defaults: defaults)
        addTeardownBlock { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }
    }

    private func startServer(key: NIOSSHPublicKey? = nil) async throws -> LoopbackSSHServer {
        let server = try await LoopbackSSHServer(authorizedKey: key)
        addTeardownBlock { try await server.stop() }
        return server
    }

    private func profile(_ server: LoopbackSSHServer) -> ConnectionProfile {
        ConnectionProfile(host: server.host, port: server.port, username: LoopbackSSHServer.username,
                          password: LoopbackSSHServer.password)
    }

    func testShellNegotiatesTerminalEchoesInputResizesAndRunsIndependentCommand() async throws {
        let server = try await startServer()
        let transport = SSHTransport(knownHosts: knownHosts)
        let connected = expectation(description: "Connected after authentication and shell setup")
        let echoed = expectation(description: "Echo came back over the shell")
        let input = Array("hello 世界\r".utf8)
        let reader = Task {
            var stages: [String] = []
            var output: [UInt8] = []
            for await event in transport.events {
                switch event {
                case .stage(let name): stages.append(name)
                case .connected:
                    XCTAssertEqual(stages, ["TCP established", "Authentication complete", "Shell open"])
                    connected.fulfill()
                case .data(let bytes):
                    output += bytes
                    if output.suffix(input.count).elementsEqual(input) {
                        XCTAssertTrue(String(decoding: output, as: UTF8.self).contains("ready"))
                        echoed.fulfill()
                        return
                    }
                case .latency: break
                case .disconnected: return
                }
            }
        }
        defer {
            reader.cancel()
            transport.disconnect()
        }

        let host = profile(server)
        try await transport.connect(host, window: .init(cols: 80, rows: 24))
        await fulfillment(of: [connected], timeout: 5)
        transport.resize(.init(cols: 120, rows: 30))
        transport.write(input)
        await fulfillment(of: [echoed], timeout: 5)
        XCTAssertEqual(server.events.terminal, host.term)
        XCTAssertEqual(server.events.environment, host.environment)
        XCTAssertEqual(server.events.size, [120, 30])
        XCTAssertEqual(server.events.input, input)
        let output = try await transport.run("tmux list-windows")
        XCTAssertEqual(output, "3\n")
        XCTAssertEqual(server.events.commands, ["tmux list-windows"])
        XCTAssertEqual(knownHosts.hosts.first?.fingerprint, KnownHostStore.describe(server.hostKey.publicKey).fingerprint)
    }

    func testNamedLoopbackReportsResolutionPinsTheNameAndNoticesShellClosure() async throws {
        let server = try await LoopbackSSHServer(namedLoopback: true)
        addTeardownBlock { try await server.stop() }
        let transport = SSHTransport(knownHosts: knownHosts)
        let ready = expectation(description: "shell sent its greeting")
        let closed = expectation(description: "remote end closed the shell")
        let reader = Task {
            var stages: [String] = []
            var receivedGreeting = false
            for await event in transport.events {
                switch event {
                case .stage(let stage): stages.append(stage)
                case .connected:
                    XCTAssertEqual(stages, ["Name resolved", "TCP established", "Authentication complete", "Shell open"])
                case .data where !receivedGreeting:
                    receivedGreeting = true
                    ready.fulfill()
                case .disconnected:
                    closed.fulfill()
                    return
                default: break
                }
            }
        }
        defer {
            reader.cancel()
            transport.disconnect()
        }
        try await transport.connect(profile(server), window: .init(cols: 80, rows: 24))
        await fulfillment(of: [ready], timeout: 5)
        XCTAssertEqual(knownHosts.hosts.map(\.host), ["localhost"])
        try await server.closeShell()
        await fulfillment(of: [closed], timeout: 5)
    }

    func testPrivateKeyAuthenticatesAndChangedHostCannotOpenAnotherShell() async throws {
        let fresh = Curve25519.Signing.PrivateKey()
        let server = try await startServer(key: NIOSSHPrivateKey(ed25519Key: fresh).publicKey)
        let keys = SSHKeyStore(copyMatching: { _, result in
            result?.pointee = fresh.rawRepresentation as CFData
            return errSecSuccess
        })
        var host = profile(server)
        host.password = ""
        host.credential = .privateKey
        host.keyID = UUID()
        let transport = SSHTransport(knownHosts: knownHosts, keys: keys)
        defer { transport.disconnect() }
        try await transport.connect(host, window: .init(cols: 81, rows: 25))
        let output = try await transport.run("probe")
        XCTAssertEqual(output, "reply\n")

        let old = try XCTUnwrap(knownHosts.hosts.first)
        knownHosts.forget(old)
        let different = NIOSSHPrivateKey(ed25519Key: Curve25519.Signing.PrivateKey())
        try knownHosts.verify(host: host.host, port: host.port, key: different.publicKey)
        let retry = SSHTransport(knownHosts: knownHosts, keys: keys)
        defer { retry.disconnect() }
        do {
            try await retry.connect(host, window: .init(cols: 99, rows: 99))
            XCTFail("A changed host key must prevent opening the shell")
        } catch {
            XCTAssertEqual(SessionFailure(error).kind, .hostKeyChanged)
            XCTAssertEqual(knownHosts.hosts.first?.fingerprint, KnownHostStore.describe(different.publicKey).fingerprint)
            XCTAssertEqual(server.events.size, [81, 25])
        }
    }

    func testUnsupportedCredentialsAndMissingKeysFailBeforeDialling() async {
        let keys = SSHKeyStore(copyMatching: { _, _ in errSecItemNotFound })
        var host = ConnectionProfile(host: "127.0.0.1", port: 1, username: "tester", password: "")
        for (credential, id) in [(CredentialKind.agent, nil as UUID?), (.privateKey, nil), (.privateKey, UUID())] {
            host.credential = credential
            host.keyID = id
            let transport = SSHTransport(knownHosts: knownHosts, keys: keys)
            defer { transport.disconnect() }
            do {
                try await transport.connect(host, window: .init(cols: 10, rows: 10))
                XCTFail("Missing credentials must fail")
            } catch SSHTransportError.credentialUnsupported(let label) {
                XCTAssertEqual(credential, .agent)
                XCTAssertEqual(label, "Agent")
            } catch SSHTransportError.keyMissing {
                XCTAssertEqual(credential, .privateKey)
            } catch {
                XCTFail("Unexpected error \(error)")
            }
        }
    }

    func testOfflineCommandsFailAndNoInputIsQueued() async {
        let transport = SSHTransport(knownHosts: knownHosts)
        transport.write([9])
        transport.resize(.init(cols: 80, rows: 24))
        transport.disconnect()
        do {
            _ = try await transport.run("probe")
            XCTFail("An offline session cannot run commands")
        } catch SSHTransportError.notConnected {
            XCTAssertTrue(knownHosts.hosts.isEmpty)
        } catch {
            XCTFail("Unexpected error \(error)")
        }
    }

    func testPeerClosingAfterPasswordRejectionDoesNotStartAShell() async throws {
        let server = try await startServer()
        var host = profile(server)
        host.password = "incorrect"
        let transport = SSHTransport(knownHosts: knownHosts)
        defer { transport.disconnect() }
        do {
            try await transport.connect(host, window: .init(cols: 80, rows: 24))
            XCTFail("A wrong password must not open a channel")
        } catch {
            XCTAssertEqual(knownHosts.hosts.count, 1, "The peer should have completed key exchange")
            XCTAssertEqual(server.events.rejectedPasswords, 1)
            XCTAssertNil(server.events.terminal)
            XCTAssertTrue(server.events.input.isEmpty)
        }
    }

    func testRejectedPasswordEndsLoginEvenWhenPeerAllowsAnotherAttempt() async throws {
        let server = try await LoopbackSSHServer(passwordPolicy: .allowRetry)
        addTeardownBlock { try await server.stop() }
        var host = profile(server)
        host.password = "incorrect"
        let transport = SSHTransport(knownHosts: knownHosts)
        defer { transport.disconnect() }
        await expectAuthenticationFailure(passwordAllowed: true) { [host] in
            try await transport.connect(host, window: .init(cols: 80, rows: 24))
        }
        XCTAssertEqual(server.events.passwordAttempts, 1)
        XCTAssertEqual(server.events.rejectedPasswords, 1)
        XCTAssertNil(server.events.terminal)
    }

    @MainActor
    func testRejectedPasswordEndsSFTPLoginAndAllowsCorrectedCredentials() async throws {
        let server = try await LoopbackSSHServer(passwordPolicy: .allowRetry)
        addTeardownBlock { try await server.stop() }
        var host = profile(server)
        host.password = "incorrect"
        let files = FilesStore(knownHosts: knownHosts)
        defer { files.disconnect(host) }
        await expectAuthenticationFailure(passwordAllowed: true) { [host] in
            _ = try await files.client(for: host)
        }
        XCTAssertEqual(server.events.rejectedPasswords, 1)
        host.password = LoopbackSSHServer.password
        let client = try await files.client(for: host)
        let home = try await client.realPath(".")
        XCTAssertEqual(home, "/home/tester")
        XCTAssertEqual(server.events.passwordAttempts, 2)
        XCTAssertEqual(knownHosts.hosts.count, 1)
    }

    func testRejectedKeyEndsLoginWithoutFallingBackToAPassword() async throws {
        let authorized = NIOSSHPrivateKey(ed25519Key: Curve25519.Signing.PrivateKey())
        let server = try await startServer(key: authorized.publicKey)
        let other = Curve25519.Signing.PrivateKey()
        let keys = SSHKeyStore(copyMatching: { _, result in
            result?.pointee = other.rawRepresentation as CFData
            return errSecSuccess
        })
        var host = profile(server)
        host.credential = .privateKey
        host.keyID = UUID()
        let transport = SSHTransport(knownHosts: knownHosts, keys: keys)
        defer { transport.disconnect() }
        await expectAuthenticationFailure(passwordAllowed: false) { [host] in
            try await transport.connect(host, window: .init(cols: 80, rows: 24))
        }
        XCTAssertEqual(server.events.passwordAttempts, 0)
        XCTAssertNil(server.events.terminal)
    }

    private func expectAuthenticationFailure(
        passwordAllowed: Bool,
        file: StaticString = #filePath, line: UInt = #line,
        _ connect: @escaping @MainActor () async throws -> Void
    ) async {
        let finished = expectation(description: "Authentication ended without waiting for the peer to disconnect")
        let attempt = Task {
            defer { finished.fulfill() }
            do {
                try await connect()
                XCTFail("Invalid credentials must not open a channel", file: file, line: line)
            } catch {
                guard !Task.isCancelled else { return }
                guard case SSHTransportError.authenticationRefused(let advertised) = error else {
                    return XCTFail("Expected a login rejection, got \(error)", file: file, line: line)
                }
                XCTAssertEqual(advertised, passwordAllowed, file: file, line: line)
                let failure = SessionFailure(error)
                XCTAssertEqual(failure.kind, .authentication, file: file, line: line)
                XCTAssertEqual(failure.summary.contains("password"), passwordAllowed, file: file, line: line)
            }
        }
        await fulfillment(of: [finished], timeout: 5)
        attempt.cancel()
    }

    @MainActor
    func testDisconnectCancelsPendingAuthentication() async throws {
        let server = try await LoopbackSSHServer(passwordPolicy: .withholdReply)
        addTeardownBlock { try await server.stop() }
        let transport = SSHTransport(knownHosts: knownHosts)
        let session = TerminalSession(profile: profile(server), makeTransport: { transport })
        let finished = expectation(description: "Cancelled connection returned")
        let attempt = Task {
            await session.connect()
            finished.fulfill()
        }
        defer { attempt.cancel() }
        let deadline = ContinuousClock.now + .seconds(5)
        while server.events.passwordAttempts == 0 && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertEqual(server.events.passwordAttempts, 1)
        XCTAssertEqual(server.events.rejectedPasswords, 0)
        XCTAssertEqual(session.state, .connecting)
        session.disconnect()
        await fulfillment(of: [finished], timeout: 5)
        XCTAssertEqual(session.state, .disconnected)
        XCTAssertNil(server.events.terminal)
    }

    func testTransportErrorsIdentifyTheRefusedOperation() {
        let cases: [(SSHTransportError, String)] = [
            (.pseudoTerminalRefused, "allocate a terminal"),
            (.shellRefused, "start a shell"),
            (.execRefused, "run the command"),
            (.notConnected, "no connection"),
            (.keyMissing, "another key"),
            (.credentialUnsupported("Agent"), "Agent")
        ]
        for (error, fragment) in cases {
            XCTAssertTrue(error.localizedDescription.contains(fragment))
        }
        let change = SSHTransportError.hostKeyChanged(expected: "old-key", actual: "new-key")
        XCTAssertTrue(change.localizedDescription.contains("old-key"))
        XCTAssertTrue(change.localizedDescription.contains("new-key"))
    }

    @MainActor
    func testFilesReuseALiveConnectionAndResumeOnAFreshChannel() async throws {
        let server = try await startServer()
        let host = profile(server)
        let store = FilesStore(knownHosts: knownHosts)
        defer { store.disconnect(host) }

        let first = try await store.client(for: host)
        let existing = try await store.client(for: host)
        XCTAssertTrue(first === existing)
        let home = try await first.realPath(".")
        XCTAssertEqual(home, "/home/tester")
        let entries = try await first.list(home)
        XCTAssertEqual(entries.map(\.name), ["hello.txt", "docs", "private.txt"])
        let directory = try XCTUnwrap(entries.first(where: \.isDirectory))
        XCTAssertEqual(directory.name, "docs")
        let subdirectory = try await first.list(home + "/docs")
        XCTAssertEqual(subdirectory, [])

        first.fail(SFTPError.disconnected)
        let next = try await store.client(for: host)
        XCTAssertFalse(first === next)
        let tail = try await next.read(home + "/hello.txt", offset: 6, length: 4)
        XCTAssertEqual(String(decoding: tail, as: UTF8.self), "from")
        XCTAssertEqual(knownHosts.hosts.count, 1)
    }

    @MainActor
    func testTransferQueueDeduplicatesPathsAndMovesBytesInBothDirections() async throws {
        let server = try await startServer()
        let host = profile(server)
        let store = FilesStore(knownHosts: knownHosts)
        let local = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let payload = Data((0..<70000).map { UInt8(truncatingIfNeeded: $0) })
        try payload.write(to: local)
        defer {
            store.disconnect(host)
            try? FileManager.default.removeItem(at: local)
        }
        store.upload(local, to: "/home/tester", on: host)
        store.upload(local, to: "/home/tester/", on: host)
        XCTAssertEqual(store.transfers.count, 1)
        let upload = try XCTUnwrap(store.transfers.first)
        XCTAssertEqual(upload.path, "/home/tester/" + local.lastPathComponent)
        try await waitForTransfer(upload)
        XCTAssertEqual(server.events.upload, Array(payload))
        XCTAssertEqual(upload.fraction, 1)
        XCTAssertNil(upload.remaining)

        let file = SFTPEntry(name: UUID().uuidString, attributes: .init(size: UInt64(SFTPFixture.contents.count)))
        let path = "/home/tester/" + file.name
        store.download(file, at: path, from: host)
        store.download(file, at: path, from: host)
        XCTAssertEqual(store.transfers.count, 2)
        let download = try XCTUnwrap(store.transfers.last)
        defer { try? FileManager.default.removeItem(at: download.destination) }
        try await waitForTransfer(download)
        XCTAssertEqual(try Data(contentsOf: download.destination), Data(SFTPFixture.contents))
        store.clearFinished()
        XCTAssertTrue(store.transfers.isEmpty)
    }

    @MainActor
    func testInterruptedDownloadCanBeRetriedAndCancelled() async throws {
        let fresh = Curve25519.Signing.PrivateKey()
        let server = try await startServer(key: NIOSSHPrivateKey(ed25519Key: fresh).publicKey)
        var host = profile(server)
        host.credential = .privateKey
        host.keyID = UUID()
        let reads = Mutex(0)
        let keys = SSHKeyStore(copyMatching: { _, result in
            reads.withLock { count in
                count += 1
                guard count > 1 else { return errSecItemNotFound }
                result?.pointee = fresh.rawRepresentation as CFData
                return errSecSuccess
            }
        })
        let store = FilesStore(keys: keys, knownHosts: knownHosts)
        defer { store.disconnect(host) }
        let entry = SFTPEntry(name: UUID().uuidString, attributes: .init(size: UInt64(SFTPFixture.contents.count)))
        store.download(entry, at: "/home/tester/hello.txt", from: host)
        let transfer = try XCTUnwrap(store.transfers.first)
        defer { try? FileManager.default.removeItem(at: transfer.destination) }
        XCTAssertEqual(transfer.fraction, 0)
        let deadline = ContinuousClock.now + .seconds(5)
        while !transfer.state.isInterrupted && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertEqual(transfer.state, .interrupted(SSHTransportError.keyMissing.localizedDescription))
        store.clearFinished()
        XCTAssertEqual(store.transfers.count, 1)
        // The interruption is published before the first Task releases its slot.
        // Wait for a retry to be accepted, then require a single new connection.
        let retryDeadline = ContinuousClock.now + .seconds(5)
        while transfer.state.isInterrupted && ContinuousClock.now < retryDeadline {
            store.resumeInterrupted()
            if transfer.state.isInterrupted { await Task.yield() }
        }
        XCTAssertEqual(transfer.state, .running)
        try await waitForTransfer(transfer)
        XCTAssertEqual(reads.withLock { $0 }, 2)
        XCTAssertEqual(try Data(contentsOf: transfer.destination), Data(SFTPFixture.contents))
        store.cancel(transfer)
        XCTAssertTrue(store.transfers.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: transfer.destination.path))
    }

    @MainActor
    private func waitForTransfer(_ transfer: FileTransfer) async throws {
        let deadline = ContinuousClock.now + .seconds(10)
        while transfer.state == .running && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertEqual(transfer.state, .finished)
    }
}
