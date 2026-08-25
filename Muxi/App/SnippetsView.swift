import SwiftUI

/// The saved commands, in their own tab. The design splits them into Pinned and
/// Runbooks, which is the same split as one step versus several.
///
/// A `List` rather than the scroll of cards the rest of the app uses, because
/// reordering is the one thing here that nothing else in the app does and the
/// system already has it. The rows keep the design's card, so what is lost is the
/// grouped card's shared border rather than the row itself.
struct SnippetsView: View {
    let theme: TerminalTheme

    @EnvironmentObject private var runbooks: RunbookStore
    @EnvironmentObject private var sessions: SessionStore
    @EnvironmentObject private var profiles: ProfileStore
    @Environment(\.languageMetrics) private var metrics
    @Environment(\.locale) private var locale
    @Environment(\.openWelcome) private var openWelcome
    @State private var edited: Runbook?
    /// The pull-back's one stage. The row reads it; the modifier writes it.
    @State private var pastPullThreshold = false
    /// The Runbook waiting for a session to run in.
    @State private var starting: Runbook?

    var body: some View {
        VStack(spacing: 0) {
            header

            if runbooks.runbooks.isEmpty {
                empty
            } else {
                list
            }
        }
        .background(Color(theme.paper))
        .sheet(item: $edited) { runbook in
            RunbookEditorView(runbook: runbook, theme: theme) { edited in
                runbooks.save(edited)
            }
        }
        // Nothing here belongs to a Host, so a run has to be told which session
        // it happens in. Sessions already open come first; with none, picking a
        // Profile opens one.
        .confirmationDialog(
            Text(verbatim: starting?.name ?? ""),
            isPresented: Binding(get: { starting != nil }, set: { if !$0 { starting = nil } }),
            titleVisibility: .visible
        ) {
            if let runbook = starting {
                if sessions.sessions.isEmpty {
                    ForEach(profiles.profiles) { profile in
                        Button(profile.title) { begin(runbook, in: sessions.start(profile)) }
                    }
                } else {
                    ForEach(sessions.sessions) { session in
                        Button(session.profile.title) { begin(runbook, in: session) }
                    }
                }
                Button("Cancel", role: .cancel) { starting = nil }
            }
        } message: {
            Text("Run step by step in")
        }
    }

    private func begin(_ runbook: Runbook, in session: TerminalSession) {
        session.startRunbook(runbook)
        sessions.present(session)
        starting = nil
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Snippets")
                    .font(Design.text(metrics.title, .semibold))
                    .tracking(-metrics.title * 0.015)
                    .foregroundStyle(Color(theme.ink))
                Text("\(runbooks.runbooks.count) saved · run in any session")
                    .font(Design.mono(12))
                    .foregroundStyle(Color(theme.ink3))
                    .padding(.top, 5)
            }

            Spacer(minLength: 0)

            // Reordering needs a mode, and the system's own control is the one a
            // user has already learnt. It is hidden while there is nothing to
            // reorder, which is also when the list is not on screen.
            if runbooks.runbooks.count > 1 {
                EditButton()
                    .font(Design.text(metrics.button2))
                    .tint(Color(theme.accent))
            }

            Button {
                edited = Runbook(name: "", steps: [""])
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(Color(theme.ink2))
                    .frame(width: 44, height: 44)
                    .background(Color(theme.keyGrad), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("New snippet")
        }
        .padding(.horizontal, 18)
        .padding(.top, 2)
        .padding(.bottom, 12)
    }

