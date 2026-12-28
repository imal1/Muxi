import Foundation
import OSLog

enum TerminalSignposts {
    private static let signposter = OSSignposter(subsystem: "dev.imali.Muxi", category: "TerminalPipeline")

    static func begin(_ name: StaticString) -> OSSignpostIntervalState {
        let id = signposter.makeSignpostID()
        return signposter.beginInterval(name, id: id)
    }

    static func end(_ name: StaticString, _ state: OSSignpostIntervalState) {
        signposter.endInterval(name, state)
    }

    static func event(_ name: StaticString) {
        signposter.emitEvent(name)
    }
}
