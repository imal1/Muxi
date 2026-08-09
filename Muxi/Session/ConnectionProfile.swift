import Foundation

struct ConnectionProfile: Codable, Equatable, Identifiable {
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
    var transportKind = TransportKind.ssh
    var term = "xterm-256color"
    var environment = ["LANG": "en_US.UTF-8"]
    var attachesTmux = false
    var lastAttemptFailed = false

    var title: String {
        name.isEmpty ? "\(username)@\(host)" : name
    }

    /// The design's host row reads `user@host:port · credential`; without the user
    /// two profiles onto the same box are indistinguishable.
    var subtitle: String {
        "\(username)@\(host):\(port) · \(credential.label)"
    }

    enum CodingKeys: String, CodingKey {
        case id, name, host, port, username, credential, transportKind, term, environment, attachesTmux, lastAttemptFailed
    }

    init(
        id: UUID = UUID(),
        name: String = "",
        host: String,
        port: Int,
        username: String,
        password: String,
        credential: CredentialKind = .password,
        transportKind: TransportKind = .ssh,
        term: String = "xterm-256color",
        environment: [String: String] = ["LANG": "en_US.UTF-8"],
        attachesTmux: Bool = false,
        lastAttemptFailed: Bool = false
    ) {
        self.id = id
        self.name = name
        self.host = host
        self.port = port
        self.username = username
        self.password = password
        self.credential = credential
        self.transportKind = transportKind
        self.term = term
        self.environment = environment
        self.attachesTmux = attachesTmux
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
        transportKind = try container.decode(TransportKind.self, forKey: .transportKind)
        term = try container.decode(String.self, forKey: .term)
        environment = try container.decode([String: String].self, forKey: .environment)
        attachesTmux = try container.decode(Bool.self, forKey: .attachesTmux)
        lastAttemptFailed = try container.decode(Bool.self, forKey: .lastAttemptFailed)
    }
}

enum CredentialKind: String, Codable, CaseIterable, Identifiable {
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
    /// not let them be chosen: the transport cannot use them yet.
    var isAvailable: Bool { self == .password }
}

enum TransportKind: String, Codable, CaseIterable, Identifiable {
    case ssh
    case mosh

    var id: String { rawValue }

    var label: String {
        switch self {
        case .ssh: return "SSH"
        case .mosh: return "Mosh"
        }
    }

    var isAvailable: Bool { self == .ssh }
}
