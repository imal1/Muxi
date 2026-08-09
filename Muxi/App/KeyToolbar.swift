import SwiftUI

/// The keys a phone keyboard does not have. It occupies layout — the terminal
/// gives up height for it — rather than floating over output.
struct KeyToolbar: View {
    let theme: TerminalTheme
    let stickyModifiers: Bool
    let send: ([UInt8]) -> Void
    /// Held here rather than in the toolbar, because a latched modifier applies
    /// to the next key from the software keyboard too.
    @Binding var control: Bool
    @Binding var alt: Bool

    @State private var page = Page.modifiers

    private static let keyHeight: CGFloat = 44

    enum Page: String, CaseIterable, Identifiable {
        case modifiers
        case navigation
        case tmux

        var id: String { rawValue }

        var label: String {
            switch self {
            case .modifiers: return "Keys"
            case .navigation: return "Move"
            case .tmux: return "tmux"
            }
        }
    }

    var body: some View {
        VStack(spacing: 6) {
            Picker("Page", selection: $page) {
                ForEach(Page.allCases) { page in
                    Text(page.label).tag(page)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 8)

            TabView(selection: $page) {
                modifierPage.tag(Page.modifiers)
                navigationPage.tag(Page.navigation)
                tmuxPage.tag(Page.tmux)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: Self.keyHeight * 2 + 8)
        }
        .padding(.vertical, 6)
        .background(Color(theme.chrome))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color(theme.chromeBorder))
                .frame(height: 1)
        }
    }

    private var modifierPage: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                key("esc") { emit(TerminalInputEncoder.bytes(for: .escape)) }
                key("tab") { emit(TerminalInputEncoder.bytes(for: .tab)) }
                modifierKey("ctrl", isOn: $control)
                modifierKey("alt", isOn: $alt)
                key("/") { literal("/") }
                key("-") { literal("-") }
            }
            HStack(spacing: 4) {
                key("|") { literal("|") }
                key("~") { literal("~") }
                key(":") { literal(":") }
                key("$") { literal("$") }
                key("*") { literal("*") }
                key("\u{22}") { literal("\u{22}") }
            }
        }
        .padding(.horizontal, 8)
    }

    private var navigationPage: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                key("←") { emit(TerminalInputEncoder.bytes(for: .left)) }
                key("↓") { emit(TerminalInputEncoder.bytes(for: .down)) }
                key("↑") { emit(TerminalInputEncoder.bytes(for: .up)) }
                key("→") { emit(TerminalInputEncoder.bytes(for: .right)) }
            }
            HStack(spacing: 4) {
                key("home") { emit(TerminalInputEncoder.bytes(for: .home)) }
                key("end") { emit(TerminalInputEncoder.bytes(for: .end)) }
                key("pgup") { emit(TerminalInputEncoder.bytes(for: .pageUp)) }
                key("pgdn") { emit(TerminalInputEncoder.bytes(for: .pageDown)) }
            }
        }
        .padding(.horizontal, 8)
    }

    private var tmuxPage: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                key("prefix", prominent: true) { emit(prefixBytes) }
                key("new") { tmux("c") }
                key("next") { tmux("n") }
                key("prev") { tmux("p") }
            }
            HStack(spacing: 4) {
                key("split |") { tmux("%") }
                key("split —") { tmux("\u{22}") }
                key("copy") { tmux("[") }
                key("detach") { tmux("d") }
            }
        }
        .padding(.horizontal, 8)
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
    private func key(_ label: String, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button {
            action()
            clearLatchedModifiers()
        } label: {
            Text(label)
                .font(.system(size: 14, weight: prominent ? .semibold : .regular, design: .monospaced))
                .frame(maxWidth: .infinity, minHeight: KeyToolbar.keyHeight)
                .background(
                    Color(prominent ? theme.accent : theme.background),
                    in: RoundedRectangle(cornerRadius: 8)
                )
                .foregroundStyle(Color(prominent ? theme.background : theme.foreground))
        }
        .buttonStyle(.plain)
    }

    /// Latches on tap — and unlatches on a second tap — when sticky modifiers are
    /// on, and requires holding when they are off.
    private func modifierKey(_ label: String, isOn: Binding<Bool>) -> some View {
        let face = Text(label)
            .font(.system(size: 14, weight: .semibold, design: .monospaced))
            .frame(maxWidth: .infinity, minHeight: KeyToolbar.keyHeight)
            .background(
                Color(isOn.wrappedValue ? theme.accent : theme.background),
                in: RoundedRectangle(cornerRadius: 8)
            )
            .foregroundStyle(Color(isOn.wrappedValue ? theme.background : theme.foreground))
            .contentShape(Rectangle())
            .accessibilityAddTraits(isOn.wrappedValue ? [.isSelected] : [])

        return Group {
            if stickyModifiers {
                Button {
                    isOn.wrappedValue.toggle()
                } label: {
                    face
                }
                .buttonStyle(.plain)
            } else {
                face.gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in isOn.wrappedValue = true }
                        .onEnded { _ in isOn.wrappedValue = false }
                )
            }
        }
    }
}
