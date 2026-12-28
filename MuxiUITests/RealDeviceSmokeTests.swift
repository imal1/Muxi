#if !targetEnvironment(simulator)
import XCTest

/// Real-device end-to-end UI smoke suite verifying Liquid Glass rendering,
/// NIOTS loopback SSH, Metal GPU terminal interaction, AI drawer controls,
/// and short background/foreground retention on physical iPhone hardware.
///
/// Run via `Scripts/test-device.sh --ui` or:
/// `xcodebuild test -project Muxi.xcodeproj -scheme Muxi -destination 'platform=iOS,id=<UDID>' -only-testing:MuxiUITests/RealDeviceSmokeTests`
@MainActor
final class RealDeviceSmokeTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp() {
        app.launchEnvironment["MUXI_DISABLE_DEVELOPMENT_PASSWORD"] = "1"
        app.launchArguments = [
            "-AppleLanguages", "(en)",
            "-AppleLocale", "en_US",
            "-settings.language", "en",
            "-settings.launch", "welcome",
            "-settings.appLock", "<false/>",
            "-settings.keyPresence", "<false/>"
        ]
        app.launch()
        addTeardownBlock { @MainActor [app] in
            if app.state != .notRunning { app.terminate() }
        }
    }

    private func waitAndTap(_ element: XCUIElement, timeout: TimeInterval = 12,
                            file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "Missing \(element)", file: file, line: line)
        element.tap()
    }

    private func dismissSavePasswordIfShown() {
        let later = app.buttons.matching(
            NSPredicate(format: "label IN %@", ["Not Now", "Later", "以后", "稍后"])
        ).firstMatch
        if later.waitForExistence(timeout: 4) {
            later.tap()
            _ = later.waitForNonExistence(timeout: 3)
        }
    }

    /// Launches on physical hardware, connects over NIOTS to a local LoopbackSSHServer,
    /// verifies Metal GPU terminal input/output, opens the Liquid Glass AI drawer, and
    /// confirms a brief home-screen trip keeps the live session attached (ADR-0001).
    func testDeviceColdLaunchLoopbackTerminalAIDrawerAndShortBackgroundTrip() async throws {
        let server = try await LoopbackSSHServer()
        addTeardownBlock { try await server.stop() }
        let hostName = "device-\(server.port)"

        launchApp()

        // 1. Welcome screen renders Liquid Glass entry cluster.
        waitAndTap(app.buttons["welcome.sessions"])
        waitAndTap(app.buttons["New host"])

        // 2. Create a host pointing at the on-device loopback SSH server.
        let nameField = app.textFields["profile.name"]
        waitAndTap(nameField)
        nameField.typeText(hostName)

        let hostField = app.textFields["profile.host"]
        waitAndTap(hostField)
        hostField.typeText("127.0.0.1")

        let portField = app.textFields["profile.port"]
        waitAndTap(portField)
        portField.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 2) + "\(server.port)")

        let userField = app.textFields["profile.user"]
        waitAndTap(userField)
        userField.typeText(LoopbackSSHServer.username)

        let passField = app.secureTextFields["profile.password"]
        waitAndTap(passField)
        passField.typeText(LoopbackSSHServer.password)

        // Confirm Mosh transport selector is enabled on device UI.
        XCTAssertTrue(app.buttons["Mosh"].isEnabled)

        waitAndTap(app.navigationBars.buttons["Save"])
        XCTAssertTrue(nameField.waitForNonExistence(timeout: 8))
        dismissSavePasswordIfShown()

        // 3. Connect and verify live Metal terminal screen & remote title.
        let hostButton = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", hostName)).firstMatch
        waitAndTap(hostButton)
        XCTAssertTrue(app.staticTexts["/home/tester"].waitForExistence(timeout: 15))
        XCTAssertEqual(server.events.shellCount, 1)

        // 4. Exercise key toolbar & AI drawer on real hardware.
        waitAndTap(app.buttons["AI"])
        waitAndTap(app.buttons["write a test"])
        waitAndTap(app.buttons["Send"])
        waitAndTap(app.buttons["Collapse"])

        let deadline = ContinuousClock.now + .seconds(8)
        while ContinuousClock.now < deadline {
            if String(decoding: server.events.input, as: UTF8.self).contains("write a test\r") { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        XCTAssertTrue(
            String(decoding: server.events.input, as: UTF8.self).contains("write a test\r"),
            "Expected AI drawer text to reach remote shell"
        )

        // 5. Short trip to Home screen and back must preserve the live SSH session.
        XCUIDevice.shared.press(.home)
        try await Task.sleep(for: .seconds(1))
        app.activate()
        XCTAssertTrue(app.staticTexts["/home/tester"].waitForExistence(timeout: 10))
        XCTAssertEqual(server.events.shellCount, 1, "Short background trip must not drop or reconnect the session")
    }
}
#endif
