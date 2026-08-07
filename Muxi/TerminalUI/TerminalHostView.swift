import SwiftUI

struct TerminalHostView: UIViewRepresentable {
    @ObservedObject var session: TerminalSession
    var theme = TerminalTheme.paper

    func makeUIView(context: Context) -> TerminalView {
        let view = TerminalView()
        view.theme = theme
        session.attach(view)
        return view
    }

    func updateUIView(_ uiView: TerminalView, context: Context) {
        uiView.theme = theme
        session.resize(cols: uiView.visibleColumns, rows: uiView.visibleRows)
    }
}