    private var empty: some View {
        VStack(spacing: 12) {
            Spacer(minLength: 0)
            DesignIcon(glyph: .snippets, size: 34, strokeWidth: 1.6, color: Color(theme.ink3))
            Text("Nothing saved yet")
                .font(Design.text(metrics.card, .semibold))
                .foregroundStyle(Color(theme.ink2))
            Text("Swipe the terminal toolbar to insert a snippet without leaving the session; long-press to edit arguments before it runs.")
                .font(Design.text(metrics.caption))
                .lineSpacing(Design.lineSpacing(size: metrics.caption, lineHeight: metrics.captionLineHeight))
                .multilineTextAlignment(.center)
                .foregroundStyle(Color(theme.ink3))
                .padding(.horizontal, 46)
            Spacer(minLength: 0)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: List

    private var list: some View {
        List {
            PullToWelcomeRow(past: pastPullThreshold, theme: theme, open: openWelcome)
                .listRowInsets(EdgeInsets(top: 0, leading: 18, bottom: 0, trailing: 18))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)

            section(title: "Pinned", entries: runbooks.snippets)
            section(title: "Runbooks", entries: runbooks.procedures)

            Text("Swipe the terminal toolbar to insert a snippet without leaving the session; long-press to edit arguments before it runs.")
                .font(Design.text(metrics.caption))
                .lineSpacing(Design.lineSpacing(size: metrics.caption, lineHeight: metrics.captionLineHeight))
                .foregroundStyle(Color(theme.ink3))
                .listRowInsets(EdgeInsets(top: 2, leading: 18, bottom: 26, trailing: 18))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 0)
        // A `List` reports its scroll geometry the same way a `ScrollView` does.
        .pullToWelcome(past: $pastPullThreshold, open: openWelcome)
    }

    @ViewBuilder
    private func section(title: String, entries: [Runbook]) -> some View {
        if !entries.isEmpty {
            Section {
                ForEach(entries) { entry in
                    // A tap gesture rather than a Button: the Runbook card holds
                    // a Run button of its own, and one Button inside another
                    // gives a tap to both.
                    row(entry)
                        .contentShape(Rectangle())
                        .onTapGesture { edited = entry }
                    .listRowInsets(EdgeInsets(top: 0, leading: 18, bottom: 10, trailing: 18))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
                .onDelete { offsets in
                    offsets.map { entries[$0] }.forEach(runbooks.delete)
                }
                .onMove { offsets, destination in
                    var order = entries
                    order.move(fromOffsets: offsets, toOffset: destination)
                    runbooks.reorder(order)
                }
            } header: {
                SectionHeader(title: title, theme: theme)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 9)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }
        }
    }

    private func row(_ entry: Runbook) -> some View {
        DesignCard(theme: theme, padding: EdgeInsets(top: 11, leading: 13, bottom: 11, trailing: 13)) {
            HStack(spacing: 11) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 7) {
                        Text(verbatim: entry.name)
                            .font(Design.text(metrics.card, .semibold))
                            .foregroundStyle(Color(theme.ink))
                            .lineLimit(1)
                        // Nothing here belongs to a Host, and the design says so on
                        // every row rather than leaving it to be inferred.
                        DesignChip(text: String(localized: "Any host", in: locale), theme: theme, style: .bordered)
                        if !entry.isSnippet {
                            DesignChip(text: String(localized: "step by step", in: locale), theme: theme)
                        }
                        Spacer(minLength: 0)
                    }

                    if entry.isSnippet {
                        Text(verbatim: entry.firstStep)
                            .font(Design.mono(11.5))
                            .foregroundStyle(Color(theme.ink2))
                            .lineLimit(1)
                            .padding(.top, 4)
                    } else {
                        steps(entry)
                        HStack(spacing: 8) {
                            // Tapping the card opens the editor too. The design
                            // draws the button anyway, because the card it sits in
                            // is a page of text and nothing about it says it is a
                            // control until something is tapped and a sheet opens.
                            Button("Edit") { edited = entry }
                                .buttonStyle(DesignButtonStyle(kind: .secondary, theme: theme, fillsWidth: false))
                                .frame(minWidth: 92)
                            Button("Run \(entry.steps.count) steps") { starting = entry }
                                .buttonStyle(DesignButtonStyle(kind: .primary, theme: theme))
                        }
                        .padding(.top, 9)
                    }
                }

                // A one-step snippet is worth running without reading, so the
                // design gives it a Run of its own and keeps the card's tap for
                // editing. A Runbook has no such circle: its steps are the thing
                // to read first, and its Run is the button under them.
                if entry.isSnippet {
                    Button {
                        starting = entry
                    } label: {
                        DesignIcon(glyph: .run, size: 12, color: Color(theme.accent))
                            .frame(width: 32, height: 32)
                            .background(Color(theme.accentSoft), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Run")
                }
            }
        }
    }

