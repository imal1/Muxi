import LocalAuthentication
import SwiftUI
import XCTest
@testable import Muxi

@MainActor
final class ScreenStateTests: XCTestCase {
    // Compare variants in the same renderer run, so OS font and symbol updates
    // do not require machine-specific reference images.
    private func render<V: View>(_ view: V, height: CGFloat = 780) throws -> Data {
        let content = view
            .frame(width: 390, height: height)
            .environment(\.locale, AppLanguage.english.locale)
        let image = try XCTUnwrap(ImageRenderer(content: content).uiImage)
        XCTAssertEqual(image.size, CGSize(width: 390, height: height))
        return try XCTUnwrap(image.pngData())
    }

    func testFailureKindChangesTheScreenEvenWhenTheLogIsIdentical() throws {
        var failure = SessionFailure(URLError(.cannotConnectToHost))
        failure.detail = "TCP established\nSession closed"
        var screens = Set<Data>()
        for kind in [SessionFailure.Kind.authentication, .hostKeyChanged, .terminalRefused, .other] {
            failure.kind = kind
            let screen = FailureView(failure: failure, profile: .test(), theme: .paper) { _ in
                XCTFail("displaying a failure should not attempt a retry")
            }
            screens.insert(try render(screen))
        }
        XCTAssertEqual(screens.count, 4)
    }

    func testConnectingViewReflectsTmuxAndTransportReportedStages() async throws {
        let plain = TerminalSession(profile: .test())
        var profile = ConnectionProfile.test()
        profile.attachesTmux = true
        let transport = FakeTransport()
        let session = TerminalSession(profile: profile, makeTransport: { transport })
        defer { session.disconnect() }
        let empty = try render(ConnectingView(session: session, theme: .night) {})
        XCTAssertNotEqual(empty, try render(ConnectingView(session: plain, theme: .night) {}))
        await session.connect()
        let stages = ["Name resolved", "TCP established", "Authentication complete", "Custom stage", "Shell open"]
        for stage in stages { transport.emit(.stage(stage)) }
        let deadline = ContinuousClock.now + .seconds(3)
        while session.stages.count < stages.count && ContinuousClock.now < deadline {
            await Task.yield()
        }
        XCTAssertEqual(session.stages, stages)
        XCTAssertNotEqual(empty, try render(ConnectingView(session: session, theme: .night) {}))
    }

    func testHostRowsDistinguishRunningAndFailedSessions() throws {
        var profile = ConnectionProfile.test()
        let idle = try render(ProfileRow(profile: profile, theme: .paper), height: 80)
        let running = try render(ProfileRow(profile: profile, theme: .paper, isRunning: true), height: 80)
        profile.lastAttemptFailed = true
        let failed = try render(ProfileRow(profile: profile, theme: .paper), height: 80)
        XCTAssertEqual(Set([idle, running, failed]).count, 3)
    }

    func testEveryTabHasADistinctIdentifierAndAnInstalledSymbol() {
        let tabs = AppTab.allCases
        XCTAssertEqual(tabs.map(\.id), ["sessions", "snippets", "files", "search"])
        XCTAssertEqual(tabs.map(\.title), ["Sessions", "Snippets", "Files", "Search"])
        XCTAssertEqual(Set(tabs.map(\.symbol)).count, tabs.count)
        for tab in tabs {
            XCTAssertNotNil(UIImage(systemName: tab.symbol), tab.symbol)
        }
    }

    func testFilledRunIconIgnoresStrokeWidthWhileFileIconUsesIt() throws {
        func icon(_ glyph: DesignIcon.Glyph, width: CGFloat? = nil) throws -> Data {
            var icon = DesignIcon(glyph: glyph, color: .black)
            if let width { icon.strokeWidth = width }
            return try render(icon, height: 32)
        }
        XCTAssertEqual(try icon(.run), try icon(.run, width: 4))
        XCTAssertNotEqual(try icon(.files), try icon(.files, width: 4))
        XCTAssertNotEqual(try icon(.files), try icon(.run))
    }

