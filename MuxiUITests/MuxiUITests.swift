import XCTest

@MainActor
final class MuxiUITests: XCTestCase {
    let app = XCUIApplication()

    func launch(english: Bool = true, welcome: Bool = true, arguments: [String] = []) {
        continueAfterFailure = false
        app.launchEnvironment["MUXI_DISABLE_DEVELOPMENT_PASSWORD"] = "1"
        // The key store reads a Bool object. Plain "NO" is an argument-domain string.
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US",
                               "-settings.appLock", "<false/>", "-settings.keyPresence", "<false/>"]
        if english { app.launchArguments += ["-settings.language", "en"] }
        if welcome { app.launchArguments += ["-settings.launch", "welcome"] }
        app.launchArguments += arguments
        app.launch()
        addTeardownBlock { @MainActor [app] in
            if app.state != .notRunning { app.terminate() }
        }
    }

    func wait(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        guard !element.exists && !element.waitForExistence(timeout: 10) else { return }
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Accessibility hierarchy"
        add(hierarchy)
        XCTFail("Missing \(element)", file: file, line: line)
    }

    func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        wait(element, file: file, line: line)
        element.tap()
    }

    func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    func fill(_ field: XCUIElement, _ value: String, replacing count: Int = 0) {
        tap(field)
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: count) + value)
    }

    func declinePasswordStorageIfOffered(returningTo control: XCUIElement) {
        // The system sheet follows the simulator language, independently of Muxi.
        let later = app.buttons.matching(
            NSPredicate(format: "label IN %@", ["Not Now", "Later", "以后", "稍后"])
        ).firstMatch
        if later.waitForExistence(timeout: 12) {
            // On first launch the sheet can appear before it accepts taps.
            for _ in 0..<2 {
                guard later.wait(for: \.isHittable, toEqual: true, timeout: 5) else { break }
                later.tap()
                if later.waitForNonExistence(timeout: 3) { break }
            }
            XCTAssertTrue(later.waitForNonExistence(timeout: 3), "Password storage sheet is still open")
        }
        // The system can keep intercepting taps after its buttons disappear.
        XCTAssertTrue(control.wait(for: \.isHittable, toEqual: true, timeout: 10),
                      "The app is still covered after password entry")
    }

    func saveHost(_ name: String, port: Int, password: String = LoopbackSSHServer.password,
                  configure: () -> Void = {}) {
        wait(app.textFields["profile.name"])
        let save = app.navigationBars.buttons["Save"]
        XCTAssertFalse(save.isEnabled)
        fill(app.textFields["profile.name"], name)
        fill(app.textFields["profile.host"], "127.0.0.1")
        fill(app.textFields["profile.port"], String(port), replacing: 2)
        fill(app.textFields["profile.user"], LoopbackSSHServer.username)
        if !password.isEmpty {
            fill(app.secureTextFields["profile.password"], password)
        }
        configure()
        XCTAssertTrue(save.isEnabled)
        tap(save)
        XCTAssertTrue(app.textFields["profile.name"].waitForNonExistence(timeout: 5))
        if !password.isEmpty {
            // The editor is presented from either Welcome or Sessions.
            let screen = app.buttons.matching(
                NSPredicate(format: "identifier == 'welcome.sessions' OR label == 'New host'")
            ).firstMatch
            declinePasswordStorageIfOffered(returningTo: screen)
        }
    }

    func startHost(_ name: String, server: LoopbackSSHServer, arguments: [String] = []) {
        launch(arguments: arguments)
        tap(app.buttons["welcome.sessions"])
        tap(app.buttons["New host"])
        saveHost(name, port: server.port)
        tap(button(containing: name))
        wait(app.staticTexts["/home/tester"])
    }

    func server() async throws -> LoopbackSSHServer {
        let server = try await LoopbackSSHServer()
        addTeardownBlock { try await server.stop() }
        return server
    }

    func expectInput(_ expected: String, on server: LoopbackSSHServer,
                     file: StaticString = #filePath, line: UInt = #line) async throws {
        let deadline = ContinuousClock.now + .seconds(5)
        while ContinuousClock.now < deadline {
            if String(decoding: server.events.input, as: UTF8.self).contains(expected) { return }
            try await Task.sleep(for: .milliseconds(25))
        }
        XCTFail("Expected \(expected.debugDescription), got \(server.events.input)", file: file, line: line)
    }

    private func pullToWelcome() {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.28))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.88))
        start.press(forDuration: 0.1, thenDragTo: end)
        wait(app.buttons["welcome.more"])
    }

    func testWelcomeCardsOpenEmptyListsAndPullDownReturnsHome() {
        // [] encoded as property-list data, scoped to this read-only launch.
        launch(arguments: ["-dev.imali.Muxi.profiles", "<5b5d>", "-dev.imali.Muxi.runbooks", "<5b5d>"])
        tap(app.buttons["welcome.more"])
        wait(app.buttons["welcome.settings"])
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.25)).tap()
        XCTAssertTrue(app.buttons["welcome.settings"].waitForNonExistence(timeout: 5))
        tap(app.buttons["welcome.files"])
        wait(app.staticTexts["No hosts yet"])
        pullToWelcome()
        tap(app.buttons["welcome.snippets"])
        wait(app.staticTexts["Nothing saved yet"])
        tap(app.buttons["New snippet"])
        tap(app.navigationBars.buttons["Cancel"])
        pullToWelcome()
        tap(app.buttons["welcome.sessions"])
        wait(app.staticTexts["No hosts yet."])
        tap(app.buttons["New host"])
        tap(app.navigationBars.buttons["Sessions"])
        wait(app.buttons["New host"])
    }

    func testCreateSearchReopenAndDeleteHostWithoutPersistingPassword() async throws {
        let server = try await server()
        let name = "profile\(server.port)"
        launch()
        wait(app.staticTexts["Welcome back"])
        tap(app.buttons["welcome.more"])
        tap(app.buttons["welcome.new host"])
        saveHost(name, port: server.port)
        tap(app.buttons["welcome.sessions"])
        wait(button(containing: name))
        tap(app.tabBars.buttons["Search"])
        let search = app.searchFields.firstMatch
        fill(search, "notahost")
        wait(app.staticTexts["No host matches."])
        fill(search, String(server.port), replacing: 9)
        wait(button(containing: name))

        app.terminate()
        launch()
        tap(app.buttons["welcome.sessions"])
        tap(button(containing: name))
        let prompt = app.alerts["Password"]
        wait(prompt)
        tap(prompt.buttons["Cancel"])
        tap(button(containing: name))
        fill(prompt.secureTextFields.firstMatch, LoopbackSSHServer.password)
        tap(prompt.buttons["Connect"])
        declinePasswordStorageIfOffered(returningTo: app.buttons["Back"])
        wait(app.staticTexts["/home/tester"])
        tap(app.buttons["Back"])
        let saved = button(containing: "\(LoopbackSSHServer.username)@127.0.0.1:\(server.port)")
        wait(saved)
        saved.press(forDuration: 0.8)
        tap(app.buttons["Edit"])
        wait(app.textFields["profile.port"])
        XCTAssertEqual(app.textFields["profile.port"].value as? String, String(server.port))
        tap(app.navigationBars.buttons["Sessions"])
        saved.press(forDuration: 0.8)
        tap(app.buttons["Delete"])
        XCTAssertTrue(saved.waitForNonExistence(timeout: 5))
    }

    func testLanguageThemeFontAndColdLaunchPreference() {
        launch(english: false)
        tap(app.buttons["welcome.more"])
        tap(app.buttons["welcome.settings"])
        tap(app.buttons["English"])
        wait(app.staticTexts.matching(NSPredicate(format: "label ==[c] 'Language'")).firstMatch)
        XCTAssertTrue(app.buttons["English"].isSelected)
        wait(app.buttons["Night"])
        tap(app.buttons["中文"])
        wait(app.staticTexts["语言"])
        wait(app.buttons["夜间"])
        XCTAssertTrue(app.buttons["中文"].isSelected)
        tap(app.buttons["English"])
        wait(app.buttons["Night"])
        tap(app.scrollViews.buttons["Sessions"])
        tap(app.buttons["Night"])
        XCTAssertTrue(app.buttons["Night"].isSelected)
        tap(app.buttons["System"])
        tap(app.buttons["Day"])
        tap(button(containing: "Terminal font"))
        wait(app.navigationBars["Terminal font"])
        tap(button(containing: "SF Mono"))
        tap(app.buttons["18"])
        XCTAssertTrue(app.buttons["18"].isSelected)
        tap(app.navigationBars.buttons.firstMatch)
        wait(button(containing: "18 pt"))
        tap(button(containing: "Size"))
        tap(app.buttons["14"])
        tap(app.navigationBars.buttons.firstMatch)
        wait(button(containing: "14 pt"))
        let scrollback = button(containing: "Scrollback")
        tap(scrollback)
        tap(app.buttons["1,000 lines"])
        XCTAssertTrue(scrollback.label.contains("1,000 lines"))
        tap(scrollback)
        tap(app.buttons["5,000 lines"])
        XCTAssertTrue(scrollback.label.contains("5,000 lines"))
        app.terminate()

        launch(english: false, welcome: false)
        wait(app.buttons["New host"])
        XCTAssertFalse(app.buttons["welcome.more"].exists)
        pullToWelcome()
        wait(app.staticTexts["Welcome back"])
        tap(app.buttons["welcome.more"])
        tap(app.buttons["welcome.settings"])
        wait(app.navigationBars["Settings"])
        XCTAssertTrue(app.buttons["English"].isSelected)
        tap(app.buttons["Home"])
        XCTAssertTrue(app.buttons["Home"].isSelected)
    }
}
