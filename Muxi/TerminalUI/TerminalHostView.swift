import SwiftUI

struct TerminalHostView: UIViewRepresentable {
    @ObservedObject var session: TerminalSession

    func makeUIView(context: Context) -> TerminalView {
        let view = TerminalView()
        session.attach(view)
        return view
    }

    func updateUIView(_ uiView: TerminalView, context: Context) {
        session.resize(cols: uiView.visibleColumns, rows: uiView.visibleRows)
    }
}
