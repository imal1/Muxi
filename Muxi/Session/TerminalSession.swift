import Foundation

@MainActor
final class TerminalSession: ObservableObject {
    private let engine = TerminalEngine()
    private var transport: TerminalTransport?
    private weak var terminalView: TerminalView?
    private var currentWindow = TerminalWindowSize(cols: 80, rows: 24)
    @Published private(set) var status = "Disconnected"

    func attach(_ view: TerminalView) {
        terminalView = view
        view.inputSink = { [weak self] bytes in
            let signpost = TerminalSignposts.begin("TerminalSession.transportWrite")
            defer { TerminalSignposts.end("TerminalSession.transportWrite", signpost) }

            self?.transport?.write(bytes)
        }
        view.resizeSink = { [weak self] cols, rows in
            Task { @MainActor in
                self?.resize(cols: cols, rows: rows)
            }
        }
        resize(cols: view.visibleColumns, rows: view.visibleRows)
        engine.snapshot { [weak self] snapshot in
            Task { @MainActor [weak self] in
                self?.terminalView?.apply(snapshot)
            }
        }
    }

    func connect(_ profile: ConnectionProfile) async {
        status = "Connecting"
        let transport = SSHTransport()
        self.transport = transport

        Task {
            for await event in transport.events {
                await handle(event)
            }
        }

        do {
            try await transport.connect(profile, window: currentWindow)
        } catch {
            status = "Failed: \(error.localizedDescription)"
        }
    }

    func disconnect() {
        transport?.disconnect()
        transport = nil
        status = "Disconnected"
    }

    func resize(cols: Int, rows: Int) {
        let next = TerminalWindowSize(cols: max(cols, 1), rows: max(rows, 1))
        guard next != currentWindow else { return }
        currentWindow = next
        transport?.resize(next)
        engine.resize(cols: next.cols, rows: next.rows) { [weak self] snapshot in
            Task { @MainActor [weak self] in
                self?.terminalView?.apply(snapshot)
            }
        }
    }

    private func handle(_ event: TransportEvent) {
        switch event {
        case .connected:
            status = "Connected"
        case .data(let bytes):
            engine.feed(bytes) { [weak self] snapshot in
                Task { @MainActor [weak self] in
                    self?.terminalView?.apply(snapshot)
                }
            }
        case .disconnected(let error):
            status = error.map { "Disconnected: \($0.localizedDescription)" } ?? "Disconnected"
        }
    }
}
