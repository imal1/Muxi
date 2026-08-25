import XCTest
@testable import Muxi

/// The setting decides which layer a cold start lands on, and it is read from
/// user defaults rather than observed. A raw value that no longer parses — a key
/// renamed, a case dropped — must land on the front door rather than nowhere.
final class LaunchDestinationTests: XCTestCase {
    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: SettingsKey.launch)
        super.tearDown()
    }

    func testAnUnsetSettingLandsOnTheFrontDoor() {
        UserDefaults.standard.removeObject(forKey: SettingsKey.launch)

        XCTAssertEqual(LaunchDestination.stored, .welcome)
    }

    func testAStoredChoiceIsHonoured() {
        UserDefaults.standard.set(LaunchDestination.sessions.rawValue, forKey: SettingsKey.launch)

        XCTAssertEqual(LaunchDestination.stored, .sessions)
    }

    func testAValueThatNoLongerParsesFallsBackRatherThanCrashing() {
        UserDefaults.standard.set("terminal", forKey: SettingsKey.launch)

        XCTAssertEqual(LaunchDestination.stored, SettingsDefault.launch)
    }
}