    func testLatencyBarsUseTheRecentWindowAndDoNotTreatMissingDataAsASpike() throws {
        XCTAssertEqual(LatencyBars.median([]), 0)
        XCTAssertEqual(LatencyBars.median([14, 9, 10]), 10)
        XCTAssertFalse(LatencyBars.isSpike(50, in: []))
        XCTAssertFalse(LatencyBars.isSpike(15.9, in: [9, 10, 11]))
        XCTAssertTrue(LatencyBars.isSpike(16, in: [9, 10, 11]))
        XCTAssertFalse(LatencyBars.isSpike(16, in: [9, 10, 11], factor: 2))

        func bars(_ samples: [Double]) throws -> Data {
            try render(LatencyBars(samples: samples, theme: .night, barCount: 3), height: 28)
        }
        XCTAssertEqual(try bars([1000, 9, 10, 16]), try bars([9, 10, 16]))
        XCTAssertNotEqual(try bars([9, 10, 16]), try bars([9, 10, 11]))
        XCTAssertNotEqual(try bars([]), try bars([0, 0, 0]))
    }

    func testFileRowsDistinguishDirectoryPrivateAndPublicEntriesWithTheSameName() throws {
        var images = Set<Data>()
        for mode: UInt32 in [0o40755, 0o100600, 0o100644] {
            let entry = SFTPEntry(name: "report", attributes: SFTPAttributes(size: 1024, permissions: mode))
            images.insert(try render(FileRow(entry: entry, theme: .paper), height: 72))
        }
        XCTAssertEqual(images.count, 3)
    }

    func testTransferShowsDirectionAndAnInterruptedTransferReplacesTheStartingMessage() async throws {
        let scratch = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: scratch) }
        var images = Set<Data>()
        for direction in [FileTransfer.Direction.download, .upload] {
            let item = FileTransfer(name: "file", path: "/file", total: 50, direction: direction, destination: scratch) {
                throw SFTPError.disconnected
            }
            let card = TransferCard(transfer: item, theme: .night) {}
            let starting = try render(card, height: 140)
            images.insert(starting)
            await item.run()
            XCTAssertTrue(item.state.isInterrupted)
            XCTAssertNotEqual(try render(card, height: 140), starting)
        }
        XCTAssertEqual(images.count, 2)
    }

    func testLockRearmsInBackgroundAndCanBeDisabledWithoutAPrompt() async throws {
        let defaults = UserDefaults.standard
        let saved = defaults.object(forKey: SettingsKey.appLock)
        defer { defaults.set(saved, forKey: SettingsKey.appLock) }
        defaults.set(false, forKey: SettingsKey.appLock)
        let lock = AppLock()
        lock.enterBackground()
        XCTAssertFalse(lock.isLocked)
        defaults.set(true, forKey: SettingsKey.appLock)
        await lock.unlockIfNeeded()
        XCTAssertFalse(lock.isLocked)
        lock.enterBackground()
        XCTAssertTrue(lock.isLocked)
        let atLaunch = AppLock()
        XCTAssertTrue(atLaunch.isLocked)
        if !LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) {
            await atLaunch.unlockIfNeeded()
            XCTAssertFalse(atLaunch.isLocked)
        }
        defaults.set(false, forKey: SettingsKey.appLock)
        await lock.unlockIfNeeded()
        XCTAssertFalse(lock.isLocked)
        XCTAssertNil(lock.failure)
        let normal = try render(LockScreenView(theme: .paper, failure: nil) {})
        XCTAssertNotEqual(normal, try render(LockScreenView(theme: .paper, failure: "Try again") {}))
    }

    func testPromptLocaleTracksTheStoredLanguageAndFallsBackForStaleValues() {
        let defaults = UserDefaults.standard
        let saved = defaults.object(forKey: SettingsKey.language)
        defer { defaults.set(saved, forKey: SettingsKey.language) }
        for language in AppLanguage.allCases {
            defaults.set(language.rawValue, forKey: SettingsKey.language)
            XCTAssertEqual(AppLanguage.stored, language)
            XCTAssertEqual(language.id, language.locale.identifier)
        }
        XCTAssertEqual(Set(AppLanguage.allCases.map(\.label)), ["中文", "English"])
        defaults.set("unknown", forKey: SettingsKey.language)
        XCTAssertEqual(AppLanguage.stored, SettingsDefault.language)
    }
}
