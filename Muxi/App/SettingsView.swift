import SwiftUI

/// Grouped the way a user would guess, and full-screen rather than a sheet — the
/// design reaches it with a back control to 会话, not a card that slides up.
///
/// Rows the app cannot honour are shown and disabled rather than omitted. An absent
/// row says the app has no opinion; a disabled one with its value showing says what
/// the app does and why it cannot be changed yet.
struct SettingsView: View {
    let theme: TerminalTheme

    @Environment(\.languageMetrics) private var metrics
    @AppStorage(SettingsKey.language) private var language = SettingsDefault.language
    @AppStorage(SettingsKey.theme) private var themeChoice = SettingsDefault.theme
    @AppStorage(SettingsKey.scrollbackRows) private var scrollbackRows = SettingsDefault.scrollbackRows
    @AppStorage(SettingsKey.fontFace) private var fontFace = SettingsDefault.fontFace
    @AppStorage(SettingsKey.fontSize) private var fontSize = SettingsDefault.fontSize
    @AppStorage(SettingsKey.stickyModifiers) private var stickyModifiers = SettingsDefault.stickyModifiers
    @AppStorage(SettingsKey.optionAsMeta) private var optionAsMeta = SettingsDefault.optionAsMeta
    @AppStorage(SettingsKey.appLock) private var appLock = SettingsDefault.appLock
    @AppStorage(SettingsKey.keyPresence) private var keyPresence = SettingsDefault.keyPresence
    @AppStorage(SettingsKey.launch) private var launch = SettingsDefault.launch
    @State private var securityError: String?

    /// Read once a screen rather than held: the keys screen is where they are
    /// managed, and this row only counts them.
    private var keys: [SSHKey] { SSHKeyStore.shared.keys }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Language is the design's first group: a user who cannot
                    // read the current one should not have to scroll for it.
                    SectionHeader(title: "Language", theme: theme)
                        .padding(.top, 2)
                        .padding(.bottom, 9)
                    DesignSegmentedControl(
                        theme: theme,
                        selection: $language,
                        options: AppLanguage.allCases.map { ($0, $0.label) }
                    )
                    Text("Switching re-words every screen and retunes the type — English runs a larger body size, looser leading and roomier controls.")
                        .font(Design.text(metrics.caption))
                        .lineSpacing(Design.lineSpacing(size: metrics.caption, lineHeight: metrics.captionLineHeight))
                        .foregroundStyle(Color(theme.ink3))
                        .padding(.top, 9)
                        .padding(.bottom, 20)

                    SectionHeader(title: "Launch", theme: theme)
                        .padding(.bottom, 9)
                    DesignSegmentedControl(
                        theme: theme,
                        selection: $launch,
                        options: LaunchDestination.allCases.map { ($0, $0.label) }
                    )
                    Text("Welcome: a cold start lands on the front door, where the live sessions and the hosts are visible at a glance. Sessions: skip it and land in the list — the front door is still one pull-down away.")
                        .font(Design.text(metrics.caption))
                        .lineSpacing(Design.lineSpacing(size: metrics.caption, lineHeight: metrics.captionLineHeight))
                        .foregroundStyle(Color(theme.ink3))
                        .padding(.top, 9)
                        .padding(.bottom, 20)

                    SectionHeader(title: "Appearance", theme: theme)
                        .padding(.bottom, 9)
                    DesignSegmentedControl(
                        theme: theme,
                        selection: $themeChoice,
                        options: AppTheme.allCases.map { ($0, $0.label) }
                    )
                    .padding(.bottom, 9)
                    appearance
                        .padding(.bottom, 20)

                    SectionHeader(title: "Security", theme: theme)
                        .padding(.bottom, 9)
                    security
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
        // A tab's root: the bar carries the title, and has nothing behind it to
        // offer a back control to.
        .navigationTitle(String(localized: "Settings", in: language.locale))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var appearance: some View {
        card {
            NavigationLink(value: SettingsRoute.font) {
                // A typeface's name is its own, in either language.
                valueRow("Terminal font", value: Text(verbatim: fontFace.label), leadsOn: true)
            }
            .buttonStyle(.plain)
            DesignHairline(theme: theme)
            NavigationLink(value: SettingsRoute.font) {
                valueRow("Size", value: Text("\(Int(fontSize)) pt"), leadsOn: true)
            }
            .buttonStyle(.plain)
            DesignHairline(theme: theme)
            // One palette ships. There is nothing to switch to, so the row shows
            // what is in use and does not pretend to be a choice.
            valueRow("Colour scheme", value: Text("Paper"), leadsOn: true).disabledRow()
        }
    }

