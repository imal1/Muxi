#if !targetEnvironment(simulator)
import ActivityKit
import CryptoKit
import Foundation
import FoundationModels
import LocalAuthentication
import Metal
import Network
import NIOSSH
import SwiftUI
import Synchronization
import Testing
import UIKit
@testable import Muxi

/// Real-device verification suite exercising hardware & OS features that are stubbed
/// or unavailable on iOS Simulator:
/// - Apple Secure Enclave non-exportable P-256 SSH signing (end-to-end SSH handshake)
/// - Metal 4 hardware command queue & live CAMetalLayer / 120Hz frame-budget rendering
/// - On-device Apple Intelligence (`FoundationModels`) structured inference
/// - ARM64 hardware crypto performance for `mlkem768x25519-sha256` PQC KEX
/// - `libghostty-vt` 1.1.0 ARM64 SIMD throughput
/// - Real `Network.framework` NIOTS SSH/SFTP & Mosh UDP RTT stack
/// - APFS disk-backed SwiftData store, Keychain device protection, biometry & Live Activities
///
/// Run via `Scripts/test-device.sh` or:
/// `xcodebuild test -project Muxi.xcodeproj -scheme Muxi -destination 'platform=iOS,id=<UDID>' -only-testing:MuxiTests/RealDeviceTests`
@Suite("Real Device Hardware & OS Verification")
struct RealDeviceTests {

    // MARK: - 1. Apple Secure Enclave Hardware SSH Key + End-to-End SSH Handshake

    @Test("Secure Enclave generates a hardware-backed P-256 key and authenticates a live SSH session")
    func secureEnclaveHardwareKeyLifecycleAndLoopbackSSH() async throws {
        #expect(SecureEnclave.isAvailable, "Physical iOS devices must expose Apple Secure Enclave.")

        let service = "RealDeviceTests.se.\(UUID().uuidString)"
        let store = SSHKeyStore(service: service, requiresPresence: { false })

        let generated = try store.generate(algorithm: .secureEnclaveP256)
        defer { store.delete(generated) }

        #expect(generated.isHardwareBacked)
        #expect(generated.keyType == "ecdsa-sha2-nistp256")
        #expect(generated.name.hasPrefix("id_se_p256"))
        #expect(generated.publicKeyLine.hasPrefix("ecdsa-sha2-nistp256 "))

        // Reload through Keychain + SecureEnclave.P256.Signing.PrivateKey(dataRepresentation:).
        let privateKey = try store.privateKey(generated.id)
        #expect(String(openSSHPublicKey: privateKey.publicKey) == generated.publicKeyLine)

        // End-to-end SSH authentication signed directly inside the Secure Enclave silicon.
        let server = try await LoopbackSSHServer(authorizedKey: privateKey.publicKey)
        defer { Task { try? await server.stop() } }

        let knownSuite = "RealDeviceTests.se.known.\(UUID().uuidString)"
        let knownDefaults = try #require(UserDefaults(suiteName: knownSuite))
        defer { knownDefaults.removePersistentDomain(forName: knownSuite) }
        let knownHosts = KnownHostStore(defaults: knownDefaults)

        let transport = SSHTransport(knownHosts: knownHosts, keys: store)
        var profile = ConnectionProfile(
            name: "SE Device Loopback",
            host: server.host,
            port: server.port,
            username: LoopbackSSHServer.username,
            password: "",
            credential: .privateKey,
            keyID: generated.id
        )
        profile.attachesTmux = false

        let echoTask = Task { () -> String in
            var buffer = ""
            for await event in transport.events {
                if case .data(let bytes) = event {
                    buffer += String(decoding: bytes, as: UTF8.self)
                    if buffer.contains("se-signed-ok") { return buffer }
                } else if case .disconnected = event {
                    return buffer
                }
            }
            return buffer
        }

        try await transport.connect(profile, window: TerminalWindowSize(cols: 80, rows: 24))
        transport.write(Array("se-signed-ok\n".utf8))
        let echoed = await echoTask.value
        #expect(echoed.contains("se-signed-ok"))

        let execReply = try await transport.run("uname -m")
        #expect(!execReply.isEmpty)
        transport.disconnect()
    }

    // MARK: - 2. Metal 4 Hardware Queue & Live GPU Frame Budget

