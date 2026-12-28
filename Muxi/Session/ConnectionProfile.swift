import Foundation

struct ConnectionProfile: Codable, Equatable, Identifiable, Sendable {
    var id = UUID()
    var name = ""
    var host: String
    var port: Int
    var username: String
    /// Held in memory only. Persisting it would mean a password in plain user
    /// defaults; Keychain storage is a separate piece of work, so a profile
    /// restored from disk asks for the password again.
    var password: String
    var credential = CredentialKind.password
    /// Which of the user's keys signs for this profile. Only the identifier is
    /// stored; the key itself stays in the Keychain.
    var keyID: UUID?
    var transportKind = TransportKind.ssh
    var term = "xterm-256color"
    var environment = ["LANG": "en_US.UTF-8"]
    var attachesTmux = false
    /// The tmux session to attach to. Editable now so the editor's tmux card is
    /// bound to something real rather than a decoration.
    var tmuxSession = "muxi"
    var lastAttemptFailed = false

    var title: String {
        name.isEmpty ? "\(username)@\(host)" : name
    }

    /// The design's host row reads `user@host:port · credential`; without the user
    /// two profiles onto the same box are indistinguishable. Only the address is
    /// here — the credential's name is a word this app chose, and a view puts it
    /// on in the language it is being read in.
    var endpoint: String {
        "\(username)@\(host):\(port)"
    }

    /// What the home screen's search matches on. A profile is found by anything
    /// that identifies it on screen — its name, its host, its user, or the
    /// `user@host` the title falls back to — so what the user types is whatever
    /// they were looking at. Blank matches everything: an empty field is not a
    /// filter.
    func matches(_ query: String) -> Bool {
        let needle = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !needle.isEmpty else { return true }
        return [name, host, username, "\(username)@\(host)", String(port)]
            .contains { $0.lowercased().contains(needle) }
    }

    enum CodingKeys: String, CodingKey {
        case id, name, host, port, username, credential, keyID, transportKind, term, environment, attachesTmux, tmuxSession, lastAttemptFailed
    }

    init(
        id: UUID = UUID(),
        name: String = "",
        host: String,
        port: Int,
        username: String,
        password: String,
        credential: CredentialKind = .password,
        keyID: UUID? = nil,
        transportKind: TransportKind = .ssh,
        term: String = "xterm-256color",
        environment: [String: String] = ["LANG": "en_US.UTF-8"],
        attachesTmux: Bool = false,
        tmuxSession: String = "muxi",
        lastAttemptFailed: Bool = false
    ) {
        self.id = id
        self.name = name
        self.host = host
        self.port = port
        self.username = username
        self.password = password
        self.credential = credential
        self.keyID = keyID
        self.transportKind = transportKind
        self.term = term
        self.environment = environment
        self.attachesTmux = attachesTmux
        self.tmuxSession = tmuxSession
        self.lastAttemptFailed = lastAttemptFailed
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        host = try container.decode(String.self, forKey: .host)
        port = try container.decode(Int.self, forKey: .port)
        username = try container.decode(String.self, forKey: .username)
        password = ""
        credential = try container.decode(CredentialKind.self, forKey: .credential)
        keyID = try container.decodeIfPresent(UUID.self, forKey: .keyID)
        transportKind = try container.decode(TransportKind.self, forKey: .transportKind)
        term = try container.decode(String.self, forKey: .term)
        environment = try container.decode([String: String].self, forKey: .environment)
        attachesTmux = try container.decode(Bool.self, forKey: .attachesTmux)
        // Added after profiles were already on disk, so absence is not a failure.
        tmuxSession = try container.decodeIfPresent(String.self, forKey: .tmuxSession) ?? "muxi"
        lastAttemptFailed = try container.decode(Bool.self, forKey: .lastAttemptFailed)
    }
}

enum CredentialKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case password
    case privateKey
    case agent

    var id: String { rawValue }

    var label: String {
        switch self {
        case .password: return "Password"
        case .privateKey: return "Private key"
        case .agent: return "Agent"
        }
    }

    /// The editor shows the others so the shape of the app is honest, but does
    /// not let them be chosen: the transport cannot use them yet. An agent needs
    /// one to forward to, and iOS has none.
    var isAvailable: Bool { self != .agent }
}

enum TransportKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case ssh
    case mosh

    var id: String { rawValue }

    var label: String {
        switch self {
        case .ssh: return "SSH"
        case .mosh: return "Mosh"
        }
    }

    var isAvailable: Bool { true }
}
