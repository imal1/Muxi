import XCTest

extension MuxiUITests {
    func testReconnectAfterRemoteShellClosesAndShortBackgroundTrip() async throws {
        let server = try await server()
        startHost("reconnect\(server.port)", server: server, arguments: ["-settings.stickyModifiers", "<false/>"])
        XCTAssertEqual(server.events.shellCount, 1)
        try await server.closeShell()
        tap(app.buttons["Reconnect"])
        XCTAssertTrue(app.buttons["Reconnect"].waitForNonExistence(timeout: 5))
        wait(app.buttons["MOD"])
        let control = app.staticTexts["ctrl"]
        wait(control)
        control.press(forDuration: 0.5)
        XCTAssertFalse(control.isSelected)
        tap(app.buttons["/"])
        try await expectInput("/", on: server)
        XCTAssertEqual(server.events.input, Array("/".utf8))
        XCTAssertEqual(server.events.shellCount, 2)

        XCUIDevice.shared.press(.home)
        app.activate()
        tap(app.buttons["-"])
        try await expectInput("/-", on: server)
        XCTAssertEqual(server.events.shellCount, 2)
    }

    func testEnvironmentAndTmuxSettingsReachTheRemoteShell() async throws {
        let server = try await server()
        let name = "tmux\(server.port)"
        launch()
        tap(app.buttons["welcome.sessions"])
        tap(app.buttons["New host"])
        saveHost(name, port: server.port) {
            XCTAssertFalse(app.buttons["Agent"].isEnabled)
            XCTAssertTrue(app.buttons["Mosh"].isEnabled)
            // Bring the tmux section above the keyboard before tapping the
            // switch. A tap that also scrolls the form can miss the switch.
            fill(app.textFields["profile.tmuxSession"], "worker", replacing: 4)
            let attach = app.switches["profile.tmux"]
            XCTAssertTrue(attach.wait(for: \.isHittable, toEqual: true, timeout: 5))
            XCTAssertEqual(attach.value as? String, "0")
            attach.tap()
            XCTAssertEqual(attach.value as? String, "1")
            tap(app.buttons["Remove LANG"])
            tap(app.buttons["+ Add variable"])
            fill(app.textFields["NAME"], "MODE")
            fill(app.textFields["value"], "staging")
        }
        tap(button(containing: name))
        wait(app.staticTexts["/home/tester"])
        try await expectInput("tmux new -A -s 'worker'\n", on: server)
        XCTAssertEqual(server.events.environment, ["MODE": "staging"])
        tap(app.buttons["Back"])
        let live = button(containing: "ready")
        tap(live)
        wait(app.staticTexts["/home/tester"])
        tap(app.buttons["Back"])
        wait(live)
        live.press(forDuration: 0.8)
        tap(app.buttons["Close"])
        XCTAssertTrue(live.waitForNonExistence(timeout: 5))
        wait(button(containing: name))
    }

    func testRefusedEndpointShowsRetryForTerminalAndFiles() async throws {
        // Reserve a port, then release it. Both clients must handle connection refusal.
        let endpoint = try await LoopbackSSHServer()
        let name = "offline\(endpoint.port)"
        try await endpoint.stop()
        launch()
        tap(app.buttons["welcome.sessions"])
        tap(app.buttons["New host"])
        saveHost(name, port: endpoint.port)
        tap(button(containing: name))
        wait(app.buttons["Retry"])
        tap(app.buttons["Retry"])
        wait(app.staticTexts["Could not connect to 127.0.0.1"])
        // The terminal's grid button has the bare "Sessions" label.
        let back = app.buttons.matching(NSPredicate(format: "label CONTAINS '‹' AND label CONTAINS 'Sessions'")).firstMatch
        tap(back)
        XCTAssertTrue(app.buttons["Retry"].waitForNonExistence(timeout: 5))
        wait(button(containing: "Last attempt failed"))
        tap(app.tabBars.buttons["Files"])
        wait(app.staticTexts["Files"])
        tap(button(containing: name))
        wait(app.staticTexts["Could not list this directory"])
        tap(app.buttons["Try again"])
        wait(app.staticTexts["Could not list this directory"])
        tap(app.navigationBars.buttons.firstMatch)
        wait(button(containing: name))
    }