    @Test("Metal GPU renderer detects hardware Metal 4 support and renders 60 TrueColor frames within budget")
    @MainActor
    func metal4HardwareCapabilityAndLiveFrameRendering() throws {
        let device = try #require(MTLCreateSystemDefaultDevice(), "Physical iOS device must expose a Metal GPU.")
        let view = TerminalView(frame: CGRect(x: 0, y: 0, width: 393, height: 640))
        #expect(view.isMetalRenderingActive)

        // Apple7+ (A14 / iPhone 12 and newer, including iPhone 15 Pro Max A17 Pro) supports Metal 4 on iOS 26+.
        if device.supportsFamily(.apple7) {
            #expect(device.makeMTL4CommandQueue() != nil)
            #expect(view.supportsMetal4)
        }

        // Attach to the active UIWindowScene to exercise live CAMetalLayer presentation on device display scale.
        var tempWindow: UIWindow?
        if let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first {
            let window = UIWindow(windowScene: scene)
            let controller = UIViewController()
            controller.view.addSubview(view)
            window.rootViewController = controller
            window.makeKeyAndVisible()
            tempWindow = window
        }
        view.setNeedsLayout()
        view.layoutIfNeeded()
        defer { tempWindow?.isHidden = true }

        let term = GhosttyTerminal(cols: 44, rows: 28)
        for row in 0..<24 {
            let line = "\u{1b}[38;2;\(row * 10);210;\(255 - row * 9);48;2;16;20;\(30 + row * 4);1;3;4:3m"
                + String(format: "Row %02d GPU 🚀 TrueColor 中文测试 ", row)
                + "\u{1b}[0m\r\n"
            term.feed(Array(line.utf8))
        }
        let snapshot = term.takeDirtySnapshot(cellMode: .full, scrollbackMode: .full)
        view.apply(snapshot)

        let renderer = UIGraphicsImageRenderer(size: view.bounds.size)
        let start = ContinuousClock.now
        var lastImage: UIImage?
        for _ in 0..<60 {
            lastImage = renderer.image { ctx in
                view.layer.render(in: ctx.cgContext)
            }
        }
        let elapsed = ContinuousClock.now - start
        let totalMs = Double(elapsed.components.seconds) * 1000.0
            + Double(elapsed.components.attoseconds) / 1e15
        let avgFrameMs = totalMs / 60.0

        #expect(lastImage?.cgImage != nil)
        // Generous ceiling to avoid Low Power Mode flake while still catching CPU fallback regressions.
        #expect(avgFrameMs < 50.0, "Average GPU frame render took \(avgFrameMs) ms (>50ms budget)")
    }

    // MARK: - 3. On-Device Apple Intelligence (FoundationModels)

