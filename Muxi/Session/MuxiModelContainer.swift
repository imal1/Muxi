import Foundation
import SwiftData

/// CloudKit-ready SwiftData entity storing saved Host profiles (passwords never persist).
@Model
final class StoredProfileRecord {
    var recordID: UUID = UUID()
    var orderIndex: Int = 0
    var payload: Data = Data()
    var updatedAt: Date = Date()

    init(recordID: UUID, orderIndex: Int, payload: Data, updatedAt: Date = Date()) {
        self.recordID = recordID
        self.orderIndex = orderIndex
        self.payload = payload
        self.updatedAt = updatedAt
    }
}

/// CloudKit-ready SwiftData entity storing Snippets and multi-step Runbooks.
@Model
final class StoredRunbookRecord {
    var recordID: UUID = UUID()
    var orderIndex: Int = 0
    var payload: Data = Data()
    var updatedAt: Date = Date()

    init(recordID: UUID, orderIndex: Int, payload: Data, updatedAt: Date = Date()) {
        self.recordID = recordID
        self.orderIndex = orderIndex
        self.payload = payload
        self.updatedAt = updatedAt
    }
}

/// CloudKit-ready SwiftData entity storing TOFU known host public key fingerprints.
@Model
final class StoredKnownHostRecord {
    var hostKeyID: String = ""
    var payload: Data = Data()
    var updatedAt: Date = Date()

    init(hostKeyID: String, payload: Data, updatedAt: Date = Date()) {
        self.hostKeyID = hostKeyID
        self.payload = payload
        self.updatedAt = updatedAt
    }
}

/// Manages Muxi's SwiftData store with optional CloudKit multi-device sync
/// and seamless one-time migration from legacy `UserDefaults` JSON blobs.
@MainActor
final class MuxiSwiftDataVault {
    let container: ModelContainer
    let context: ModelContext

    init(inMemory: Bool = false, cloudKitEnabled: Bool = false, storeURL: URL? = nil) throws {
        let schema = Schema([
            StoredProfileRecord.self,
            StoredRunbookRecord.self,
            StoredKnownHostRecord.self,
        ])
        let configuration: ModelConfiguration
        if let storeURL {
            configuration = ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .none)
        } else {
            configuration = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: inMemory,
                cloudKitDatabase: (!inMemory && cloudKitEnabled) ? .automatic : .none
            )
        }
        container = try ModelContainer(for: schema, configurations: [configuration])
        context = ModelContext(container)
    }

    // MARK: - Profiles

    func loadProfiles() -> [ConnectionProfile] {
        let descriptor = FetchDescriptor<StoredProfileRecord>(
            sortBy: [SortDescriptor(\.orderIndex, order: .forward)]
        )
        guard let records = try? context.fetch(descriptor) else { return [] }
        return records.compactMap { try? JSONDecoder().decode(ConnectionProfile.self, from: $0.payload) }
    }

    func saveProfiles(_ profiles: [ConnectionProfile]) {
        if let existing = try? context.fetch(FetchDescriptor<StoredProfileRecord>()) {
            for item in existing { context.delete(item) }
        }
        for (index, profile) in profiles.enumerated() {
            guard let data = try? JSONEncoder().encode(profile) else { continue }
            context.insert(StoredProfileRecord(recordID: profile.id, orderIndex: index, payload: data))
        }
        try? context.save()
    }

    // MARK: - Runbooks

    func loadRunbooks() -> [Runbook] {
        let descriptor = FetchDescriptor<StoredRunbookRecord>(
            sortBy: [SortDescriptor(\.orderIndex, order: .forward)]
        )
        guard let records = try? context.fetch(descriptor) else { return [] }
        return records.compactMap { try? JSONDecoder().decode(Runbook.self, from: $0.payload) }
    }

    func saveRunbooks(_ runbooks: [Runbook]) {
        if let existing = try? context.fetch(FetchDescriptor<StoredRunbookRecord>()) {
            for item in existing { context.delete(item) }
        }
        for (index, runbook) in runbooks.enumerated() {
            guard let data = try? JSONEncoder().encode(runbook) else { continue }
            context.insert(StoredRunbookRecord(recordID: runbook.id, orderIndex: index, payload: data))
        }
        try? context.save()
    }

    // MARK: - Known Hosts

    func loadKnownHosts() -> [KnownHost] {
        let descriptor = FetchDescriptor<StoredKnownHostRecord>(
            sortBy: [SortDescriptor(\.hostKeyID, order: .forward)]
        )
        guard let records = try? context.fetch(descriptor) else { return [] }
        return records.compactMap { try? JSONDecoder().decode(KnownHost.self, from: $0.payload) }
    }

    func saveKnownHosts(_ hosts: [KnownHost]) {
        if let existing = try? context.fetch(FetchDescriptor<StoredKnownHostRecord>()) {
            for item in existing { context.delete(item) }
        }
        for host in hosts {
            guard let data = try? JSONEncoder().encode(host) else { continue }
            context.insert(StoredKnownHostRecord(hostKeyID: host.id, payload: data))
        }
        try? context.save()
    }
}
