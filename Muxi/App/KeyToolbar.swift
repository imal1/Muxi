import SwiftUI

/// The keys a phone keyboard does not have. It occupies layout — the terminal
/// gives up height for it — rather than floating over output.
///
/// One row of keys per page under a row of pills. Two rows under a
/// segmented picker cost `44×2 + 8` plus the picker, which is most of a phone's
/// remaining height once the software keyboard is up.
struct KeyToolbar: View {
    let theme: TerminalTheme
    let stickyModifiers: Bool
    let send: ([UInt8]) -> Void
    /// Starts a multi-step Runbook in this session. Tapping one here writes
    /// nothing on its own — the run bar above does that, a step at a time.
    let startRunbook: (Runbook) -> Void
    /// Leaves the terminal for the Snippets tab, which is the only way out of a
    /// row that cannot hold every saved command.
    let openSnippets: () -> Void
    /// Held here rather than in the toolbar, because a latched modifier applies
    /// to the next key from the software keyboard too.
    @Binding var control: Bool
    @Binding var alt: Bool

    @EnvironmentObject private var runbooks: RunbookStore
    @Environment(\.languageMetrics) private var metrics
    @State private var page = Page.modifiers
    /// `barSafePad` in the design: 26pt with the keyboard down, 2pt with it up.
    @State private var keyboardVisible = false
    /// The long-pressed snippet, opened for editing before it runs.
    @State private var editing: Runbook?
    @State private var draft = ""

    private static let keyHeight: CGFloat = 44
    private static let keySpacing: CGFloat = 5

    enum Page: String, CaseIterable, Identifiable {
        case modifiers
        case navigation
        case tmux
        /// The design's "swipe the toolbar to insert a snippet" is this page,
        /// reached by the paging control the other three already use. A second
        /// gesture layered on the terminal would fight the paging.
        case snippets

        var id: String { rawValue }

        /// The design's pills are set in uppercase monospace.
        var label: String {
            switch self {
            case .modifiers: return "MOD"
            case .navigation: return "NAV"
            case .tmux: return "TMUX"
            case .snippets: return "SNIP"
            }
        }

        /// The row's flex weights, summed. Keys are not uniform: `ctrl` and `alt`
        /// are wider than a bare `esc`, and a label like `d detach` wider still.
        /// The snippets row is the exception — it divides the width by however
        /// many entries it is showing, so it has no weights to sum.
        var totalWeight: CGFloat {
            switch self {
            case .modifiers: return 1 + 1 + 1.3 + 1.3 + 1 + 1 + 1
            case .navigation: return 1 + 1 + 1 + 1 + 1.5 + 1.5 + 1.5
            case .tmux: return 1.6 + 1 + 1 + 1 + 1 + 1.4 + 1.4
            case .snippets: return 1
            }
        }
    }

