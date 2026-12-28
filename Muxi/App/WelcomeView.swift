import SwiftUI

/// The app's front door: the layer the three lists sit inside, rather than a
/// fourth peer beside them.
///
/// It draws no tab bar, because it is not a tab, and it is covered over
/// `RootTabView` rather than pushed or presented — the same shape `LockScreenView`
/// uses. Settings lives here because a whole-app preference belongs to no single
/// list. See `docs/adr/0007-a-front-door-above-the-tab-bar.md`.
struct WelcomeView: View {
    let theme: TerminalTheme
    @Binding var tab: AppTab
    @Binding var showSettings: Bool
    @Binding var editedProfile: ConnectionProfile?
    /// Going in dismisses the layer; the pull-down on any list brings it back.
    let enter: () -> Void

    @Environment(ProfileStore.self) private var profiles
    @Environment(SessionStore.self) private var sessions
    @Environment(RunbookStore.self) private var runbooks
    @Environment(\.languageMetrics) private var metrics
    @Namespace private var glassNamespace
    @State private var moreOpen = false

    /// The terminal's own green, blue and magenta. Colour lands only on the three
    /// icons and the status dots; everything else stays ink.
    private var green: Color { Color(theme.palette[2]) }
    private var blue: Color { Color(theme.palette[4]) }
    private var magenta: Color { Color(theme.palette[5]) }
    private var dim: Color { Color(theme.palette[8]) }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView {
                VStack(spacing: 11) {
                    banner
                    sessionsCard
                    HStack(spacing: 11) {
                        card(
                            title: "Snippets",
                            meta: Text("\(runbooks.snippets.count) snippets · \(runbooks.procedures.count) runbooks"),
                            glyph: .snippets,
                            tint: magenta
                        ) { go(.snippets) }
                        card(
                            title: "Files",
                            meta: Text("Browse and transfer over SFTP"),
                            glyph: .files,
                            tint: blue
                        ) { go(.files) }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                // The floating control is paid for here: at rest it covers
                // padding rather than a card.
                .padding(.bottom, 96)
            }

            if moreOpen {
                // Anywhere else is a way out of the expanded layer.
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { moreOpen = false }
            }

            more
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(theme.paper))
    }

    private func go(_ destination: AppTab) {
        tab = destination
        enter()
    }

    // MARK: The banner

