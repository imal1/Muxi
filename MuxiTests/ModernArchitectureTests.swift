import CryptoKit
import Foundation
import GhosttyVt
import Network
import NIOSSH
import SwiftUI
import Synchronization
import Testing
import UIKit
@testable import Muxi

@Suite("Modern Architecture: GhosttyVt, Metal, PQC, Mosh, FoundationModels, SwiftData, AppIntents")
struct ModernArchitectureTests {

    // MARK: - libghostty-vt 1.1.0 Core

    @Test("GhosttyTerminal parses 24-bit TrueColor, decorations, graphemes, modes, OSC 133, OSC 7, OSC 52 and PTY replies")
    func ghosttyCoreFullProtocolCoverage() {
        let term = GhosttyTerminal(cols: 20, rows: 4, maxScrollbackRows: 4)

        // TrueColor FG/BG, italic, curly/double/dotted/dashed underline, strikethrough, overline, faint, inverse, underline color.
        let sgrSeq = "\u{1b}[38;2;12;34;56;48;2;90;80;70;1;2;3;4:3;9;53;58;2;200;100;50mA\u{1b}[0m"
        let invSeq = "\u{1b}[7;4:2mB\u{1b}[4:4mC\u{1b}[4:5mD\u{1b}[4:1mE\u{1b}[0m"
        let emojiSeq = "👨‍👩‍👧‍👦中"
        term.feed(Array((sgrSeq + invSeq + emojiSeq).utf8))

        // Modes: bracketed paste, focus reporting, mouse modes, SGR mouse, Kitty keyboard flags.
        term.feed(Array("\u{1b}[?2004h\u{1b}[?1004h\u{1b}[?1000h\u{1b}[?1006h\u{1b}[>1u".utf8))
        // OSC 2 title, OSC 7 pwd, OSC 52 clipboard, DA1 PTY reply query.
        let b64 = Data("copied-value".utf8).base64EncodedString()
        term.feed(Array("\u{1b}]2;muxi-host\u{07}\u{1b}]7;file://host/srv/app\u{07}\u{1b}]52;c;\(b64)\u{07}\u{1b}[c".utf8))
        // Mode 2026 synchronized output hold + release.
        term.feed(Array("\u{1b}[?2026h\u{1b}[?2026l".utf8))

        let snap = term.takeDirtySnapshot(cellMode: .full, scrollbackMode: .full)
        #expect(snap.title == "muxi-host")
        #expect(snap.semanticPrompt.pwd == "file://host/srv/app")
        #expect(snap.clipboardWrite == "copied-value")
        #expect(!snap.ptyReplies.isEmpty)
        #expect(snap.bracketedPasteEnabled)
        #expect(snap.focusReportingEnabled)
        #expect(snap.mouseTrackingMode == .normal)
        #expect(snap.sgrMouseEnabled)
        #expect(snap.kittyKeyboardFlags == 1)
        #expect(!snap.renderHeld)

        let styleA = snap.styles[0]
        #expect(styleA?.foreground == .rgb(12, 34, 56))
        #expect(styleA?.background == .rgb(90, 80, 70))
        #expect(styleA?.bold == true)
        #expect(styleA?.italic == true)
        #expect(styleA?.faint == true)
        #expect(styleA?.strikethrough == true)
        #expect(styleA?.overline == true)
        #expect(styleA?.underline == .curly)
        #expect(styleA?.underlineColor == .rgb(200, 100, 50))
        #expect(snap.styles[1]?.inverse == true)
        #expect(snap.styles[1]?.underline == .double)
        #expect(snap.styles[2]?.underline == .dotted)
        #expect(snap.styles[3]?.underline == .dashed)
        #expect(snap.styles[4]?.underline == .single)
        #expect(!snap.graphemes.isEmpty)

        // Mouse drag (1002) and any (1003) modes + alternate screen.
        term.feed(Array("\u{1b}[?1002h".utf8))
        #expect(term.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta).mouseTrackingMode == .drag)
        term.feed(Array("\u{1b}[?1003h\u{1b}[?1049h".utf8))
        let altSnap = term.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
        #expect(altSnap.mouseTrackingMode == .any)
        #expect(altSnap.usesAlternateScreen)
        term.feed(Array("\u{1b}[?1049l".utf8))
        _ = term.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)

