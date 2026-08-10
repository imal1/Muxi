import Foundation

final class TerminalEngine: @unchecked Sendable {
    private let queue = DispatchQueue(label: "dev.imali.Muxi.engine", qos: .userInteractive)
    private let parser = VTParser()
    private let buffer: TerminalBuffer
    private var renderScheduled = false

    init(scrollbackRows: Int = 5000) {
        buffer = TerminalBuffer(maxScrollbackRows: scrollbackRows)
    }

    func resize(cols: Int, rows: Int, deliver: @escaping @Sendable (TerminalSnapshot) -> Void) {
        queue.async { [weak self] in
            guard let self else { return }
            let signpost = TerminalSignposts.begin("TerminalEngine.resize")
            defer { TerminalSignposts.end("TerminalEngine.resize", signpost) }

            self.buffer.resize(cols: cols, rows: rows)
            self.deliverSnapshot("TerminalEngine.snapshot.resize", cellMode: .full, scrollbackMode: .full, deliver: deliver)
        }
    }

    func feed(_ bytes: [UInt8], deliver: @escaping @Sendable (TerminalSnapshot) -> Void) {
        queue.async { [weak self] in
            guard let self else { return }
            let signpost = TerminalSignposts.begin("TerminalEngine.feed")
            defer { TerminalSignposts.end("TerminalEngine.feed", signpost) }

            self.parser.parse(bytes, into: self.buffer)
            self.requestRender(immediate: bytes.count < 256, deliver: deliver)
        }
    }

    func snapshot(deliver: @escaping @Sendable (TerminalSnapshot) -> Void) {
        queue.async { [weak self] in
            guard let self else { return }
            self.deliverSnapshot("TerminalEngine.snapshot.initial", cellMode: .full, scrollbackMode: .full, deliver: deliver)
        }
    }

    func tail(rows: Int, deliver: @escaping @Sendable ([PreviewLine]) -> Void) {
        queue.async { [weak self] in
            guard let self else { return }
            deliver(self.buffer.tailRuns(rows: rows))
        }
    }

    private func requestRender(immediate: Bool, deliver: @escaping @Sendable (TerminalSnapshot) -> Void) {
        if immediate {
            renderScheduled = false
            deliverSnapshot("TerminalEngine.snapshot.immediate", cellMode: .delta, scrollbackMode: .delta, deliver: deliver)
            return
        }

        guard !renderScheduled else { return }
        renderScheduled = true
        queue.async { [weak self] in
            guard let self else { return }
            guard self.renderScheduled else { return }
            self.renderScheduled = false
            self.deliverSnapshot("TerminalEngine.snapshot.coalesced", cellMode: .delta, scrollbackMode: .delta, deliver: deliver)
        }
    }

    private func deliverSnapshot(
        _ name: StaticString,
        cellMode: CellSnapshotMode,
        scrollbackMode: ScrollbackSnapshotMode,
        deliver: @escaping @Sendable (TerminalSnapshot) -> Void
    ) {
        let signpost = TerminalSignposts.begin(name)
        let snapshot = buffer.takeDirtySnapshot(cellMode: cellMode, scrollbackMode: scrollbackMode)
        TerminalSignposts.end(name, signpost)
        deliver(snapshot)
    }
}
