import Foundation
#if canImport(os)
import os

enum TerminalSignposts {
    private static let log = OSLog(subsystem: "dev.imali.Muxi", category: "TerminalPipeline")

    static func begin(_ name: StaticString) -> OSSignpostID {
        let id = OSSignpostID(log: log)
        os_signpost(.begin, log: log, name: name, signpostID: id)
        return id
    }

    static func end(_ name: StaticString, _ id: OSSignpostID) {
        os_signpost(.end, log: log, name: name, signpostID: id)
    }

    static func event(_ name: StaticString) {
        os_signpost(.event, log: log, name: name)
    }
}
#else
/// Signposts are an Apple instrument. The end-to-end harness builds the terminal
/// pipeline on Linux as well, where the calls have nothing to report to.
enum TerminalSignposts {
    struct OSSignpostID {}

    static func begin(_ name: StaticString) -> OSSignpostID { OSSignpostID() }
    static func end(_ name: StaticString, _ id: OSSignpostID) {}
    static func event(_ name: StaticString) {}
}
#endif