    /// A command name needs several times the width of `esc`, so the row holds
    /// four rather than seven.
    private static let snippetSlots = 4

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geometry in
                let gaps = Self.keySpacing * 6
                let unit = max(1, (geometry.size.width - gaps) / page.totalWeight)
                HStack(spacing: Self.keySpacing) {
                    switch page {
                    case .modifiers: modifierRow(unit: unit)
                    case .navigation: navigationRow(unit: unit)
                    case .tmux: tmuxRow(unit: unit)
                    case .snippets: snippetRow()
                    }
                }
            }
            .frame(height: Self.keyHeight)
            .padding(.horizontal, 7)
            .padding(.top, 7)
            .padding(.bottom, 3)

            pills
        }
        .padding(.bottom, keyboardVisible ? 2 : 26)
        .background(Color(theme.barGrad))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color(theme.rule))
                .frame(height: 1)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            keyboardVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardVisible = false
        }
        // The whole command, editable, at the moment it is about to run. There is
        // no placeholder syntax to fill in — the user edits the string itself.
        .alert(
            Text(verbatim: editing?.name ?? ""),
            isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })
        ) {
            TextField("Command", text: $draft)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .keyboardType(.asciiCapable)
            Button("Cancel", role: .cancel) { editing = nil }
            Button("Run") {
                editing = nil
                send(Array(draft.utf8) + [0x0d])
            }
        }
    }

    private var pills: some View {
        HStack(spacing: 5) {
            ForEach(Page.allCases) { candidate in
                let selected = candidate == page
                Button {
                    page = candidate
                } label: {
                    // MOD, NAV, TMUX, SNIP are set the same in either language.
                    Text(verbatim: candidate.label)
                        .font(Design.mono(9.5, .semibold))
                        .tracking(9.5 * 0.1)
                        .foregroundStyle(Color(selected ? theme.accent : theme.ink3))
                        .padding(.vertical, 5)
                        .padding(.horizontal, 9)
                        .background(Color(selected ? theme.accentSoft : .clear), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(.top, 6)
        .padding(.bottom, 8)
    }

    // MARK: Pages

    @ViewBuilder
    private func modifierRow(unit: CGFloat) -> some View {
        key("esc", width: unit) { emit(TerminalInputEncoder.bytes(for: .escape)) }
        key("⇥", width: unit) { emit(TerminalInputEncoder.bytes(for: .tab)) }
        modifierKey("ctrl", width: unit * 1.3, isOn: $control)
        modifierKey("alt", width: unit * 1.3, isOn: $alt)
        key("/", width: unit, fontSize: 13) { literal("/") }
        key("-", width: unit, fontSize: 13) { literal("-") }
        key("|", width: unit, fontSize: 13) { literal("|") }
    }

    @ViewBuilder
    private func navigationRow(unit: CGFloat) -> some View {
        key("←", width: unit, fontSize: 15, monospaced: false) { emit(TerminalInputEncoder.bytes(for: .left)) }
        key("↓", width: unit, fontSize: 15, monospaced: false) { emit(TerminalInputEncoder.bytes(for: .down)) }
        key("↑", width: unit, fontSize: 15, monospaced: false) { emit(TerminalInputEncoder.bytes(for: .up)) }
        key("→", width: unit, fontSize: 15, monospaced: false) { emit(TerminalInputEncoder.bytes(for: .right)) }
        key("home", width: unit * 1.5, fontSize: 11) { emit(TerminalInputEncoder.bytes(for: .home)) }
        key("end", width: unit * 1.5, fontSize: 11) { emit(TerminalInputEncoder.bytes(for: .end)) }
        key("pgdn", width: unit * 1.5, fontSize: 11) { emit(TerminalInputEncoder.bytes(for: .pageDown)) }
    }

    @ViewBuilder
    private func tmuxRow(unit: CGFloat) -> some View {
        key("^b prefix", width: unit * 1.6, fontSize: 11.5, prominent: true) { emit(prefixBytes) }
        key("c", width: unit, fontSize: 12) { tmux("c") }
        key("n", width: unit, fontSize: 12) { tmux("n") }
        key("%", width: unit, fontSize: 12) { tmux("%") }
        key("\u{22}", width: unit, fontSize: 12) { tmux("\u{22}") }
        key("[ copy", width: unit * 1.4, fontSize: 11) { tmux("[") }
        key("d detach", width: unit * 1.4, fontSize: 11) { tmux("d") }
    }

    /// Whatever fits. Past that the last slot stops being a snippet and becomes
    /// the way to the tab that holds all of them.
    @ViewBuilder
    private func snippetRow() -> some View {
        let all = runbooks.runbooks
        let overflows = all.count > Self.snippetSlots
        let shown = overflows ? Array(all.prefix(Self.snippetSlots - 1)) : all

        ForEach(shown) { entry in
            snippetKey(entry)
        }
        if overflows || all.isEmpty {
            Button(action: openSnippets) {
                Text(localized: all.isEmpty ? "Snippets" : "More")
                    .font(Design.text(metrics.caption, .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .buttonStyle(KeyButtonStyle(theme: theme, fill: theme.keyGrad, foreground: theme.ink3))
        }
    }

    /// Tapping writes the step and leaves the cursor on it: the user presses
    /// Return, so a mistaken tap costs a line rather than a command. Holding is
    /// the deliberate one, and runs what it is given.
    ///
    /// A multi-step Runbook writes nothing on a tap. It opens the run bar, which
    /// is the only thing in the app that writes a step of one.
    private func snippetKey(_ entry: Runbook) -> some View {
        Button {
            if entry.isSnippet {
                send(Array(entry.firstStep.utf8))
            } else {
                startRunbook(entry)
            }
            clearLatchedModifiers()
        } label: {
            HStack(spacing: 4) {
                Text(verbatim: entry.name)
                    .font(Design.text(metrics.caption, .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if !entry.isSnippet {
                    Text(verbatim: "\(entry.steps.count)")
                        .font(Design.mono(9, .semibold))
                        .foregroundStyle(Color(theme.accent))
                }
            }
        }
        .buttonStyle(KeyButtonStyle(theme: theme, fill: theme.keyGrad, foreground: theme.ink))
        .simultaneousGesture(
            LongPressGesture().onEnded { _ in
                // Editing before running is a single command's argument. A
                // Runbook is edited on its own screen, where all its steps are.
                guard entry.isSnippet else { return }
                draft = entry.firstStep
                editing = entry
            }
        )
    }

    private var prefixBytes: [UInt8] {
        TerminalInputEncoder.bytes(for: .control("b"))
    }

    private func tmux(_ key: String) {
        send(prefixBytes + Array(key.utf8))
    }

    /// A key that already encodes itself. A latched Alt still applies, since
    /// Escape-prefixing is what Alt means to a terminal.
    private func emit(_ bytes: [UInt8]) {
        send(alt ? [0x1b] + bytes : bytes)
    }

    /// Sticky modifiers are resolved to bytes at the moment a key is tapped,
    /// so a chord can be composed with one finger.
    private func literal(_ text: String) {
        guard let character = text.first else { return }
        if control {
            send(TerminalInputEncoder.bytes(for: .control(character)))
        } else if alt {
            send(TerminalInputEncoder.bytes(for: .meta(character)))
        } else {
            send(Array(text.utf8))
        }
        clearLatchedModifiers()
    }

    private func clearLatchedModifiers() {
        guard stickyModifiers else { return }
        control = false
        alt = false
    }

    /// Every key clears a latched modifier, not only the ones that compose with
    /// it — a latch that survived Escape would fire on something later.
    private func key(
        _ label: String,
        width: CGFloat,
        fontSize: CGFloat = 12.5,
        monospaced: Bool = true,
        prominent: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            action()
            clearLatchedModifiers()
        } label: {
            // `esc`, `⇥` and the arrows are the keys' own names and are not in the
            // catalogue, so they come back as they went in. `^b prefix` and its
            // two neighbours are sentences, and are.
            Text(localized: label)
                .font(monospaced
                    ? Design.mono(fontSize, prominent ? .semibold : .medium)
                    : Design.text(fontSize))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .buttonStyle(
            KeyButtonStyle(
                theme: theme,
                fill: prominent ? theme.accent : theme.keyGrad,
                foreground: prominent ? theme.paper : theme.ink
            )
        )
        .frame(width: width)
    }

    /// Latches on tap — and unlatches on a second tap — when sticky modifiers are
    /// on, and requires holding when they are off.
    private func modifierKey(_ label: String, width: CGFloat, isOn: Binding<Bool>) -> some View {
        let title = Text(verbatim: label)
            .font(Design.mono(12.5, .medium))

        return Group {
            if stickyModifiers {
                Button { isOn.wrappedValue.toggle() } label: { title }
                    .buttonStyle(style(on: isOn.wrappedValue))
            } else {
                title
                    .frame(maxWidth: .infinity, minHeight: Self.keyHeight)
                    .background(
                        Color(isOn.wrappedValue ? theme.accent : theme.keyGrad),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                    )
                    .foregroundStyle(Color(isOn.wrappedValue ? theme.paper : theme.ink))
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in isOn.wrappedValue = true }
                            .onEnded { _ in isOn.wrappedValue = false }
                    )
            }
        }
        .accessibilityAddTraits(isOn.wrappedValue ? [.isSelected] : [])
        .frame(width: width)
    }

    private func style(on: Bool) -> KeyButtonStyle {
        KeyButtonStyle(
            theme: theme,
            cornerRadius: 10,
            fill: on ? theme.accent : theme.keyGrad,
            foreground: on ? theme.paper : theme.ink
        )
    }
}

/// `background:var(--keyGrad)` with `transition:background .08s ease` and
/// `style-active="background:var(--keyPress)"`. Keys were filling with the terminal
/// background before, which against the bar left them all but invisible.
private struct KeyButtonStyle: ButtonStyle {
    let theme: TerminalTheme
    var cornerRadius: CGFloat = 11
    let fill: UIColor
    let foreground: UIColor

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(
                Color(configuration.isPressed ? theme.keyPress : fill),
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
            .foregroundStyle(Color(foreground))
            // `--keyEdge` and `--keyLift` are declared in the design and set to
            // `transparent` and `none`, so these keys were a flat fill with
            // nothing above or below them. A key is the one control here that is
            // meant to read as a physical object.
            .themeEdge(theme, cornerRadius: cornerRadius)
            .shadow(
                color: Color(theme.keyShadow.color),
                radius: configuration.isPressed ? 0 : theme.keyShadow.radius,
                x: theme.keyShadow.x,
                y: configuration.isPressed ? 0 : theme.keyShadow.y
            )
            .animation(.easeInOut(duration: 0.08), value: configuration.isPressed)
            // Control-C landing on the host is not something the eye can confirm
            // at 120Hz. Nothing in the app produced haptics, which is most of why
            // the keys feel like a picture of a keyboard.
            .sensoryFeedback(trigger: configuration.isPressed) { _, pressed in
                pressed ? .impact(flexibility: .rigid, intensity: 0.6) : nil
            }
    }
}
