import Foundation
import Synchronization

final class TerminalEngine: Sendable {
    private struct State {
        let terminal: GhosttyTerminal
        var renderScheduled = false

        init(scrollbackRows: Int) {
            terminal = GhosttyTerminal(maxScrollbackRows: scrollbackRows)
        }
    }

    private let queue = DispatchQueue(label: "dev.imali.Muxi.engine", qos: .userInteractive)
    private let state: Mutex<State>

    init(scrollbackRows: Int = 5000) {
        state = Mutex(State(scrollbackRows: scrollbackRows))
    }

    func resize(cols: Int, rows: Int, deliver: @escaping @Sendable (TerminalSnapshot) -> Void) {
        queue.async { [weak self] in
            guard let self else { return }
            let signpost = TerminalSignposts.begin("TerminalEngine.resize")
            defer { TerminalSignposts.end("TerminalEngine.resize", signpost) }

            let snapshot = self.state.withLock { state in
                state.terminal.resize(cols: cols, rows: rows)
                let snapSignpost = TerminalSignposts.begin("TerminalEngine.snapshot.resize")
                let result = state.terminal.takeDirtySnapshot(cellMode: .full, scrollbackMode: .full)
                TerminalSignposts.end("TerminalEngine.snapshot.resize", snapSignpost)
                return result
            }
            deliver(snapshot)
        }
    }

    func feed(_ bytes: [UInt8], deliver: @escaping @Sendable (TerminalSnapshot) -> Void) {
        queue.async { [weak self] in
            guard let self else { return }
            let signpost = TerminalSignposts.begin("TerminalEngine.feed")
            defer { TerminalSignposts.end("TerminalEngine.feed", signpost) }

            let immediate = bytes.count < 256
            enum RenderAction {
                case emit(TerminalSnapshot)
                case scheduleCoalesced
                case none
            }

            let action: RenderAction = self.state.withLock { state in
                state.terminal.feed(bytes)
                if immediate {
                    state.renderScheduled = false
                    let snapSignpost = TerminalSignposts.begin("TerminalEngine.snapshot.immediate")
                    let result = state.terminal.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
                    TerminalSignposts.end("TerminalEngine.snapshot.immediate", snapSignpost)
                    return .emit(result)
                }
                guard !state.renderScheduled else { return .none }
                state.renderScheduled = true
                return .scheduleCoalesced
            }

            switch action {
            case .emit(let snapshot):
                deliver(snapshot)
            case .scheduleCoalesced:
                self.queue.async { [weak self] in
                    guard let self else { return }
                    let snapshot: TerminalSnapshot? = self.state.withLock { state in
                        guard state.renderScheduled else { return nil }
                        state.renderScheduled = false
                        let snapSignpost = TerminalSignposts.begin("TerminalEngine.snapshot.coalesced")
                        let result = state.terminal.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
                        TerminalSignposts.end("TerminalEngine.snapshot.coalesced", snapSignpost)
                        return result
                    }
                    if let snapshot {
                        deliver(snapshot)
                    }
                }
            case .none:
                break
            }
        }
    }

    func snapshot(deliver: @escaping @Sendable (TerminalSnapshot) -> Void) {
        queue.async { [weak self] in
            guard let self else { return }
            let snapshot = self.state.withLock { state in
                let snapSignpost = TerminalSignposts.begin("TerminalEngine.snapshot.initial")
                let result = state.terminal.takeDirtySnapshot(cellMode: .full, scrollbackMode: .full)
                TerminalSignposts.end("TerminalEngine.snapshot.initial", snapSignpost)
                return result
            }
            deliver(snapshot)
        }
    }

    func tail(rows: Int, deliver: @escaping @Sendable ([PreviewLine]) -> Void) {
        queue.async { [weak self] in
            guard let self else { return }
            let lines = self.state.withLock { $0.terminal.tailRuns(rows: rows) }
            deliver(lines)
        }
    }
}