    /// `muxi status`, run against the app itself. On the terminal's own background
    /// and in its own type, because that is what it is pretending to be.
    private var banner: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 9) {
                Text(verbatim: "❯")
                    .font(Design.mono(13, .semibold))
                    .foregroundStyle(green)
                Text(verbatim: "muxi status")
                    .font(Design.mono(12, .medium))
                    .foregroundStyle(dim)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: "MUXI")
                    .font(Design.mono(10, .semibold))
                    .tracking(10 * 0.24)
                    .foregroundStyle(dim.opacity(0.7))
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Welcome back")
                    .font(Design.text(greeting, .bold))
                    .tracking(-greeting * 0.03)
                    .foregroundStyle(Color(theme.ink))
                // Measured on a device rather than derived. The design's
                // `align-items:flex-end` puts the caret's bottom a Latin
                // descender lower than the Chinese glyphs end, which reads as
                // sunk; the baseline alone reads as floating. The
                // glyphs themselves stop 3.4pt under the baseline, and the
                // caret settles 1.5pt above where they do.
                BlinkingCaret(theme: theme, width: 9, height: 26, color: green)
                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 1.9 }
            }

            VStack(alignment: .leading, spacing: 6) {
                statusLine(liveSessions, colour: green)
                statusLine(hostCount, colour: blue)
            }
        }
        .padding(EdgeInsets(top: 20, leading: 20, bottom: 18, trailing: 20))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(theme.termbg), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    /// `font:700 34px/1.05` — its own size, not the lists' `--fsTitle`, even now
    /// that the two happen to agree.
    private let greeting: CGFloat = 34

    private func statusLine(_ text: Text, colour: Color) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(colour)
                .frame(width: 6, height: 6)
            text
                .font(Design.mono(12))
                .foregroundStyle(colour)
        }
    }

    /// The design's third figure — "1 waiting on you" — has no source in the app.
    /// ADR-0007 records what deciding on one would take.
    private var liveSessions: Text {
        switch sessions.sessions.count {
        case 0: return Text("Nothing running")
        case 1: return Text("1 session alive")
        case let count: return Text("\(count) sessions alive")
        }
    }

    private var hostCount: Text {
        switch profiles.profiles.count {
        case 0: return Text("No hosts yet")
        case 1: return Text("1 host")
        case let count: return Text("\(count) hosts")
        }
    }

    // MARK: The three cards

    /// The full-width one, on a wash of the accent: this is the way in the app is
    /// organised around, and the other two are a pair beside each other.
    private var sessionsCard: some View {
        Button {
            go(.sessions)
        } label: {
            HStack(spacing: 13) {
                icon(.sessions, tint: Color(theme.accent))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Sessions")
                        .font(Design.text(18, .semibold))
                        .tracking(-18 * 0.015)
                        .foregroundStyle(Color(theme.ink))
                    Text("\(sessions.sessions.count) active · \(profiles.profiles.count) hosts")
                        .font(Design.mono(11.5))
                        .foregroundStyle(Color(theme.ink3))
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: "›")
                    .font(.system(size: 17))
                    .foregroundStyle(Color(theme.ink3))
            }
            .padding(EdgeInsets(top: 16, leading: 18, bottom: 16, trailing: 18))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Color(theme.accentSoft),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("welcome.sessions")
    }

    private func card(
        title: String,
        meta: Text,
        glyph: DesignIcon.Glyph,
        tint: Color,
        open: @escaping () -> Void
    ) -> some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 14) {
                icon(glyph, tint: tint)
                Spacer(minLength: 0)
                Text(localized: title)
                    .font(Design.text(16, .semibold))
                    .tracking(-16 * 0.012)
                    .foregroundStyle(Color(theme.ink))
                meta
                    .font(Design.mono(11.5))
                    .foregroundStyle(Color(theme.ink3))
                    .lineLimit(1)
            }
            .padding(EdgeInsets(top: 16, leading: 16, bottom: 15, trailing: 16))
            .frame(maxWidth: .infinity, minHeight: 132, alignment: .leading)
            .background(
                Color(theme.surface),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("welcome.\(title.lowercased())")
    }

    private func icon(_ glyph: DesignIcon.Glyph, tint: Color) -> some View {
        DesignIcon(glyph: glyph, size: 21, strokeWidth: 1.9, color: tint)
            .frame(width: 38, height: 38)
            .background(
                tint.opacity(0.16),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
    }

    // MARK: The bottom-right control

    /// Two actions, not one: a single destination behind two taps does not earn a
    /// layer. Settings is the whole app's, and `+` is the one thing the front door
    /// otherwise cannot reach — `+` lives in the Sessions header.
    private var more: some View {
        GlassEffectContainer(spacing: 10) {
            VStack(spacing: 10) {
                if moreOpen {
                    circle(size: 52, id: "settings", label: "Settings", action: {
                        moreOpen = false
                        showSettings = true
                    }) {
                        Image(systemName: "gearshape")
                            .font(.system(size: 52 * 0.36, weight: .medium))
                    }
                    circle(size: 52, id: "newHost", label: "New host", action: {
                        moreOpen = false
                        editedProfile = ConnectionProfile(host: "", port: 22, username: "", password: "")
                    }) {
                        Image(systemName: "plus")
                            .font(.system(size: 52 * 0.36, weight: .medium))
                    }
                }
                circle(size: 52, id: "more", label: "More", action: { moreOpen.toggle() }) {
                    // The design's own character, blown up, rather than SF Symbols'
                    // `ellipsis`: the symbol's dots are small and sit on the
                    // baseline, and this control is a glyph the design chose. 24pt
                    // puts the three dots on the design's own 17pt span.
                    Text(verbatim: "\u{22EF}")
                        .font(.system(size: 24, weight: .semibold))
                }
            }
        }
        .padding(.trailing, 20)
        .padding(.bottom, 22)
        .animation(.spring(response: 0.28, dampingFraction: 0.82), value: moreOpen)
    }

    private func circle(
        size: CGFloat,
        id: String,
        label: String,
        action: @escaping () -> Void,
        @ViewBuilder icon: () -> some View
    ) -> some View {
        Button(action: action) {
            icon()
                .foregroundStyle(Color(moreOpen ? theme.ink : theme.ink2))
                .frame(width: size, height: size)
                // The material draws its own highlight, shadow and illumination;
                // nothing here draws a rim of its own (ADR-0006).
                .glassEffect(.regular.interactive(), in: .circle)
                .glassEffectID(id, in: glassNamespace)
                // Without this the button is only as tappable as the glyph it
                // draws — three dots a few points wide, on a 58pt target.
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(localized: label))
        .accessibilityIdentifier("welcome.\(label.lowercased())")
    }
}