    /// The design's numbered list. The steps are shown in full rather than
    /// summarised: what a Runbook is about to do to a host is the thing to read
    /// before starting it.
    private func steps(_ entry: Runbook) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(entry.steps.enumerated()), id: \.offset) { index, step in
                HStack(spacing: 9) {
                    Text(verbatim: "\(index + 1)")
                        .font(Design.mono(9, .semibold))
                        .foregroundStyle(Color(theme.ink3))
                        .frame(width: 16, height: 16)
                    Text(verbatim: step)
                        .font(Design.mono(11.5))
                        .foregroundStyle(Color(theme.ink))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 7)
                .padding(.horizontal, 11)
            }
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(theme.sunken), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .padding(.top, 9)
    }
}

/// Name and steps, and nothing else. There is no placeholder syntax to fill in:
/// the user edits the command itself, here or at the moment it runs.
struct RunbookEditorView: View {
    let theme: TerminalTheme
    let save: (Runbook) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.languageMetrics) private var metrics
    @State private var draft: Runbook

    init(runbook: Runbook, theme: TerminalTheme, save: @escaping (Runbook) -> Void) {
        _draft = State(initialValue: runbook)
        self.theme = theme
        self.save = save
    }

    /// A step that is only whitespace would write nothing into the terminal, so
    /// it is dropped rather than saved and wondered about later.
    private var cleaned: Runbook {
        var cleaned = draft
        cleaned.name = draft.name.trimmingCharacters(in: .whitespaces)
        cleaned.steps = draft.steps
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        if cleaned.name.isEmpty { cleaned.name = cleaned.steps.first ?? "" }
        return cleaned
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    DesignCard(theme: theme, cornerRadius: 13, padding: EdgeInsets()) {
                        DesignRow(theme: theme, label: "Name") {
                            // Both placeholders are examples of what goes in the
                            // field, and what goes in these two is a command and
                            // the name of one. They stay as they are in either
                            // language, the way the steps below them do.
                            TextField("Attach tmux", text: $draft.name)
                                .font(Design.mono(14, .medium))
                                .foregroundStyle(Color(theme.ink))
                                .autocorrectionDisabled()
                        }
                    }
                    .padding(.bottom, 20)

                    SectionHeader(title: "Steps", theme: theme)
                        .padding(.bottom, 9)

                    DesignCard(theme: theme, cornerRadius: 13, padding: EdgeInsets()) {
                        ForEach(draft.steps.indices, id: \.self) { index in
                            if index > 0 { DesignHairline(theme: theme) }
                            DesignRow(theme: theme) {
                                // A command is ASCII. Without this the field
                                // takes whatever keyboard the phone is set to,
                                // and a pinyin IME rewrites `tmux attach` into
                                // characters no shell has ever run.
                                TextField("uptime", text: $draft.steps[index], axis: .vertical)
                                    .font(Design.mono(13))
                                    .foregroundStyle(Color(theme.ink))
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                                    .keyboardType(.asciiCapable)
                                if draft.steps.count > 1 {
                                    Button {
                                        draft.steps.remove(at: index)
                                    } label: {
                                        Image(systemName: "minus.circle")
                                            .foregroundStyle(Color(theme.ink3))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Remove step")
                                }
                            }
                        }
                    }
                    .padding(.bottom, 9)

                    // One model: adding a second step to a snippet is what makes
                    // it a Runbook, and it is one tap rather than a conversion.
                    Button("Add step") { draft.steps.append("") }
                        .buttonStyle(DesignButtonStyle(kind: .secondary, theme: theme))
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 26)
            }
            .background(Color(theme.paper))
            .navigationTitle(Text("Snippet"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save(cleaned)
                        dismiss()
                    }
                    .disabled(cleaned.steps.isEmpty)
                }
            }
        }
    }
}
