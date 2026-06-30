import Foundation

final class TerminalEngine: @unchecked Sendable {
    private let queue = DispatchQueue(label: "dev.imali.Muxi.engine", qos: .userInteractive)
    private let parser = VTParser()
    private let buffer = TerminalBuffer()
    private var renderScheduled = false

    func resize(cols: Int, rows: Int, deliver: @escaping @Sendable (TerminalSnapshot) -> Void) {
        queue.async { [weak self] in
            guard let self else { return }
            self.buffer.resize(cols: cols, rows: rows)
            deliver(self.buffer.takeDirtySnapshot())
        }
    }

    func feed(_ bytes: [UInt8], deliver: @escaping @Sendable (TerminalSnapshot) -> Void) {
        queue.async { [weak self] in
            guard let self else { return }
            self.parser.parse(bytes, into: self.buffer)
            self.requestRender(immediate: bytes.count < 256, deliver: deliver)
        }
    }

    func snapshot(deliver: @escaping @Sendable (TerminalSnapshot) -> Void) {
        queue.async { [weak self] in
            guard let self else { return }
            deliver(self.buffer.takeDirtySnapshot())
        }
    }

    private func requestRender(immediate: Bool, deliver: @escaping @Sendable (TerminalSnapshot) -> Void) {
        if immediate {
            renderScheduled = false
            deliver(buffer.takeDirtySnapshot())
            return
        }

        guard !renderScheduled else { return }
        renderScheduled = true
        queue.asyncAfter(deadline: .now() + .milliseconds(4)) { [weak self] in
            guard let self else { return }
            self.renderScheduled = false
            deliver(self.buffer.takeDirtySnapshot())
        }
    }
}
