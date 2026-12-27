import XCTest

extension MuxiUITests {
    func testToolbarDrawerAndSessionSwitcherSendTheExpectedBytes() async throws {
        let server = try await server()
        let name = "shell\(server.port)"
        startHost(name, server: server)

        for key in ["esc", "⇥", "ctrl", "/", "alt", "-", "|"] {
            tap(app.buttons[key])
        }
        try await expectInput("\u{1b}\t\u{1f}\u{1b}-|", on: server)
        tap(app.buttons["NAV"])
        for key in ["←", "↓", "↑", "→", "home", "end", "pgdn"] {
            tap(app.buttons[key])
        }
        try await expectInput("\u{1b}[D\u{1b}[B\u{1b}[A\u{1b}[C\u{1b}[H\u{1b}[F\u{1b}[6~", on: server)
        tap(app.buttons["TMUX"])
        for key in ["^b prefix", "c", "n", "%", "\"", "[ copy", "d detach"] {
            tap(app.buttons[key])
        }
        try await expectInput("\u{2}\u{2}c\u{2}n\u{2}%\u{2}\"\u{2}[\u{2}d", on: server)

        tap(app.buttons["AI"])
        XCTAssertFalse(app.buttons["Send"].isEnabled)
        tap(app.buttons["write a test"])
        tap(app.buttons["Send"])
        try await expectInput("write a test\r", on: server)
        XCTAssertFalse(app.buttons["Send"].isEnabled)
        tap(app.buttons["Collapse"])
        tap(app.buttons["terminal.sessions"])
        tap(button(containing: "New session"))
        let picker = app.navigationBars["Start a session"]
        wait(picker)
        tap(picker.buttons["Cancel"])
        XCTAssertTrue(picker.waitForNonExistence(timeout: 5))
        XCTAssertEqual(server.events.shellCount, 1)
        tap(button(containing: "New session"))
        tap(app.buttons["sessionPicker.\(name)"])
        XCTAssertTrue(picker.waitForNonExistence(timeout: 5))
        wait(app.staticTexts["/home/tester"])
        XCTAssertEqual(server.events.shellCount, 2)
        tap(app.buttons["terminal.sessions"])
        let tiles = app.buttons.matching(identifier: "session.tile")
        wait(tiles.element(boundBy: 1))
        XCTAssertEqual(tiles.count, 2)
        tap(tiles.element(boundBy: 0))
        XCTAssertTrue(tiles.firstMatch.waitForNonExistence(timeout: 5))
        // A swipe confined to the small path label can be shorter than the gesture threshold.
        let title = app.staticTexts["/home/tester"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        title.press(forDuration: 0.1, thenDragTo: title.withOffset(CGVector(dx: 0, dy: 140)))
        let second = tiles.element(boundBy: 1)
        wait(second)
        second.press(forDuration: 0.8)
        tap(app.buttons["Close"])
        XCTAssertTrue(second.waitForNonExistence(timeout: 5))
        XCTAssertEqual(tiles.count, 1)
        tap(app.buttons["Done"])
        XCTAssertEqual(server.events.shellCount, 2)
        tap(app.buttons["Back"])
        wait(app.tabBars.buttons["Sessions"])
        wait(button(containing: "write a test"))
    }

    func testDirectoryNavigationDownloadAndOpenInTerminal() async throws {
        let server = try await server()
        let name = "files\(server.port)"
        startHost(name, server: server)
        tap(app.buttons["Back"])
        tap(app.tabBars.buttons["Files"])
        tap(button(containing: name))
        wait(app.staticTexts["/home/tester"])
        wait(button(containing: "owner only"))
        tap(button(containing: "docs"))
        wait(app.staticTexts["/home/tester/docs"])
        wait(app.staticTexts["Nothing here"])
        tap(app.navigationBars.buttons.firstMatch)
        tap(button(containing: "hello.txt"))
        wait(app.staticTexts["Saved to Downloads"])
        tap(app.buttons["Done"])
        button(containing: "private.txt").press(forDuration: 0.8)
        tap(app.buttons["Download"])
        wait(app.staticTexts["Saved to Downloads"])
        tap(app.buttons["Done"])
        button(containing: "docs").press(forDuration: 0.8)
        tap(app.buttons["Open directory in terminal"])
        wait(app.buttons["MOD"])
        try await expectInput("cd '/home/tester/docs'\n", on: server)
    }

    private func createCommand(_ name: String, steps: [String]) {
        tap(app.buttons["New snippet"])
        let save = app.navigationBars.buttons["Save"]
        wait(save)
        XCTAssertFalse(save.isEnabled)
        fill(app.textFields["snippet.name"], name)
        for (index, text) in steps.enumerated() {
            if index > 0 { tap(app.buttons["Add step"]) }
            fill(app.descendants(matching: .any)["snippet.step.\(index)"], text)
        }
        tap(save)
        wait(app.staticTexts[name])
    }

    func testDeletingTheOnlySnippetReturnsToTheEmptyList() {
        launch(arguments: ["-dev.imali.Muxi.runbooks", "<5b5d>"])
        tap(app.buttons["welcome.snippets"])
        wait(app.staticTexts["Nothing saved yet"])
        createCommand("health", steps: ["whoami"])
        deleteCommand("health")
        wait(app.staticTexts["Nothing saved yet"])
        XCTAssertTrue(app.buttons["New snippet"].isHittable)
        createCommand("report", steps: ["pwd", "date"])
        XCTAssertFalse(app.staticTexts["Nothing saved yet"].exists)
        createCommand("status", steps: ["uptime"])
        deleteCommand("status")
        wait(app.staticTexts["report"])
        wait(app.buttons["Run 2 steps"])
        deleteCommand("report")
        wait(app.staticTexts["Nothing saved yet"])
        app.terminate()
        launch()
        tap(app.buttons["welcome.snippets"])
        wait(app.staticTexts["Nothing saved yet"])
    }

    private func deleteCommand(_ name: String) {
        let row = app.cells.containing(.staticText, identifier: name).firstMatch
        wait(row)
        // Start inside the card, away from the short title and the Run button.
        let start = row.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.5))
        let end = row.coordinate(withNormalizedOffset: CGVector(dx: 0.46, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
        tap(app.buttons["Delete"])
        XCTAssertTrue(row.waitForNonExistence(timeout: 5))
    }

    func testSnippetConfirmationCanCancelOrStartANewSession() async throws {
        let server = try await server()
        let name = "snippet\(server.port)"
        launch(arguments: ["-dev.imali.Muxi.runbooks", "<5b5d>"])
        tap(app.buttons["welcome.more"])
        tap(app.buttons["welcome.new host"])
        saveHost(name, port: server.port)
        tap(app.buttons["welcome.snippets"])
        createCommand("health", steps: ["whoami"])
        let run = app.cells.containing(.staticText, identifier: "health").buttons["Run"]
        tap(run)
        let chooser = app.sheets["health"]
        wait(chooser)
        if chooser.buttons["Cancel"].exists {
            tap(chooser.buttons["Cancel"])
        } else {
            // The compact system menu dismisses when tapping outside the sheet.
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.06, dy: 0.08)).tap()
        }
        XCTAssertTrue(chooser.waitForNonExistence(timeout: 5))
        XCTAssertEqual(server.events.shellCount, 0)
        tap(run)
        tap(chooser.buttons[name])
        wait(app.staticTexts["/home/tester"])
        XCTAssertTrue(server.events.input.isEmpty)
        tap(app.buttons["Run step"])
        try await expectInput("whoami\r", on: server)
        tap(app.buttons["Done"])
        tap(app.buttons["Back"])
        wait(app.staticTexts["health"])
        XCTAssertEqual(server.events.shellCount, 1)
        XCTAssertEqual(server.events.input, Array("whoami\r".utf8))
    }

    func testSnippetAndRunbookUseTheLiveSessionAndRequireEachStep() async throws {
        let server = try await server()
        let name = "run\(server.port)"
        startHost(name, server: server, arguments: ["-dev.imali.Muxi.runbooks", "<5b5d>"])
        tap(app.buttons["SNIP"])
        tap(app.buttons["terminal.snippets"])
        wait(app.staticTexts["Nothing saved yet"])
        XCTAssertTrue(app.tabBars.buttons["Snippets"].isSelected)
        createCommand("check", steps: ["uptime"])
        createCommand("deploy", steps: ["pwd", "date"])
        tap(app.buttons["Run 2 steps"])
        tap(app.buttons[name])
        wait(app.buttons["Run step"])
        XCTAssertTrue(server.events.input.isEmpty)
        tap(app.buttons["Run step"])
        try await expectInput("pwd\r", on: server)
        XCTAssertEqual(server.events.input, Array("pwd\r".utf8))
        tap(app.buttons["Run step"])
        try await expectInput("pwd\rdate\r", on: server)
        wait(app.staticTexts["Nothing left to run"])
        tap(app.buttons["Done"])
        tap(app.buttons["SNIP"])
        tap(app.buttons["check"])
        try await expectInput("date\ruptime", on: server)
        app.buttons["check"].press(forDuration: 0.8)
        let command = app.alerts["check"]
        wait(command)
        tap(command.buttons["Cancel"])
        app.buttons["check"].press(forDuration: 0.8)
        fill(command.textFields.firstMatch, "pwd", replacing: 6)
        tap(command.buttons["Run"])
        try await expectInput("uptimepwd\r", on: server)
        tap(button(containing: "deploy"))
        tap(app.buttons["Stop runbook"])
        XCTAssertTrue(app.buttons["Run step"].waitForNonExistence(timeout: 5))
        tap(app.buttons["Back"])
        tap(app.staticTexts["deploy"])
        tap(app.buttons.matching(identifier: "Remove step").firstMatch)
        tap(app.navigationBars.buttons["Save"])
        XCTAssertTrue(app.buttons["Run 2 steps"].waitForNonExistence(timeout: 5))
        deleteCommand("check")
        wait(app.staticTexts["deploy"])
        app.terminate()
        launch()
        tap(app.buttons["welcome.snippets"])
        wait(app.staticTexts["deploy"])
        XCTAssertFalse(app.staticTexts["check"].exists)
        XCTAssertFalse(app.buttons["Run 2 steps"].exists)
    }
}
