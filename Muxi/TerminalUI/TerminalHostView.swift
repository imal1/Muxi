import SwiftUI

struct TerminalHostView: UIViewRepresentable {
    @ObservedObject var session: TerminalSession
    var theme = TerminalTheme.paper
    var fontFace = TerminalFontFace.system
    var fontSize = 14.0
    var optionAsMeta = true
    @Binding var control: Bool
    @Binding var alt: Bool

    func makeUIView(context: Context) -> TerminalView {
        let view = TerminalView()
        apply(settings: view)
        session.attach(view)
        return view
    }

    func updateUIView(_ uiView: TerminalView, context: Context) {
        apply(settings: uiView)
        session.resize(cols: uiView.visibleColumns, rows: uiView.visibleRows)
    }

    static func dismantleUIView(_ uiView: TerminalView, coordinator: ()) {
        uiView.inputSink = nil
        uiView.resizeSink = nil
        uiView.titleSink = nil
        uiView.modifiersConsumed = nil
    }

    private func apply(settings view: TerminalView) {
        view.theme = theme
        view.fontFace = fontFace
        view.fontSize = fontSize
        view.optionAsMeta = optionAsMeta
        view.latchedControl = control
        view.latchedAlt = alt
        view.modifiersConsumed = {
            control = false
            alt = false
        }
    }
}