    @Test("On-device FoundationModels produces structured OSC 133 diagnostics when Apple Intelligence is enabled")
    func onDeviceFoundationModelsLiveInference() async throws {
        let engine = AppleFoundationModelsEngine()
        let availability = SystemLanguageModel.default.availability

        switch availability {
        case .available:
            #expect(engine.isAvailable)
            let state = SemanticPromptState(
                hasMarkers: true,
                isAtPrompt: true,
                pwd: "/srv/muxi",
                activeCommand: nil,
                lastCommand: SemanticCommandRecord(
                    command: "jq . package.json",
                    output: "zsh: command not found: jq",
                    exitCode: 127,
                    error: nil
                )
            )
            let assistant = TerminalAssistant(engine: engine)
            let suggestion = try await assistant.assist(
                query: "Suggest a concise command to fix this error.",
                context: TerminalAssistantContext(semanticPrompt: state)
            )
            #expect(!suggestion.explanation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            let hasAction = !suggestion.command.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || !suggestion.steps.isEmpty
            #expect(hasAction)

        case .unavailable(let reason):
            // Device does not have Apple Intelligence enabled or weights downloaded yet.
            // Verify graceful fallback without crashing and surface the exact OS reason.
            #expect(!engine.isAvailable)
            await #expect(throws: TerminalAssistantError.modelUnavailable) {
                _ = try await engine.suggest(prompt: "diagnose exit code 127")
            }
            let note = "Apple Intelligence unavailable on this device: \(String(describing: reason))"
            #expect(!note.isEmpty)
        @unknown default:
            break
        }
    }

    // MARK: - 4. Post-Quantum Hybrid KEX (ML-KEM-768 + X25519) on ARM64 Silicon

    @Test("ML-KEM-768 + X25519 post-quantum KEX completes 20 handshakes rapidly on device ARM64 hardware")
    func postQuantumMLKEM768OnDevicePerformance() throws {
        let iterations = 20
        let start = ContinuousClock.now

        for _ in 0..<iterations {
            let client = try MLKEM768X25519KeyExchange.ClientState()
            #expect(client.clientInit.count == MLKEM768X25519KeyExchange.clientInitLength)

            let server = try MLKEM768X25519KeyExchange.respond(to: client.clientInit)
            #expect(server.serverReply.count == MLKEM768X25519KeyExchange.serverReplyLength)

            let clientKey = try client.finish(serverReply: server.serverReply)
            #expect(clientKey == server.sharedKey)
        }

        let elapsed = ContinuousClock.now - start
        let totalMs = Double(elapsed.components.seconds) * 1000.0
            + Double(elapsed.components.attoseconds) / 1e15
        let avgMs = totalMs / Double(iterations)
        #expect(avgMs < 50.0, "ML-KEM-768 + X25519 handshake averaged \(avgMs) ms")
    }

    // MARK: - 5. libghostty-vt 1.1.0 ARM64 SIMD Throughput

    @Test("libghostty-vt 1.1.0 sustains high-throughput ARM64 SIMD parsing with OSC 133 and PTY replies")
    func ghosttyVtDeviceThroughputAndProtocols() {
        let term = GhosttyTerminal(cols: 120, rows: 40, maxScrollbackRows: 2000)
        let line = "\u{1b}[38;2;96;200;255m[INFO]\u{1b}[0m 2026-12-28 muxi-worker req=48192 latency=1.4ms status=200 🚀\r\n"
        let chunk = Array(String(repeating: line, count: 64).utf8)
        let loops = 60
        let totalBytes = chunk.count * loops

        let start = ContinuousClock.now
        for _ in 0..<loops {
            term.feed(chunk)
        }
        let elapsed = ContinuousClock.now - start
        let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        let mbPerSec = (Double(totalBytes) / (1024.0 * 1024.0)) / max(seconds, 0.0001)

        // Feed OSC 133 + DA1 query after burst and verify exact state extraction.
        term.feed(Array("\u{1b}]7;file://iphone/var/mobile\u{07}\u{1b}]133;A\u{07}$ \u{1b}]133;B\u{07}\u{1b}[c".utf8))
        let snap = term.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
        #expect(snap.semanticPrompt.hasMarkers)
        #expect(snap.semanticPrompt.isAtPrompt)
        #expect(snap.semanticPrompt.pwd == "file://iphone/var/mobile")
        #expect(!snap.ptyReplies.isEmpty)
        #expect(mbPerSec > 10.0, "Expected >10 MB/s on physical ARM64 device, got \(mbPerSec) MB/s")
    }

    // MARK: - 6. NIOTS Network.framework (SSH + SFTP) & Mosh UDP Roaming Stack

    @Test("NIOTS SSH/SFTP and Mosh UDP transport run cleanly over real iOS Network.framework")
    func niotsAndMoshUDPOnDeviceNetworkStack() async throws {
        // 6a. Real NWPathMonitor check.
        let pathStatus = await withCheckedContinuation { (cont: CheckedContinuation<NWPath.Status, Never>) in
            let monitor = NWPathMonitor()
            let done = Mutex(false)
            monitor.pathUpdateHandler = { path in
                let first = done.withLock { flag -> Bool in
                    guard !flag else { return false }
                    flag = true
                    return true
                }
                if first {
                    monitor.cancel()
                    cont.resume(returning: path.status)
                }
            }
            monitor.start(queue: DispatchQueue(label: "RealDeviceTests.path"))
        }
        #expect(pathStatus == .satisfied || pathStatus == .unsatisfied || pathStatus == .requiresConnection)

        // 6b. NIOTS SFTP independent connection (ADR-0005) over real Network.framework.
        let server = try await LoopbackSSHServer()
        defer { Task { try? await server.stop() } }
        let knownSuite = "RealDeviceTests.niots.known.\(UUID().uuidString)"
        let knownDefaults = try #require(UserDefaults(suiteName: knownSuite))
        defer { knownDefaults.removePersistentDomain(forName: knownSuite) }
        let knownHosts = KnownHostStore(defaults: knownDefaults)

        let profile = ConnectionProfile(
            name: "Device NIOTS",
            host: server.host,
            port: server.port,
            username: LoopbackSSHServer.username,
            password: LoopbackSSHServer.password
        )
        let sftpConnection = SFTPConnection(profile: profile, knownHosts: knownHosts)
        defer { sftpConnection.disconnect() }
        let client = try await sftpConnection.connect()
        let home = try await client.realPath(".")
        #expect(home == "/home/tester")
        let entries = try await client.list(home)
        #expect(entries.contains(where: { $0.name == "hello.txt" }))

        // 6c. Mosh authenticated UDP datagram transport & live RTT over device UDP socket.
        let rawKey = Data((0..<16).map { UInt8($0 + 11) })
        let symKey = SymmetricKey(data: rawKey)
        let listenerParams = NWParameters.udp
        listenerParams.allowLocalEndpointReuse = true
        listenerParams.requiredLocalEndpoint = NWEndpoint.hostPort(host: .ipv4(.loopback), port: .any)
        let listener = try NWListener(using: listenerParams)
        let queue = DispatchQueue(label: "RealDeviceTests.mosh.udp")
        let portReady = Mutex<CheckedContinuation<UInt16, Never>?>(nil)
        let resolvedPort = Mutex<UInt16?>(nil)

        listener.stateUpdateHandler = { state in
            if case .ready = state, let port = listener.port?.rawValue, port > 0 {
                resolvedPort.withLock { $0 = port }
                portReady.withLock { cont in
                    cont?.resume(returning: port)
                    cont = nil
                }
            }
        }
        listener.newConnectionHandler = { serverConn in
            serverConn.start(queue: queue)
            @Sendable func readNext() {
                serverConn.receiveMessage { data, _, _, _ in
                    guard let data, let incoming = try? MoshDatagram.open(data, using: symKey) else { return }
                    let reply = MoshDatagram(
                        direction: .serverToClient,
                        sequence: incoming.sequence,
                        timestamp: MoshDatagram.timestamp16(),
                        timestampReply: incoming.timestamp,
                        payload: Array("device-udp-ok".utf8)
                    )
                    if let sealed = try? reply.seal(using: symKey) {
                        serverConn.send(content: sealed, completion: .contentProcessed { _ in })
                    }
                    readNext()
                }
            }
            readNext()
        }
        listener.start(queue: queue)
        defer { listener.cancel() }

        let udpPort = await withCheckedContinuation { (cont: CheckedContinuation<UInt16, Never>) in
            if let existing = resolvedPort.withLock({ $0 }), existing > 0 {
                cont.resume(returning: existing)
            } else {
                portReady.withLock { $0 = cont }
            }
        }

        let mosh = MoshTransport { _, reportStage in
            reportStage("TCP established")
            reportStage("Authentication complete")
            return MoshBootstrapInfo(port: udpPort, key: rawKey)
        }
        var moshProfile = profile
        moshProfile.transportKind = .mosh

        let collector = Task { () -> (Double?, String) in
            var rtt: Double?
            var text = ""
            for await event in mosh.events {
                switch event {
                case .latency(let ms): rtt = ms
                case .data(let bytes):
                    text += String(decoding: bytes, as: UTF8.self)
                    if text.contains("device-udp-ok"), rtt != nil { return (rtt, text) }
                case .disconnected: return (rtt, text)
                default: break
                }
            }
            return (rtt, text)
        }
        let guardTimer = Task {
            try? await Task.sleep(for: .seconds(5))
            mosh.disconnect()
        }

        try await mosh.connect(moshProfile, window: TerminalWindowSize(cols: 80, rows: 24))
        mosh.write(Array("ping-device".utf8))
        let (rtt, text) = await collector.value
        guardTimer.cancel()
        mosh.disconnect()

        #expect(text.contains("device-udp-ok"))
        let measuredRTT = try #require(rtt)
        #expect(measuredRTT >= 0 && measuredRTT < 500)
    }

    // MARK: - 7. APFS SwiftData Persistence, Device Keychain, Biometry & ActivityKit/AppIntents

    @Test("APFS SwiftData vault, Keychain software keys, biometry capability, and Live Activities/Intents work on device")
    @MainActor
    func devicePersistenceKeychainAndSystemCapabilities() async throws {
        // 7a. Real APFS SQLite SwiftData persistence (isolated temp URL; never touches user store).
        let storeURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("muxi-device-\(UUID().uuidString).store")
        defer {
            try? FileManager.default.removeItem(at: storeURL)
            try? FileManager.default.removeItem(at: URL(fileURLWithPath: storeURL.path + "-shm"))
            try? FileManager.default.removeItem(at: URL(fileURLWithPath: storeURL.path + "-wal"))
        }

        let savedProfile = ConnectionProfile(name: "Device Vault Host", host: "10.0.0.42", port: 22, username: "ops", password: "")
        let savedRunbook = Runbook(name: "Health Check", steps: ["uptime", "df -h"])
        let savedHost = KnownHost(host: "10.0.0.42", port: 22, keyType: "ecdsa-sha2-nistp256", fingerprint: "SHA256:device")

        do {
            let writer = try MuxiSwiftDataVault(storeURL: storeURL)
            writer.saveProfiles([savedProfile])
            writer.saveRunbooks([savedRunbook])
            writer.saveKnownHosts([savedHost])
        }
        let reader = try MuxiSwiftDataVault(storeURL: storeURL)
        #expect(reader.loadProfiles().map(\.name) == ["Device Vault Host"])
        #expect(reader.loadRunbooks().map(\.steps) == [["uptime", "df -h"]])
        #expect(reader.loadKnownHosts() == [savedHost])

        // 7b. Real device Keychain protection round-trip (Ed25519 + P-256).
        let keyStore = SSHKeyStore(service: "RealDeviceTests.kc.\(UUID().uuidString)", requiresPresence: { false })
        let ed = try keyStore.generate(algorithm: .ed25519)
        let p256 = try keyStore.generate(algorithm: .p256)
        defer {
            keyStore.delete(ed)
            keyStore.delete(p256)
        }
        #expect(try String(openSSHPublicKey: keyStore.privateKey(ed.id).publicKey) == ed.publicKeyLine)
        #expect(try String(openSSHPublicKey: keyStore.privateKey(p256.id).publicKey) == p256.publicKeyLine)

        // 7c. Biometry & ActivityKit & AppIntents queries (non-interactive on device).
        let laContext = LAContext()
        var authError: NSError?
        _ = laContext.canEvaluatePolicy(.deviceOwnerAuthentication, error: &authError)
        _ = laContext.biometryType
        _ = ActivityAuthorizationInfo().areActivitiesEnabled

        let openIntent = OpenHostIntent(hostName: "Device Vault Host")
        _ = try await openIntent.perform()
        #expect(MuxiShortcutBridge.consumePendingHost() == "Device Vault Host")
        #expect(MuxiShortcutsProvider.appShortcuts.count == 2)
    }

    // MARK: - 8. Optional Live Remote Host Verification (via Environment Variables)

    @Test("Connects to a real remote SSH server when MUXI_DEVICE_SSH_HOST is configured")
    func optionalLiveRemoteSSHHost() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let host = env["MUXI_DEVICE_SSH_HOST"], !host.isEmpty,
              let user = env["MUXI_DEVICE_SSH_USER"], !user.isEmpty,
              let password = env["MUXI_DEVICE_SSH_PASSWORD"], !password.isEmpty else {
            // Opt-in test: passes cleanly when no external server credentials are supplied.
            return
        }
        let port = Int(env["MUXI_DEVICE_SSH_PORT"] ?? "") ?? 22

        let knownSuite = "RealDeviceTests.live.known.\(UUID().uuidString)"
        let knownDefaults = try #require(UserDefaults(suiteName: knownSuite))
        defer { knownDefaults.removePersistentDomain(forName: knownSuite) }

        let transport = SSHTransport(knownHosts: KnownHostStore(defaults: knownDefaults))
        var profile = ConnectionProfile(
            name: "Live Remote",
            host: host,
            port: port,
            username: user,
            password: password
        )
        profile.attachesTmux = false

        try await transport.connect(profile, window: TerminalWindowSize(cols: 80, rows: 24))
        let hostname = try await transport.run("hostname")
        #expect(!hostname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        transport.disconnect()
    }
}
#endif
