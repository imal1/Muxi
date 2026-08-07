import Foundation

@MainActor
final class TerminalSession: ObservableObject {
    private let engine = TerminalEngine()
    private let makeTransport: () -> TerminalTransport
    private var transport: TerminalTransport?
    private weak var terminalView: TerminalView?
    private var currentWindow = TerminalWindowSize(cols: 80, rows: 24)
    private let resizeDebounce: Duration
    private var pendingResize: Task<Void, Never>?
    @Published private(set) var status = "Disconnected"
    @Published private(set) var stages: [String] = []

    /// A transport is built per connection rather than held, because a transport
    /// that has been disconnected cannot be reused.
    init(
        makeTransport: @escaping () -> TerminalTransport = { SSHTransport() },
        resizeDebounce: Duration = .milliseconds(120)
    ) {
        self.makeTransport = makeTransport
        self.resizeDebounce = resizeDebounce
    }

    func attach(_ view: TerminalView) {
        terminalView = view
        view.inputSink = { [weak self] bytes in
            self?.write(bytes)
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
        stages = []
        let transport = makeTransport()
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

    func write(_ bytes: [UInt8]) {
        let signpost = TerminalSignposts.begin("TerminalSession.transportWrite")
        defer { TerminalSignposts.end("TerminalSession.transportWrite", signpost) }

        transport?.write(bytes)
    }

    func disconnect() {
        pendingResize?.cancel()
        pendingResize = nil
        transport?.disconnect()
        transport = nil
        status = "Disconnected"
    }

    /// The buffer resizes at once so the screen is never stale, while the message
    /// to the host is debounced — the keyboard appearing, or a drag through font
    /// sizes, otherwise makes full-screen remote programs redraw on every step.
    func resize(cols: Int, rows: Int) {
        let next = TerminalWindowSize(cols: max(cols, 1), rows: max(rows, 1))
        guard next != currentWindow else { return }
        currentWindow = next
        pendingResize?.cancel()
        pendingResize = Task { [weak self, resizeDebounce] in
            try? await Task.sleep(for: resizeDebounce)
            guard !Task.isCancelled, let self else { return }
            self.transport?.resize(self.currentWindow)
        }
        engine.resize(cols: next.cols, rows: next.rows) { [weak self] snapshot in
            Task { @MainActor [weak self] in
                self?.terminalView?.apply(snapshot)
            }
        }
    }

    private func handle(_ event: TransportEvent) {
        switch event {
        case .stage(let name):
            stages.append(name)
            status = name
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
