import Foundation
import XCTest
@testable import Muxi
@testable import MuxiE2EKit

func requireProgram(_ name: String) throws {
    guard Command.exists(name) else { throw XCTSkip("\(name) is not installed") }
}

/// An interactive bash in a fresh directory with a fixed prompt. bash takes no
/// prompt from the environment, and the bench runs as root, so the prompt is set
/// by an rc file to be the same everywhere.
func bashSession(
    cols: Int = 80,
    rows: Int = 24,
    files: [String: String] = [:],
    environment: [String: String] = [:]
) throws -> EditorSession {
    _ = try requireTmux()
    let s = try EditorSession(
        "bash --noprofile --rcfile .e2erc -i",
        cols: cols,
        rows: rows,
        environment: ["HISTFILE": "/dev/null", "INPUTRC": "/dev/null", "TMUX": "", "SHELL": "/bin/bash", "LESS": "", "PAGER": "less"]
            .merging(environment) { _, new in new },
        files: [".e2erc": "PS1='$ '\n", ".bashrc": "PS1='$ '\n"].merging(files) { _, new in new }
    )
    try s.waitFor("$")
    return s
}