        // Direct background-only cells (palette + RGB cell content tags) and scrollback growth,
        // styled history rows, steady-state delta, and scrollback shrink (ED 3).
        term.feed(Array("\r\n\u{1b}[48;5;196m \u{1b}[48;2;1;2;3m \u{1b}[38;5;46;48;5;17;1mS\u{1b}[0m".utf8))
        for i in 0..<8 {
            term.feed(Array("\r\n\u{1b}[38;5;46;48;5;17;1mline-\(i)\u{1b}[0m".utf8))
        }
        let scrolledSnap = term.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
        #expect(scrolledSnap.scrollbackRows > 0)
        // Second delta with unchanged scrollback exercises `added == 0` path.
        let steadySnap = term.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
        #expect(steadySnap.scrollbackCells.isEmpty)
        // Clear scrollback (CSI 3 J) then push fewer rows than before to exercise scrollback shrink.
        term.feed(Array("\u{1b}[3J\r\n\r\n\r\n\r\n\r\nafter-clear".utf8))
        _ = term.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)

        // Default TerminalCellStyle initializer coverage.
        let defaultStyle = TerminalCellStyle()
        #expect(defaultStyle.foreground == .defaultForeground)
        #expect(defaultStyle.background == .defaultBackground)
        #expect(defaultStyle.underline == .none)

        // OSC 133 semantic prompt lifecycle: A (prompt), B (input), C (output), D;127 (command end).
        term.feed(Array("\r\n\u{1b}]133;A\u{07}$ \u{1b}]133;B\u{07}badcmd\u{1b}]133;C\u{07}\r\ncommand not found\r\n\u{1b}]133;D;127\u{07}\u{1b}]133;A\u{07}$ \u{1b}]133;B\u{07}".utf8))
        let oscSnap = term.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
        #expect(oscSnap.semanticPrompt.hasMarkers)
        #expect(oscSnap.semanticPrompt.isAtPrompt)
        #expect(oscSnap.semanticPrompt.lastCommand?.exitCode == 127)
        #expect(oscSnap.semanticPrompt.lastCommand?.output.contains("command not found") == true)

        // Resize + empty feed + tailRuns.
        term.feed([])
        term.resize(cols: 20, rows: 4)
        term.resize(cols: 12, rows: 3)
        #expect(term.cols == 12)
        #expect(term.rows == 3)
        #expect(term.tailRuns(rows: 0).isEmpty)
        #expect(!term.tailRuns(rows: 2).isEmpty)

        // Kitty key encoder direct encoding.
        let encodedCtrlEnter = GhosttyTerminal.encodeKittyKey(
            key: GHOSTTY_KEY_ENTER,
            mods: GhosttyMods(GHOSTTY_MODS_CTRL),
            utf8: "\r",
            unshiftedCodepoint: 13,
            kittyFlags: GhosttyKittyKeyFlags(GHOSTTY_KITTY_KEY_DISAMBIGUATE),
            optionAsAlt: true
        )
        #expect(encodedCtrlEnter != nil)
        #expect(String(decoding: encodedCtrlEnter ?? [], as: UTF8.self).contains("13;5u"))
    }

    // MARK: - Metal GPU Renderer + GlyphAtlas + Kitty Input

    @Test("Metal GPU renderer renders TrueColor, decorations, graphemes, emoji, and dimmed overlays")
    @MainActor
    func metalRendererAndAtlasCoverage() throws {
        let view = TerminalView(frame: CGRect(x: 0, y: 0, width: 320, height: 140))
        #expect(view.isMetalRenderingActive)
        _ = view.supportsMetal4

        let term = GhosttyTerminal(cols: 40, rows: 5)
        term.feed(Array("\u{1b}[38;2;255;0;128;48;2;10;20;30;1;2;3;4:3;9;53mHi\u{1b}[4:1m1\u{1b}[4:2m2\u{1b}[4:4m4\u{1b}[4:5m5\u{1b}[0m 🚀 👨‍👩‍👧‍👦 中\r\n".utf8))
        // Populate >100 colored background+glyph cells so MetalTerminalRenderer exercises
        // both the inline <=4096B and MTLBuffer >4096B instance upload paths.
        for row in 0..<3 {
            let line = "\u{1b}[38;2;\(row * 60 + 20);200;100;48;2;20;30;\(row * 40 + 40)m" + String(repeating: "X", count: 38) + "\u{1b}[0m\r\n"
            term.feed(Array(line.utf8))
        }
        let snapshot = term.takeDirtySnapshot(cellMode: .full, scrollbackMode: .full)
        view.apply(snapshot)

        // Trigger offscreen Metal rendering via UIKit draw(_:).
        let renderer = UIGraphicsImageRenderer(size: view.bounds.size)
        let image = renderer.image { ctx in
            view.layer.render(in: ctx.cgContext)
        }
        #expect(image.cgImage != nil)

        // Dimmed state + TrueColor theme conversion + font reconfiguration.
        view.isDimmed = true
        _ = renderer.image { ctx in view.layer.render(in: ctx.cgContext) }
        view.isDimmed = false

        let rgbColor = TerminalTheme.paper.color(.rgb(12, 34, 56))
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        rgbColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        #expect(Int(round(r * 255)) == 12)
        #expect(Int(round(g * 255)) == 34)
        #expect(Int(round(b * 255)) == 56)

        // Exercise GlyphAtlas shelf wrap + reset explicitly.
        if let device = MTLCreateSystemDefaultDevice(),
           let atlas = GlyphAtlas(
            device: device,
            regularFont: UIFont.monospacedSystemFont(ofSize: 14, weight: .regular),
            boldFont: UIFont.monospacedSystemFont(ofSize: 14, weight: .bold),
            cellSize: CGSize(width: 9, height: 20),
            scale: 2,
            initialSize: 64
           ) {
            for scalar in UInt32(0x21)...UInt32(0x7E) {
                let s = String(UnicodeScalar(scalar)!)
                _ = atlas.entry(for: s, bold: scalar % 2 == 0, italic: scalar % 3 == 0)
            }
            atlas.reset()
            #expect(atlas.entry(for: "A", bold: false, italic: false) != nil)
        }
    }

    // MARK: - Post-Quantum KEX (ML-KEM-768 + X25519)

    @Test("ML-KEM-768 + X25519 hybrid post-quantum key exchange derives identical shared keys and validates lengths")
    func postQuantumHybridKeyExchange() throws {
        #expect(MLKEM768X25519KeyExchange.algorithmName == "mlkem768x25519-sha256")
        let client = try MLKEM768X25519KeyExchange.ClientState()
        #expect(client.clientInit.count == MLKEM768X25519KeyExchange.clientInitLength)

        let server = try MLKEM768X25519KeyExchange.respond(to: client.clientInit)
        #expect(server.serverReply.count == MLKEM768X25519KeyExchange.serverReplyLength)

        let clientKey = try client.finish(serverReply: server.serverReply)
        #expect(clientKey == server.sharedKey)

        #expect(throws: MLKEM768X25519KeyExchange.Error.invalidClientInitLength(3)) {
            _ = try MLKEM768X25519KeyExchange.respond(to: Data([1, 2, 3]))
        }
        #expect(throws: MLKEM768X25519KeyExchange.Error.invalidServerReplyLength(4)) {
            _ = try client.finish(serverReply: Data([1, 2, 3, 4]))
        }
    }

    // MARK: - Secure Enclave & P-256 Key Store

    @Test("SSHKeyStore supports ECDSA P-256 generation, OpenSSH P-256 import, and Secure Enclave availability reporting")
    func keyStoreP256AndSecureEnclave() throws {
        let service = "ModernArchitectureTests.keys.\(UUID().uuidString)"
        let store = SSHKeyStore(service: service, requiresPresence: { false })

        let p256 = try store.generate(algorithm: .p256)
        defer { store.delete(p256) }
        #expect(p256.keyType == "ecdsa-sha2-nistp256")
        #expect(!p256.isHardwareBacked)
        let loaded = try store.privateKey(p256.id)
        #expect(String(openSSHPublicKey: loaded.publicKey) == p256.publicKeyLine)

        // OpenSSH P-256 private key import round-trip (including mpint leading-zero handling).
        let rawKey = P256.Signing.PrivateKey()
        let pem = Self.makeOpenSSHP256Key(rawKey)
        let imported = try store.importKey(pem, name: "work_p256")
        defer { store.delete(imported) }
        #expect(imported.keyType == "ecdsa-sha2-nistp256")
        #expect(try String(openSSHPublicKey: store.privateKey(imported.id).publicKey) == imported.publicKeyLine)
        #expect(throws: SSHKeyStoreError.unsupportedType("ecdsa-sha2-nistp256")) {
            _ = try OpenSSHPrivateKey.ed25519Seed(from: pem)
        }

        // Secure Enclave on Simulator reports unavailable cleanly.
        if !SecureEnclave.isAvailable {
            #expect(throws: SSHKeyStoreError.secureEnclaveUnavailable) {
                _ = try store.generate(algorithm: .secureEnclaveP256)
            }
            #expect(SSHKeyStoreError.secureEnclaveUnavailable.errorDescription?.contains("Secure Enclave") == true)
        }
        #expect(SSHKeyAlgorithm.secureEnclaveP256.isHardwareBacked)
        #expect(SSHKeyAlgorithm.secureEnclaveP256.defaultBaseName == "id_se_p256")
        _ = SSHKeyStore.secureEnclaveAccessControl(presence: true)
        _ = SSHKeyStore.secureEnclaveAccessControl(presence: false)

        // Short (<32 byte) P-256 scalar zero-padding + invalid curve + malformed scalar errors.
        let shortScalarPEM = Self.makeOpenSSHP256Key(
            rawKey,
            curve: "nistp256",
            scalarOverride: [UInt8](repeating: 0x07, count: 31)
        )
        let shortImported = try store.importKey(shortScalarPEM, name: "short_p256")
        defer { store.delete(shortImported) }
        #expect(shortImported.keyType == "ecdsa-sha2-nistp256")

        let wrongCurvePEM = Self.makeOpenSSHP256Key(rawKey, curve: "nistp384")
        #expect(throws: SSHKeyStoreError.unreadable) {
            _ = try OpenSSHPrivateKey.parse(from: wrongCurvePEM)
        }
        let oversizedScalarPEM = Self.makeOpenSSHP256Key(
            rawKey,
            curve: "nistp256",
            scalarOverride: [UInt8](repeating: 0x01, count: 33)
        )
        #expect(throws: SSHKeyStoreError.unreadable) {
            _ = try OpenSSHPrivateKey.parse(from: oversizedScalarPEM)
        }
        let zeroScalarPEM = Self.makeOpenSSHP256Key(
            rawKey,
            curve: "nistp256",
            scalarOverride: [UInt8](repeating: 0x00, count: 32)
        )
        #expect(throws: SSHKeyStoreError.unreadable) {
            _ = try store.importKey(zeroScalarPEM, name: "bad_zero")
        }

        // Default SSHKey initializer & error description & corrupt raw-key fallback paths.
        let defaultSSHKey = SSHKey(
            id: UUID(),
            name: "id_ed25519",
            createdAt: Date(),
            keyType: "ssh-ed25519",
            fingerprint: "SHA256:test",
            publicKeyLine: "ssh-ed25519 AAAA"
        )
        #expect(!defaultSSHKey.isHardwareBacked)
        #expect(SSHKeyStoreError.keychain(errSecParam).errorDescription != nil)

        let corruptSEStore = SSHKeyStore(
            service: service,
            requiresPresence: { false },
            copyMatching: { _, out in
                out?.pointee = Data(repeating: 0x42, count: 64) as CFData
                return errSecSuccess
            }
        )
        #expect(throws: SSHKeyStoreError.missing) {
            _ = try corruptSEStore.privateKey(UUID())
        }
    }

    // MARK: - Mosh Roaming Transport (ADR-0002)

    @Test("Mosh bootstrap parser, authenticated datagrams, and loopback UDP transport measure RTT and stream bytes")
    func moshBootstrapDatagramAndLoopbackUDP() async throws {
        let rawKey = Data((0..<16).map { UInt8($0 + 1) })
        let b64Key = rawKey.base64EncodedString().replacingOccurrences(of: "=", with: "")
        let info = try MoshBootstrapInfo.parse("banner\nMOSH CONNECT 60001 \(b64Key)\n")
        #expect(info.port == 60001)
        #expect(info.key == rawKey)

        #expect(throws: MoshTransportError.invalidConnectLine) {
            _ = try MoshBootstrapInfo.parse("no handshake here")
        }
        #expect(throws: MoshTransportError.invalidPort) {
            _ = try MoshBootstrapInfo.parse("MOSH CONNECT 0 \(b64Key)")
        }
        #expect(throws: MoshTransportError.invalidKey) {
            _ = try MoshBootstrapInfo.parse("MOSH CONNECT 60001 badkey")
        }
        #expect(MoshTransportError.bootstrapFailed("missing").errorDescription?.contains("missing") == true)
        #expect(MoshTransportError.invalidConnectLine.errorDescription?.contains("MOSH CONNECT") == true)
        #expect(MoshTransportError.invalidKey.errorDescription?.contains("key") == true)
        #expect(MoshTransportError.invalidPort.errorDescription?.contains("port") == true)
        #expect(MoshTransportError.datagramAuthFailed.errorDescription?.contains("authentication") == true)

        // Datagram round-trip + tamper detection + wrap-around RTT math.
        let symKey = SymmetricKey(data: rawKey)
        let dgram = MoshDatagram(
            direction: .clientToServer,
            sequence: 42,
            timestamp: 1000,
            timestampReply: 980,
            payload: Array("ping".utf8)
        )
        var wire = try dgram.seal(using: symKey)
        let opened = try MoshDatagram.open(wire, using: symKey)
        #expect(opened == dgram)
        #expect(MoshDatagram.rttMilliseconds(sent: 65530, received: 5) == 10)

        wire[wire.count - 1] ^= 0xFF
        #expect(throws: MoshTransportError.datagramAuthFailed) {
            _ = try MoshDatagram.open(wire, using: symKey)
        }
        #expect(throws: MoshTransportError.datagramAuthFailed) {
            _ = try MoshDatagram.open(Data([1, 2, 3]), using: symKey)
        }

        // Loopback UDP echo server exercising live MoshTransport + RTT delivery.
        let listenerParams = NWParameters.udp
        listenerParams.allowLocalEndpointReuse = true
        listenerParams.requiredLocalEndpoint = NWEndpoint.hostPort(host: .ipv4(.loopback), port: .any)
        let listener = try NWListener(using: listenerParams)
        let queue = DispatchQueue(label: "test.mosh.udp")
        let portReady = Mutex<CheckedContinuation<UInt16, Never>?>(nil)
        let resolvedPort = Mutex<UInt16?>(nil)
        listener.stateUpdateHandler = { state in
            if case .ready = state, let port = listener.port?.rawValue {
                resolvedPort.withLock { $0 = port }
                portReady.withLock { cont in
                    cont?.resume(returning: port)
                    cont = nil
                }
            }
        }
        listener.newConnectionHandler = { serverConn in
            serverConn.start(queue: queue)
            func readNext() {
                serverConn.receiveMessage { data, _, _, _ in
                    guard let data, let incoming = try? MoshDatagram.open(data, using: symKey) else { return }
                    let reply = MoshDatagram(
                        direction: .serverToClient,
                        sequence: incoming.sequence,
                        timestamp: MoshDatagram.timestamp16(),
                        timestampReply: incoming.timestamp,
                        payload: Array("mosh-ok".utf8)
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

        let transport = MoshTransport { _, reportStage in
            reportStage("TCP established")
            reportStage("Authentication complete")
            return MoshBootstrapInfo(port: udpPort, key: rawKey)
        }
        var profile = ConnectionProfile.test()
        profile.host = "127.0.0.1"
        profile.transportKind = .mosh

        let collector = Task { () -> ([String], [Double], String) in
            var stages: [String] = []
            var rtts: [Double] = []
            var received = ""
            for await event in transport.events {
                switch event {
                case .stage(let s): stages.append(s)
                case .latency(let ms): rtts.append(ms)
                case .data(let bytes):
                    received += String(decoding: bytes, as: UTF8.self)
                    if received.contains("mosh-ok") && !rtts.isEmpty {
                        return (stages, rtts, received)
                    }
                case .connected: break
                case .disconnected: return (stages, rtts, received)
                }
            }
            return (stages, rtts, received)
        }

        let timeout = Task {
            try? await Task.sleep(for: .seconds(5))
            transport.disconnect()
        }
        try await transport.connect(profile, window: TerminalWindowSize(cols: 80, rows: 24))
        transport.write(Array("hello".utf8))
        let (stages, rtts, received) = await collector.value
        timeout.cancel()
        #expect(stages.contains("Mosh server started"))
        #expect(stages.contains("UDP established"))
        #expect(!rtts.isEmpty)
        #expect(transport.latestRTTMilliseconds != nil)
        #expect(received.contains("mosh-ok"))

        await #expect(throws: SSHTransportError.execRefused) {
            _ = try await transport.run("tmux list-windows")
        }
        transport.disconnect()

        // Default SSH bootstrap closure against LoopbackSSHServer (runs SSH connect,
        // forwards stages, executes `mosh-server new`, and rejects non-MOSH output cleanly).
        let sshServer = try await LoopbackSSHServer()
        defer { Task { try? await sshServer.stop() } }
        let knownSuite = "ModernArchitectureTests.mosh.known.\(UUID().uuidString)"
        let knownDefaults = try #require(UserDefaults(suiteName: knownSuite))
        defer { knownDefaults.removePersistentDomain(forName: knownSuite) }
        let knownStore = KnownHostStore(defaults: knownDefaults)
        let defaultMosh = MoshTransport(knownHosts: knownStore)
        var sshProfile = ConnectionProfile(
            name: "Loopback Mosh",
            host: sshServer.host,
            port: sshServer.port,
            username: LoopbackSSHServer.username,
            password: LoopbackSSHServer.password,
            transportKind: .mosh
        )
        sshProfile.attachesTmux = false
        await #expect(throws: MoshTransportError.invalidConnectLine) {
            try await defaultMosh.connect(sshProfile, window: TerminalWindowSize(cols: 80, rows: 24))
        }
        defaultMosh.disconnect()

        // Invalid UDP port / empty host error path.
        let badPortMosh = MoshTransport { _, _ in
            MoshBootstrapInfo(port: 0, key: rawKey)
        }
        await #expect(throws: MoshTransportError.invalidPort) {
            try await badPortMosh.connect(profile, window: TerminalWindowSize(cols: 80, rows: 24))
        }
    }

    // MARK: - FoundationModels Terminal Assistant

    @Test("TerminalAssistant builds OSC 133 prompts, converts suggestions to Runbooks, and handles unavailability")
    func terminalAssistantCoverage() async throws {
        struct MockEngine: TerminalAssistantEngine {
            var isAvailable = true
            func suggest(prompt: String) async throws -> TerminalSuggestion {
                #expect(prompt.contains("/srv/api"))
                #expect(prompt.contains("Exit code: 2"))
                #expect(prompt.contains("permission denied"))
                return TerminalSuggestion(
                    explanation: "Fix execute bit and rerun",
                    command: "chmod +x deploy.sh && ./deploy.sh",
                    steps: ["chmod +x deploy.sh", "./deploy.sh"]
                )
            }
        }

        let state = SemanticPromptState(
            hasMarkers: true,
            isAtPrompt: true,
            pwd: "/srv/api",
            activeCommand: nil,
            lastCommand: SemanticCommandRecord(command: "./deploy.sh", output: "permission denied", exitCode: 2, error: nil)
        )
        let context = TerminalAssistantContext(semanticPrompt: state)
        #expect(context.hasFailure)
        let cleanContext = TerminalAssistantContext(pwd: "/tmp", lastCommand: nil)
        #expect(!cleanContext.hasFailure)

        let assistant = TerminalAssistant(engine: MockEngine())
        #expect(assistant.isOnDeviceAvailable)
        let suggestion = try await assistant.assist(query: "fix it", context: context)
        let multi = try #require(assistant.runbook(from: suggestion, named: "Deploy Fix"))
        #expect(multi.steps == ["chmod +x deploy.sh", "./deploy.sh"])

        let single = try #require(assistant.runbook(
            from: TerminalSuggestion(explanation: "List", command: "ls -la", steps: []),
            named: "List"
        ))
        #expect(single.steps == ["ls -la"])
        #expect(assistant.runbook(from: TerminalSuggestion(explanation: "", command: "  ", steps: []), named: "Empty") == nil)

        // Default engine gracefully reports unavailable on simulator without Apple Intelligence weights.
        let appleEngine = AppleFoundationModelsEngine()
        if !appleEngine.isAvailable {
            await #expect(throws: TerminalAssistantError.modelUnavailable) {
                _ = try await appleEngine.suggest(prompt: "hi")
            }
            #expect(TerminalAssistantError.modelUnavailable.errorDescription?.contains("unavailable") == true)
        }
    }

    // MARK: - SwiftData Vault & Legacy Migration

    @Test("MuxiSwiftDataVault persists profiles, runbooks, and known hosts and migrates legacy UserDefaults")
    @MainActor
    func swiftDataVaultAndMigration() throws {
        let vault = try MuxiSwiftDataVault(inMemory: true, cloudKitEnabled: false)
        let suite = "ModernArchitectureTests.sd.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        // Seed legacy UserDefaults data and confirm automatic migration into SwiftData.
        let legacyProfile = ConnectionProfile(name: "Prod", host: "10.0.0.1", port: 22, username: "ops", password: "")
        defaults.set(try JSONEncoder().encode([legacyProfile]), forKey: "dev.imali.Muxi.profiles")
        let legacyRunbook = Runbook(name: "Restart", steps: ["systemctl restart app"])
        defaults.set(try JSONEncoder().encode([legacyRunbook]), forKey: "dev.imali.Muxi.runbooks")

        let profiles = ProfileStore(defaults: defaults, vault: vault)
        #expect(profiles.profiles.map(\.name) == ["Prod"])
        profiles.save(ConnectionProfile(name: "Stage", host: "10.0.0.2", port: 22, username: "ops", password: ""))

        let reloadedProfiles = ProfileStore(defaults: defaults, vault: vault)
        #expect(reloadedProfiles.profiles.map(\.name) == ["Prod", "Stage"])

        let runbooks = RunbookStore(defaults: defaults, vault: vault)
        #expect(runbooks.runbooks.map(\.name) == ["Restart"])
        runbooks.save(Runbook(name: "Logs", steps: ["journalctl -n 50"]))
        let reloadedRunbooks = RunbookStore(defaults: defaults, vault: vault)
        #expect(reloadedRunbooks.runbooks.map(\.name) == ["Restart", "Logs"])

        let knownHost = KnownHost(host: "10.0.0.1", port: 22, keyType: "ssh-ed25519", fingerprint: "SHA256:abc")
        vault.saveKnownHosts([knownHost])
        #expect(vault.loadKnownHosts() == [knownHost])

        // Disk-backed storeURL initialization & reopen round-trip.
        let storeURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("muxi-vault-\(UUID().uuidString).store")
        defer { try? FileManager.default.removeItem(at: storeURL) }
        let diskVault = try MuxiSwiftDataVault(storeURL: storeURL)
        diskVault.saveKnownHosts([knownHost])
        let reopened = try MuxiSwiftDataVault(storeURL: storeURL)
        #expect(reopened.loadKnownHosts() == [knownHost])
    }

    // MARK: - App Intents & Live Activities

    @Test("AppIntents bridge Spotlight/Shortcuts requests and Live Activity state encodes cleanly")
    @MainActor
    func appIntentsAndLiveActivities() async throws {
        let openIntent = OpenHostIntent(hostName: "prod-web")
        _ = try await openIntent.perform()
        #expect(MuxiShortcutBridge.consumePendingHost() == "prod-web")
        #expect(MuxiShortcutBridge.consumePendingHost() == nil)

        let runIntent = RunSnippetIntent(runbookName: "Deploy")
        _ = try await runIntent.perform()
        #expect(MuxiShortcutBridge.consumePendingRunbook() == "Deploy")
        #expect(MuxiShortcutBridge.consumePendingRunbook() == nil)

        #expect(MuxiShortcutsProvider.appShortcuts.count == 2)

        let state = TransferActivityAttributes.ContentState(
            receivedBytes: 512,
            totalBytes: 1024,
            bytesPerSecond: 256,
            isFinished: false
        )
        let encoded = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(TransferActivityAttributes.ContentState.self, from: encoded)
        #expect(decoded == state)
    }

    // MARK: - Kitty Keyboard Input Encoder

    private final class FakeUIKey: UIKey {
        var usage: UIKeyboardHIDUsage = .keyboardA
        var flags: UIKeyModifierFlags = []
        var text = ""
        override var keyCode: UIKeyboardHIDUsage { usage }
        override var modifierFlags: UIKeyModifierFlags { flags }
        override var characters: String { text }
        override var charactersIgnoringModifiers: String { text }
    }

    private final class FakeUIPress: UIPress {
        let input: FakeUIKey
        override var key: UIKey? { input }

        @MainActor
        init(input: FakeUIKey) {
            self.input = input
            super.init()
        }
    }

    @Test("TerminalInputEncoder maps all Kitty keyboard usages and modifier flags")
    @MainActor
    func kittyKeyboardInputEncoderCoverage() {
        let key = FakeUIKey()
        let press = FakeUIPress(input: key)

        let usages: [UIKeyboardHIDUsage] = [
            .keyboardEscape, .keyboardTab, .keyboardReturnOrEnter,
            .keyboardDeleteOrBackspace, .keyboardDeleteForward, .keyboardSpacebar,
            .keyboardUpArrow, .keyboardDownArrow, .keyboardLeftArrow, .keyboardRightArrow,
            .keyboardHome, .keyboardEnd, .keyboardPageUp, .keyboardPageDown,
            .keyboardF1, .keyboardF2, .keyboardF3, .keyboardF4, .keyboardF5, .keyboardF6,
            .keyboardF7, .keyboardF8, .keyboardF9, .keyboardF10, .keyboardF11, .keyboardF12,
            .keyboardA, .keyboardB, .keyboardC, .keyboardD, .keyboardE, .keyboardF,
            .keyboardG, .keyboardH, .keyboardI, .keyboardJ, .keyboardK, .keyboardL,
            .keyboardM, .keyboardN, .keyboardO, .keyboardP, .keyboardQ, .keyboardR,
            .keyboardS, .keyboardT, .keyboardU, .keyboardV, .keyboardW, .keyboardX,
            .keyboardY, .keyboardZ
        ]

        key.flags = [.control]
        key.text = "a"
        for usage in usages {
            key.usage = usage
            let bytes = TerminalInputEncoder.bytes(for: press, optionAsMeta: true, kittyFlags: 1)
            #expect(bytes != nil)
        }

        // All modifier flag branches + empty text + optionAsMeta false + unmapped key.
        key.usage = .keyboardReturnOrEnter
        key.flags = [.shift, .control, .alternate, .command, .alphaShift]
        key.text = ""
        _ = TerminalInputEncoder.bytes(for: press, optionAsMeta: false, kittyFlags: 1)

        key.usage = .keyboard1
        key.flags = []
        key.text = "1"
        #expect(TerminalInputEncoder.bytes(for: press, optionAsMeta: true, kittyFlags: 1) == nil)
    }

    // MARK: - AIDrawerController & Live AIDrawer Rendering

    @Test("AIDrawerController and AIDrawer cover on-device suggestions, errors, runbook saving, and bracketed paste")
    @MainActor
    func aiDrawerControllerAndViewCoverage() async {
        struct StubEngine: TerminalAssistantEngine {
            var isAvailable: Bool
            var shouldFail: Bool
            func suggest(prompt: String) async throws -> TerminalSuggestion {
                if shouldFail { throw TerminalAssistantError.modelUnavailable }
                return TerminalSuggestion(
                    explanation: "Install missing binary",
                    command: "brew install jq",
                    steps: ["brew update", "brew install jq"]
                )
            }
        }

        let promptState = SemanticPromptState(
            hasMarkers: true,
            isAtPrompt: true,
            pwd: "/srv/app",
            activeCommand: nil,
            lastCommand: SemanticCommandRecord(command: "jq .", output: "not found", exitCode: 127, error: nil)
        )
        let context = TerminalAssistantContext(semanticPrompt: promptState)

        // Controller happy path.
        let okController = AIDrawerController(assistant: TerminalAssistant(engine: StubEngine(isAvailable: true, shouldFail: false)))
        #expect(okController.isOnDeviceAvailable)
        okController.applySuggestion() // nil guard
        okController.saveSuggestion(to: { _ in }) // nil guard
        okController.submit(bracketedPaste: true, send: { _ in }) // empty guard

        await okController.assist(context: context)
        #expect(okController.suggestion?.command == "brew install jq")
        #expect(okController.assistantError == nil)

        okController.applySuggestion()
        #expect(okController.text == "brew install jq")

        var savedRunbook: Runbook?
        okController.saveSuggestion(to: { savedRunbook = $0 })
        #expect(savedRunbook?.steps == ["brew update", "brew install jq"])

        var sentPayloads: [[UInt8]] = []
        okController.text = "echo a\necho b"
        okController.submit(bracketedPaste: true, send: { sentPayloads.append($0) })
        #expect(sentPayloads.count == 2)
        #expect(okController.text.isEmpty)

        // Controller failure path with custom query text.
        let failController = AIDrawerController(assistant: TerminalAssistant(engine: StubEngine(isAvailable: true, shouldFail: true)))
        failController.text = "why did jq fail?"
        await failController.assist(context: context)
        #expect(failController.assistantError != nil)
        #expect(failController.suggestion == nil)

        // Render AIDrawer in all key visual states via UIHostingController.
        func renderDrawer(_ drawer: AIDrawer) {
            let host = UIHostingController(rootView: drawer)
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 280))
            window.rootViewController = host
            window.makeKeyAndVisible()
            host.view.frame = window.bounds
            host.view.setNeedsLayout()
            host.view.layoutIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.02))
            let img = UIGraphicsImageRenderer(size: window.bounds.size).image { ctx in
                window.layer.render(in: ctx.cgContext)
            }
            #expect(img.cgImage != nil)
            window.isHidden = true
        }

        // 1. Suggestion card + EXIT 127 badge + On-device AI chip + Save button.
        renderDrawer(AIDrawer(
            theme: .paper,
            bracketedPaste: true,
            semanticPrompt: promptState,
            controller: okController,
            onSaveRunbook: { _ in },
            send: { _ in },
            onClose: {}
        ))

        // 2. Thinking + assistantError state + non-empty text.
        failController.isThinking = true
        failController.text = "retry"
        renderDrawer(AIDrawer(
            theme: .paper,
            bracketedPaste: false,
            semanticPrompt: promptState,
            controller: failController,
            onSaveRunbook: nil,
            send: { _ in },
            onClose: {}
        ))

        // 3. Default initializer.
        renderDrawer(AIDrawer(theme: .paper, bracketedPaste: false, send: { _ in }, onClose: {}))
    }

    // MARK: - TerminalSession Latency, OSC 133, PTY Replies, Mosh Factory

    @Test("TerminalSession tracks Mosh latency window, OSC 133 prompt state, PTY replies, and Mosh transport factory")
    @MainActor
    func terminalSessionModernFeatures() async throws {
        let transport = FakeTransport()
        var profile = ConnectionProfile.test()
        profile.attachesTmux = false
        let session = TerminalSession(profile: profile, makeTransport: { transport })
        await session.connect()
        transport.emit(.connected)
        try await Task.sleep(for: .milliseconds(30))

        // Feed 26 latency samples so the 24-sample ring trim executes.
        for i in 1...26 {
            transport.emit(.latency(Double(i)))
        }
        // Feed OSC 133 prompt markers + DA1 query (triggers ptyReplies -> transport.write).
        transport.emit(.data(Array("\u{1b}]133;A\u{07}$ \u{1b}]133;B\u{07}\u{1b}[c".utf8)))
        try await Task.sleep(for: .milliseconds(80))

        #expect(session.latencySamples.count == 24)
        #expect(session.latencySamples.first == 3)
        #expect(session.semanticPrompt.hasMarkers)
        #expect(session.isAwaitingInput)
        #expect(!transport.writes.isEmpty)
        session.disconnect()

        // Default `.mosh` transport factory path (fails cleanly on unreachable loopback port 1).
        var moshProfile = ConnectionProfile.test()
        moshProfile.host = "127.0.0.1"
        moshProfile.port = 1
        moshProfile.transportKind = .mosh
        let moshSession = TerminalSession(profile: moshProfile)
        await moshSession.connect()
        #expect(moshSession.state.isFailure)
    }

    // MARK: - Helpers

    private static func makeOpenSSHP256Key(
        _ key: P256.Signing.PrivateKey,
        curve: String = "nistp256",
        scalarOverride: [UInt8]? = nil
    ) -> String {
        func writeString(_ out: inout [UInt8], _ data: [UInt8]) {
            var len = UInt32(data.count).bigEndian
            withUnsafeBytes(of: &len) { out.append(contentsOf: $0) }
            out.append(contentsOf: data)
        }
        func writeUInt32(_ out: inout [UInt8], _ value: UInt32) {
            var be = value.bigEndian
            withUnsafeBytes(of: &be) { out.append(contentsOf: $0) }
        }

        let typeBytes = Array("ecdsa-sha2-nistp256".utf8)
        let curveBytes = Array(curve.utf8)
        let pubPoint = [UInt8(0x04)] + Array(key.publicKey.rawRepresentation)
        var pubBlob: [UInt8] = []
        writeString(&pubBlob, typeBytes)
        writeString(&pubBlob, curveBytes)
        writeString(&pubBlob, pubPoint)

        var privSection: [UInt8] = []
        writeUInt32(&privSection, 0x12345678)
        writeUInt32(&privSection, 0x12345678)
        writeString(&privSection, typeBytes)
        writeString(&privSection, curveBytes)
        writeString(&privSection, pubPoint)
        // Prefix with 0x00 by default to exercise OpenSSH mpint sign-byte normalization.
        writeString(&privSection, scalarOverride ?? ([0x00] + Array(key.rawRepresentation)))
        writeString(&privSection, [])

        var payload = Array("openssh-key-v1\u{0}".utf8)
        writeString(&payload, Array("none".utf8))
        writeString(&payload, Array("none".utf8))
        writeString(&payload, [])
        writeUInt32(&payload, 1)
        writeString(&payload, pubBlob)
        writeString(&payload, privSection)

        return "-----BEGIN OPENSSH PRIVATE KEY-----\n\(Data(payload).base64EncodedString())\n-----END OPENSSH PRIVATE KEY-----"
    }
}
