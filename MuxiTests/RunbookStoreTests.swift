import XCTest
@testable import Muxi

@MainActor
final class RunbookStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUp() {
        super.setUp()
        suiteName = "RunbookStoreTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    /// The whole point of the one-model decision: a snippet and a three-step
    /// procedure come back out of the same array, in the order they went in.
    func testSnippetsAndMultiStepRunbooksSurviveARestart() {
        let store = RunbookStore(defaults: defaults)
        store.save(Runbook(name: "Attach tmux", steps: ["tmux attach || tmux new"]))
        store.save(
            Runbook(
                name: "Deploy api",
                steps: ["cd /srv/api", "git pull --ff-only", "sudo systemctl restart api"]
            )
        )

        let reopened = RunbookStore(defaults: defaults)
        XCTAssertEqual(reopened.runbooks.map(\.name), ["Attach tmux", "Deploy api"])
        XCTAssertEqual(reopened.snippets.map(\.name), ["Attach tmux"])
        XCTAssertEqual(reopened.procedures.map(\.name), ["Deploy api"])
        XCTAssertEqual(reopened.procedures.first?.steps.count, 3)
        XCTAssertEqual(reopened.procedures.first?.steps.last, "sudo systemctl restart api")
    }

    func testEditingReplacesRatherThanAppends() {
        let store = RunbookStore(defaults: defaults)
        var runbook = Runbook(name: "Disk usage", steps: ["df -h"])
        store.save(runbook)
        runbook.steps = ["df -h /"]
        store.save(runbook)

        XCTAssertEqual(store.runbooks.count, 1)
        XCTAssertEqual(RunbookStore(defaults: defaults).runbooks.first?.steps, ["df -h /"])
    }

    func testDeletingRemovesIt() {
        let store = RunbookStore(defaults: defaults)
        let runbook = Runbook(name: "Top CPU", steps: ["top -b -n1 | head -8"])
        store.save(runbook)

        store.delete(runbook)

        XCTAssertTrue(RunbookStore(defaults: defaults).runbooks.isEmpty)
    }

    /// The screen drags rows inside one of its two lists. The other list holds
    /// positions in the same array, and must come out untouched.
    func testReorderingOneListLeavesTheOtherAlone() {
        let store = RunbookStore(defaults: defaults)
        let first = Runbook(name: "Attach tmux", steps: ["tmux attach"])
        let procedure = Runbook(name: "Deploy api", steps: ["cd /srv/api", "git pull"])
        let second = Runbook(name: "Disk usage", steps: ["df -h"])
        [first, procedure, second].forEach(store.save)

        store.reorder([second, first])

        XCTAssertEqual(store.runbooks.map(\.name), ["Disk usage", "Deploy api", "Attach tmux"])
        XCTAssertEqual(RunbookStore(defaults: defaults).snippets.map(\.name), ["Disk usage", "Attach tmux"])
    }
}
