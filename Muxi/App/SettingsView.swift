import SwiftUI

/// Grouped the way a user would guess, and full-screen rather than a sheet — the
/// design reaches it with a back control to 会话, not a card that slides up.
///
/// Rows the app cannot honour are shown and disabled rather than omitted. An absent
/// row says the app has no opinion; a disabled one with its value showing says what
/// the app does and why it cannot be changed yet.
struct SettingsView: View {
    let theme: TerminalTheme

    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKey.theme) private var themeChoice = SettingsDefault.theme
    @AppStorage(SettingsKey.scrollbackRows) private var scrollbackRows = SettingsDefault.scrollbackRows
    @AppStorage(SettingsKey.fontFace) private var fontFace = SettingsDefault.fontFace
    @AppStorage(SettingsKey.fontSize) private var fontSize = SettingsDefault.fontSize
    @AppStorage(SettingsKey.stickyModifiers) private var stickyModifiers = SettingsDefault.stickyModifiers
    @AppStorage(SettingsKey.optionAsMeta) private var optionAsMeta = SettingsDefault.optionAsMeta

    @State private var showingFonts = false

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Settings", backTitle: "Sessions", theme: theme, back: { dismiss() })

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    SectionHeader(title: "Appearance", theme: theme)
                        .padding(.top, 2)
                        .padding(.bottom, 9)
                    DesignSegmentedControl(
                        theme: theme,
                        selection: $themeChoice,
                        options: AppTheme.allCases.map { ($0, $0.label) }
                    )
                    .padding(.bottom, 9)
                    appearance
                        .padding(.bottom, 20)

                    SectionHeader(title: "Terminal", theme: theme)
                        .padding(.bottom, 9)
                    terminal
                        .padding(.bottom, 20)

                    SectionHeader(title: "Keyboard", theme: theme)
                        .padding(.bottom, 9)
                    keyboard
                        .padding(.bottom, 20)

                    SectionHeader(title: "AI", theme: theme)
                        .padding(.bottom, 9)
                    ai
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 26)
            }
        }
        .background(Color(theme.paper))
        .fullScreenCover(isPresented: $showingFonts) {
            FontSettingsView(theme: theme)
        }
    }

    private var appearance: some View {
        card {
            Button { showingFonts = true } label: {
                valueRow("Terminal font", value: fontFace.label, leadsOn: true)
            }
            .buttonStyle(.plain)
            DesignHairline(theme: theme)
            Button { showingFonts = true } label: {
                valueRow("Size", value: "\(Int(fontSize)) pt", leadsOn: true)
            }
            .buttonStyle(.plain)
            DesignHairline(theme: theme)
            // One palette ships. There is nothing to switch to, so the row shows
            // what is in use and does not pretend to be a choice.
            valueRow("Colour scheme", value: "Paper", leadsOn: true).disabledRow()
        }
    }

    private var terminal: some View {
        card {
            // The terminal draws with CoreGraphics into a UIView and nothing else;
            // there is no alternative renderer to pick.
            valueRow("Renderer", value: "CoreGraphics", leadsOn: true).disabledRow()
            DesignHairline(theme: theme)
            Menu {
                ForEach(SettingsDefault.scrollbackChoices, id: \.self) { rows in
                    Button("\(rows) lines") { scrollbackRows = rows }
                }
            } label: {
                valueRow("Scrollback", value: "\(scrollbackRows) lines", leadsOn: true)
            }
            DesignHairline(theme: theme)
            // Unconfirmed characters are Mosh's local echo. No Mosh, nothing to
            // grey out (ADR-0002).
            toggleRow(
                "Show unconfirmed characters",
                subtitle: "Mosh's local prediction, greyed until the server confirms",
                isOn: .constant(true)
            )
            .disabledRow()
        }
    }

    private var keyboard: some View {
        card {
            // The three pages are fixed in KeyToolbar; nothing edits them.
            valueRow("Toolbar layout", value: "3 pages", leadsOn: true).disabledRow()
            DesignHairline(theme: theme)
            toggleRow(
                "Sticky modifiers",
                subtitle: "Off means Control and Alt must be held rather than tapped",
                isOn: $stickyModifiers
            )
            DesignHairline(theme: theme)
            toggleRow("Option as Meta", subtitle: nil, isOn: $optionAsMeta)
        }
    }

    private var ai: some View {
        card {
            // The drawer types whatever is in the field into the shell. There is no
            // command it launches on its own, so there is none to configure.
            valueRow("Default command", value: "none", leadsOn: true).disabledRow()
            DesignHairline(theme: theme)
            // Nothing parses the byte stream, by design: what the remote tool
            // writes reaches the terminal untouched.
            toggleRow(
                "Recognise diffs and tool calls",
                subtitle: "Would render them as cards without changing the byte stream",
                isOn: .constant(false)
            )
            .disabledRow()
        }
    }

    // MARK: Shapes

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        DesignCard(theme: theme, cornerRadius: 13, padding: EdgeInsets()) {
            VStack(spacing: 0) { content() }
        }
    }

    private func valueRow(_ title: String, value: String, leadsOn: Bool) -> some View {
        DesignRow(theme: theme, minHeight: 50, spacing: 10) {
            Text(title)
                .font(Design.text(13.5))
                .foregroundStyle(Color(theme.ink))
            Spacer(minLength: 0)
            Text(value)
                .font(Design.mono(12.5))
                .foregroundStyle(Color(theme.ink3))
            if leadsOn {
                Text("›")
                    .font(Design.text(15))
                    .foregroundStyle(Color(theme.ink3))
            }
        }
        // The row is a button or a menu wherever it is used, and most of its width
        // is the gap the spacer leaves. Without this a tap has to find drawn text.
        .contentShape(Rectangle())
    }

    private func toggleRow(_ title: String, subtitle: String?, isOn: Binding<Bool>) -> some View {
        DesignRow(theme: theme, minHeight: 50, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Design.text(13.5))
                    .foregroundStyle(Color(theme.ink))
                if let subtitle {
                    Text(subtitle)
                        .font(Design.text(11))
                        .lineSpacing(Design.lineSpacing(size: 11, lineHeight: 1.4))
                        .foregroundStyle(Color(theme.ink3))
                }
            }
            Spacer(minLength: 0)
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(Color(theme.accent))
        }
    }
}

private extension View {
    /// Present but not operable, and visibly so.
    func disabledRow() -> some View {
        disabled(true).opacity(0.5)
    }
}