    func testCancelWhileWaitingForAuthenticationReturnsToSessions() async throws {
        let server = try await LoopbackSSHServer(passwordPolicy: .withholdReply)
        addTeardownBlock { try await server.stop() }
        let name = "cancel\(server.port)"
        launch()
        // On a cold simulator the first tap can be lost. New host is in the
        // accessibility tree even while the welcome screen covers it.
        let sessions = app.buttons["welcome.sessions"]
        tap(sessions)
        if !sessions.waitForNonExistence(timeout: 5), sessions.isHittable {
            sessions.tap()
        }
        guard sessions.waitForNonExistence(timeout: 5) else {
            XCTFail("The welcome screen still covers Sessions")
            return
        }
        tap(app.buttons["New host"])
        saveHost(name, port: server.port)
        tap(button(containing: name))
        wait(app.staticTexts["TCP established"])
        let deadline = ContinuousClock.now + .seconds(5)
        while server.events.passwordAttempts == 0 && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(25))
        }
        XCTAssertEqual(server.events.passwordAttempts, 1)
        tap(button(containing: "Cancel"))
        wait(app.tabBars.buttons["Sessions"])
        XCTAssertEqual(server.events.rejectedPasswords, 0)
        XCTAssertNil(server.events.terminal)
    }

    func testKeyGenerationAndHostTrustAreManagedSeparately() async throws {
        let server = try await server()
        startHost("known\(server.port)", server: server)
        app.terminate()
        launch()
        tap(app.buttons["welcome.more"])
        tap(app.buttons["welcome.settings"])
        tap(button(containing: "Keys and credentials"))
        wait(app.navigationBars["Keys and credentials"])

        let endpoint = "127.0.0.1:\(server.port)"
        let remove = app.buttons["knownHost.remove.\(endpoint)"]
        wait(app.staticTexts[endpoint])
        tap(remove)
        tap(app.alerts.buttons["Cancel"])
        wait(remove)
        tap(remove)
        tap(app.alerts.buttons["Remove"])
        XCTAssertTrue(remove.waitForNonExistence(timeout: 5))

        let keys = app.descendants(matching: .any).matching(
            NSPredicate(format: "label BEGINSWITH 'id_ed25519' AND label CONTAINS 'SHA256:'")
        )
        let original = Set(keys.allElementsBoundByIndex.map(\.label))
        tap(app.buttons["Generate a key"])
        tap(app.alerts.buttons["Copy public key"])
        let created = try XCTUnwrap(keys.allElementsBoundByIndex.first { !original.contains($0.label) })
        let parts = created.label.components(separatedBy: ", ")
        let keyName = try XCTUnwrap(parts.first)
        let fingerprint = try XCTUnwrap(parts.last)
        XCTAssertTrue(keyName.hasPrefix("id_ed25519"))
        XCTAssertTrue(fingerprint.hasPrefix("SHA256:"))
        created.press(forDuration: 0.8)
        tap(app.buttons["Copy public key"])

        app.terminate()
        launch()
        tap(app.buttons["welcome.more"])
        tap(app.buttons["welcome.new host"])
        let keyProfile = "key\(server.port)"
        saveHost(keyProfile, port: server.port, password: "") {
            tap(app.buttons["Private key"])
            tap(button(containing: "SHA256:"))
            tap(app.buttons[keyName])
            wait(button(containing: fingerprint))
        }
        tap(app.buttons["welcome.more"])
        tap(app.buttons["welcome.settings"])
        tap(button(containing: "Keys and credentials"))
        let linked = keys.matching(NSPredicate(format: "label CONTAINS %@", fingerprint)).firstMatch
        wait(linked)
        XCTAssertTrue(linked.label.contains("1 host"))
        linked.press(forDuration: 0.8)
        tap(app.buttons["Delete"])
        tap(app.alerts.buttons["Cancel"])
        linked.press(forDuration: 0.8)
        tap(app.buttons["Delete"])
        tap(app.alerts.buttons["Delete"])
        XCTAssertTrue(linked.waitForNonExistence(timeout: 5))
        XCTAssertEqual(Set(keys.allElementsBoundByIndex.map(\.label)), original)

        app.terminate()
        launch()
        tap(app.buttons["welcome.sessions"])
        tap(button(containing: keyProfile))
        tap(app.alerts["Password"].buttons["Cancel"])
    }

    func testSettingsTitleChangesWithTheSelectedLanguage() {
        launch(english: false)
        tap(app.buttons["welcome.more"])
        tap(app.buttons["welcome.settings"])
        tap(app.buttons["中文"])
        wait(app.staticTexts["语言"])
        wait(app.navigationBars["设置"])
        tap(app.buttons["English"])
        wait(app.buttons["Night"])
        XCTAssertTrue(app.buttons["English"].isSelected)
        wait(app.navigationBars["Settings"])
        tap(app.buttons["中文"])
        wait(app.staticTexts["语言"])
        XCTAssertTrue(app.buttons["中文"].isSelected)
        wait(app.navigationBars["设置"])
    }

    func testPasswordRejectionReturnsToRetryWhenServerAllowsAnotherAttempt() async throws {
        let server = try await LoopbackSSHServer(passwordPolicy: .allowRetry)
        addTeardownBlock { try await server.stop() }
        let name = "retry\(server.port)"
        launch()
        tap(app.buttons["welcome.sessions"])
        tap(app.buttons["New host"])
        saveHost(name, port: server.port, password: "incorrect")
        tap(button(containing: name))
        wait(app.buttons["Retry"])
        wait(app.staticTexts["127.0.0.1 refused these credentials"])
        XCTAssertEqual(server.events.rejectedPasswords, 1)
        tap(app.buttons["Retry"])
        wait(app.buttons["Edit credentials"])
        XCTAssertEqual(server.events.rejectedPasswords, 2)
        XCTAssertNil(server.events.terminal)

        tap(app.buttons["Edit credentials"])
        fill(app.secureTextFields["profile.password"], LoopbackSSHServer.password, replacing: "incorrect".count)
        tap(app.navigationBars.buttons["Save"])
        declinePasswordStorageIfOffered(returningTo: app.buttons["New host"])
        tap(button(containing: "\(LoopbackSSHServer.username)@127.0.0.1:\(server.port)"))
        wait(app.staticTexts["/home/tester"])
        XCTAssertEqual(server.events.passwordAttempts, 3)
        XCTAssertEqual(server.events.shellCount, 1)
    }

    func testHostKeyChangeCanOpenKnownHostsAndForgetFingerprintToReconnect() async throws {
        let server = try await server()
        let name = "rotated\(server.port)"
        startHost(name, server: server)
        XCTAssertEqual(server.events.shellCount, 1)

        // Close the live session, rotate the host key, and dial again to trigger hostKeyChanged.
        tap(app.buttons["Back"])
        let live = button(containing: "ready")
        wait(live)
        live.press(forDuration: 0.8)
        tap(app.buttons["Close"])
        XCTAssertTrue(live.waitForNonExistence(timeout: 5))

        server.rotateHostKey()
        tap(button(containing: name))
        wait(app.staticTexts["127.0.0.1 is not the machine it was"])

        // Cancelling keeps the old fingerprint in Known hosts and does not retry.
        let retry = app.buttons["Forget fingerprint and retry"]
        let confirmation = app.alerts["Remove the saved fingerprint?"]
        tap(retry)
        tap(confirmation.buttons["Cancel"])
        tap(app.buttons["Known hosts"])
        wait(app.navigationBars["Keys and credentials"])
        let endpoint = "127.0.0.1:\(server.port)"
        wait(app.staticTexts[endpoint])
        let remove = app.buttons["knownHost.remove.\(endpoint)"]
        wait(remove)
        // Accessibility can report a 44 pt frame as 43.99999999999994 after coordinate conversion.
        let frame = remove.frame
        let roundingTolerance: CGFloat = 1e-6
        XCTAssertGreaterThanOrEqual(frame.width + roundingTolerance, 44)
        XCTAssertGreaterThanOrEqual(frame.height + roundingTolerance, 44)
        XCTAssertEqual(server.events.shellCount, 1)
        tap(app.navigationBars["Keys and credentials"].buttons["Done"])
        XCTAssertTrue(app.navigationBars["Keys and credentials"].waitForNonExistence(timeout: 5))

        // Explicit confirmation reconnects with the new key.
        tap(button(containing: name))
        wait(app.staticTexts["127.0.0.1 is not the machine it was"])
        tap(retry)
        tap(confirmation.buttons["Remove"])
        wait(app.staticTexts["/home/tester"])
        XCTAssertEqual(server.events.shellCount, 2)

        // Only confirming the menu action removes the pin, leaving the profile intact.
        tap(app.buttons["Back"])
        let hostRow = button(containing: "\(LoopbackSSHServer.username)@\(endpoint)")
        let forget = app.buttons["Forget fingerprint"]
        wait(hostRow)
        hostRow.press(forDuration: 0.8)
        tap(forget)
        tap(confirmation.buttons["Cancel"])
        hostRow.press(forDuration: 0.8)
        tap(forget)
        tap(confirmation.buttons["Remove"])
        hostRow.press(forDuration: 0.8)
        wait(app.buttons["Edit"])
        XCTAssertFalse(forget.exists)
    }
}