    private var security: some View {
        card {
            NavigationLink(value: SettingsRoute.keys) {
                // The singular is its own key: English needs "1 key" where
                // Chinese does not care.
                valueRow(
                    "Keys and credentials",
                    value: keys.count == 1 ? Text("1 key") : Text("\(keys.count) keys"),
                    leadsOn: true
                )
            }
            .buttonStyle(.plain)
            DesignHairline(theme: theme)
            toggleRow(
                "Require Face ID to open",
                subtitle: "The passcode stands in where there is no biometry",
                isOn: $appLock
            )
            DesignHairline(theme: theme)
            // The one that is a boundary rather than a curtain: with it on, the
            // Keychain will not hand the private half to anything — including this
            // app — until the user is there.
            toggleRow(
                "Unlock stored keys with Face ID",
                subtitle: "Asked for once per connection, when the key is read",
                isOn: Binding(get: { keyPresence }, set: { applyKeyPresence($0) })
            )
        }
        .alert(
            "The stored keys were left as they were",
            isPresented: Binding(get: { securityError != nil }, set: { if !$0 { securityError = nil } })
        ) {
            Button("OK", role: .cancel) { securityError = nil }
        } message: {
            Text(verbatim: securityError ?? "")
        }
    }

    /// Rewrites the Keychain items before the switch moves, so the switch shows
    /// what the Keychain actually holds rather than what was asked for.
    private func applyKeyPresence(_ required: Bool) {
        do {
            try SSHKeyStore.shared.applyPresenceRequirement(required)
            keyPresence = required
        } catch {
            securityError = error.localizedDescription
        }
    }

    private var terminal: some View {
        card {
            // The terminal draws with CoreGraphics into a UIView and nothing else;
            // there is no alternative renderer to pick.
            valueRow("Renderer", value: Text(verbatim: "CoreGraphics"), leadsOn: true).disabledRow()
            DesignHairline(theme: theme)
            Menu {
                ForEach(SettingsDefault.scrollbackChoices, id: \.self) { rows in
                    Button("\(rows) lines") { scrollbackRows = rows }
                }
            } label: {
                valueRow("Scrollback", value: Text("\(scrollbackRows) lines"), leadsOn: true)
            }
            .buttonStyle(.plain)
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
            valueRow("Toolbar layout", value: Text("\(KeyToolbar.Page.allCases.count) pages"), leadsOn: true)
                .disabledRow()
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
            valueRow("Default command", value: Text("none"), leadsOn: true).disabledRow()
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

    /// The value arrives as a `Text` rather than a `String` so each caller decides
    /// whether it is a catalogue key, a number to be formatted for the locale, or a
    /// name — a typeface's, a renderer's — that is the same in either language.
    private func valueRow(_ title: LocalizedStringKey, value: Text, leadsOn: Bool) -> some View {
        DesignRow(theme: theme, minHeight: 50, spacing: 10) {
            Text(title)
                .font(Design.text(metrics.label))
                .foregroundStyle(Color(theme.ink))
            Spacer(minLength: 0)
            value
                .font(Design.mono(metrics.segment))
                .foregroundStyle(Color(theme.ink3))
            if leadsOn {
                Text(verbatim: "›")
                    .font(Design.text(15))
                    .foregroundStyle(Color(theme.ink3))
            }
        }
        // The row is a button or a menu wherever it is used, and most of its width
        // is the gap the spacer leaves. Without this a tap has to find drawn text.
        .contentShape(Rectangle())
    }

    private func toggleRow(_ title: LocalizedStringKey, subtitle: LocalizedStringKey?, isOn: Binding<Bool>) -> some View {
        DesignRow(theme: theme, minHeight: 50, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Design.text(metrics.label))
                    .foregroundStyle(Color(theme.ink))
                if let subtitle {
                    Text(subtitle)
                        .font(Design.text(metrics.sub))
                        .lineSpacing(Design.lineSpacing(size: metrics.sub, lineHeight: 1.4))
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
