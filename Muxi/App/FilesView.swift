import SwiftUI
import UniformTypeIdentifiers

/// Where a directory listing came from. The path is empty until the host has said
/// what its home directory is, because `~` is the shell's and SFTP has no shell.
struct FileLocation: Hashable {
    var profile: UUID
    var path: String = ""
}

/// The Files tab: hosts, then directories, then a file to pull down.
///
/// The levels are a `NavigationStack` rather than one view swapping its contents,
/// which is what keeps the scroll position of a directory being returned to — a
/// pushed level leaves its parent alive, offset and all.
struct FilesView: View {
    let theme: TerminalTheme

    @EnvironmentObject private var profiles: ProfileStore
    @EnvironmentObject private var files: FilesStore
    @EnvironmentObject private var sessions: SessionStore
    @Environment(\.languageMetrics) private var metrics
    @Environment(\.openWelcome) private var openWelcome
    @State private var path: [FileLocation] = []
    /// The pull-back's one stage. The row reads it; the modifier writes it.
    @State private var pastPullThreshold = false

    private func isRunning(_ profile: ConnectionProfile) -> Bool {
        sessions.sessions.contains { $0.profile.id == profile.id && $0.state == .connected }
    }

    var body: some View {
        NavigationStack(path: $path) {
            root
                .navigationDestination(for: FileLocation.self) { location in
                    if let profile = profiles.profiles.first(where: { $0.id == location.profile }) {
                        FileListView(profile: profile, location: location, theme: theme, path: $path)
                    }
                }
        }
    }

    private var root: some View {
        VStack(spacing: 0) {
            // The design's own header rather than the pushed screens' bar: this is
            // a tab root, and the other roots wear a 27pt title.
            VStack(alignment: .leading, spacing: 0) {
                Text("Files")
                    .font(Design.text(metrics.title, .semibold))
                    .tracking(-metrics.title * 0.015)
                    .foregroundStyle(Color(theme.ink))
                hostCount
                    .font(Design.mono(12))
                    .foregroundStyle(Color(theme.ink3))
                    .padding(.top, 5)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 12)

            if profiles.profiles.isEmpty {
                empty
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        PullToWelcomeRow(past: pastPullThreshold, theme: theme, open: openWelcome)

                        DesignCard(theme: theme, cornerRadius: 13, padding: EdgeInsets()) {
                            ForEach(Array(profiles.profiles.enumerated()), id: \.element.id) { index, profile in
                                if index > 0 { DesignHairline(theme: theme) }
                                Button {
                                    path.append(FileLocation(profile: profile.id))
                                } label: {
                                    ProfileRow(profile: profile, theme: theme, isRunning: isRunning(profile))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.bottom, 14)

                        Text("Transfers keep running while you are in another tab, and resume from where they stopped after a drop; long-press any file to open its directory in the terminal.")
                            .font(Design.text(metrics.caption))
                            .lineSpacing(Design.lineSpacing(size: metrics.caption, lineHeight: metrics.captionLineHeight))
                            .foregroundStyle(Color(theme.ink3))
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 26)
                }
                .pullToWelcome(past: $pastPullThreshold, open: openWelcome)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(theme.paper))
    }

    /// The singular is its own key: English needs "1 host" where Chinese does not
    /// care, and the count is not always a number the sentence can carry.
    private var hostCount: Text {
        let count = profiles.profiles.count
        return count == 1 ? Text("1 host · sftp") : Text("\(count) hosts · sftp")
    }

    private var empty: some View {
        VStack(spacing: 12) {
            Spacer(minLength: 0)
            DesignIcon(glyph: .files, size: 34, strokeWidth: 1.6, color: Color(theme.ink3))
            Text("No hosts yet")
                .font(Design.text(metrics.card, .semibold))
                .foregroundStyle(Color(theme.ink2))
            Text("Add a Profile in Sessions, and its files are here over SFTP.")
                .font(Design.text(metrics.caption))
                .multilineTextAlignment(.center)
                .foregroundStyle(Color(theme.ink3))
                .padding(.horizontal, 46)
            Spacer(minLength: 0)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// One directory. Connects on appearance, lists, and says why when it cannot —
/// an empty card would read as an empty directory, which is a different fact.
struct FileListView: View {
    let profile: ConnectionProfile
    let location: FileLocation
    let theme: TerminalTheme
    @Binding var path: [FileLocation]

    @EnvironmentObject private var files: FilesStore
    @EnvironmentObject private var sessions: SessionStore
    @Environment(\.languageMetrics) private var metrics

    @State private var directory = ""
    @State private var entries: [SFTPEntry] = []
    @State private var failure: String?
    @State private var isLoading = true
    @State private var isPicking = false
    /// Why a picked file never became a transfer. Separate from `failure`, which is
    /// the directory listing's and would say the wrong thing about this.
    @State private var pickFailure: String?

    var body: some View {
        VStack(spacing: 0) {
            pathRow

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    transfers
                    body(of: entries)

                    Text("Transfers keep running while you are in another tab, and resume from where they stopped after a drop; long-press any file to open its directory in the terminal.")
                        .font(Design.text(metrics.caption))
                        .lineSpacing(Design.lineSpacing(size: metrics.caption, lineHeight: metrics.captionLineHeight))
                        .foregroundStyle(Color(theme.ink3))
                        .padding(.top, 14)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 26)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(theme.paper))
        // The host is the title and the endpoint is the subtitle: the bar has a
        // slot for the second line, which is why the hand-built two-line header
        // this screen used to draw could go rather than be reproduced.
        .navigationTitle(Text(verbatim: profile.title))
        .navigationSubtitle(Text(verbatim: "\(profile.endpoint) · sftp"))
        // The design's 44pt circle in the Files header. This screen's header is the
        // navigation bar, so the button goes where the bar puts one and wears the
        // bar's material instead of `--keyGrad`.
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isPicking = true
                } label: {
                    DesignIcon(glyph: .upload, size: 18, strokeWidth: 2.1, color: Color(theme.ink2))
                }
                .disabled(directory.isEmpty)
                .accessibilityLabel("Upload a file")
            }
        }
        .fileImporter(isPresented: $isPicking, allowedContentTypes: [.item]) { result in
            switch result {
            case .success(let picked): upload(picked)
            case .failure(let error): pickFailure = error.localizedDescription
            }
        }
        .alert(
            Text("Could not add that file"),
            isPresented: Binding(get: { pickFailure != nil }, set: { if !$0 { pickFailure = nil } })
        ) {
            Button("OK", role: .cancel) { pickFailure = nil }
        } message: {
            Text(verbatim: pickFailure ?? "")
        }
        .task { await load() }
    }

    // MARK: Chrome

    /// The sunken path field. Its back button is gone: the bar's own control and
    /// the edge-swipe do the same thing, and this screen no longer hides the bar.
    private var pathRow: some View {
        HStack(spacing: 9) {
            Text(verbatim: directory.isEmpty ? "…" : directory)
                .font(Design.mono(11.5))
                .foregroundStyle(Color(theme.ink2))
                .lineLimit(1)
                .truncationMode(.head)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .background(Color(theme.sunken), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 14)
    }

    // MARK: Transfers

    @ViewBuilder
    private var transfers: some View {
        if !files.transfers.isEmpty {
            SectionHeader(title: "Transferring", theme: theme)
                .padding(.bottom, 9)

            VStack(spacing: 10) {
                ForEach(files.transfers) { transfer in
                    TransferCard(transfer: transfer, theme: theme) {
                        files.cancel(transfer)
                    }
                }
            }
            .padding(.bottom, 20)
        }
    }

    // MARK: Directory

    @ViewBuilder
    private func body(of entries: [SFTPEntry]) -> some View {
        SectionHeader(title: "Directory", theme: theme)
            .padding(.bottom, 9)

        if let failure {
            DesignCard(theme: theme) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Could not list this directory")
                        .font(Design.text(metrics.card, .semibold))
                        .foregroundStyle(Color(theme.ink))
                    Text(verbatim: failure)
                        .font(Design.mono(11.5))
                        .foregroundStyle(Color(theme.danger))
                    Button("Try again") { Task { await load(force: true) } }
                        .buttonStyle(DesignButtonStyle(kind: .secondary, theme: theme))
                        .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else if isLoading {
            DesignCard(theme: theme) {
                HStack(spacing: 9) {
                    ProgressView().tint(Color(theme.ink3))
                    Text("Connecting…")
                        .font(Design.text(metrics.caption))
                        .foregroundStyle(Color(theme.ink3))
                    Spacer(minLength: 0)
                }
            }
        } else if entries.isEmpty {
            DesignCard(theme: theme) {
                Text("Nothing here")
                    .font(Design.text(metrics.caption))
                    .foregroundStyle(Color(theme.ink3))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            DesignCard(theme: theme, cornerRadius: 13, padding: EdgeInsets()) {
                ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                    if index > 0 { DesignHairline(theme: theme) }
                    Button {
                        open(entry)
                    } label: {
                        FileRow(entry: entry, theme: theme)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button("Open directory in terminal") { openInTerminal(entry) }
                        if !entry.isDirectory {
                            Button("Download") { download(entry) }
                        }
                    }
                }
            }
        }
    }

    // MARK: Actions

    private func load(force: Bool = false) async {
        guard force || (entries.isEmpty && failure == nil) else { return }
        isLoading = true
        failure = nil
        do {
            let client = try await files.client(for: profile)
            // `.` rather than `~`: sftp-server does not expand a tilde, and the
            // answer is an absolute path a shell could later `cd` to.
            let resolved = location.path.isEmpty ? try await client.realPath(".") : location.path
            directory = resolved
            entries = try await client.list(resolved).sorted { left, right in
                left.isDirectory == right.isDirectory
                    ? left.name.localizedStandardCompare(right.name) == .orderedAscending
                    : left.isDirectory
            }
        } catch {
            failure = error.localizedDescription
        }
        isLoading = false
    }

    private func open(_ entry: SFTPEntry) {
        if entry.isDirectory {
            path.append(FileLocation(profile: profile.id, path: child(entry)))
        } else {
            download(entry)
        }
    }

    private func download(_ entry: SFTPEntry) {
        files.download(entry, at: child(entry), from: profile)
    }

    /// Copied out of the picker's sandbox before anything is sent. An upload runs
    /// for as long as the file is big, and the security-scoped URL the picker hands
    /// over is not something to hold open for that; a copy in this app's own
    /// temporary directory has no such lifetime.
    private func upload(_ picked: URL) {
        let scoped = picked.startAccessingSecurityScopedResource()
        defer { if scoped { picked.stopAccessingSecurityScopedResource() } }
        let copy = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
            .appendingPathComponent(picked.lastPathComponent)
        do {
            try FileManager.default.createDirectory(
                at: copy.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try FileManager.default.copyItem(at: picked, to: copy)
        } catch {
            pickFailure = error.localizedDescription
            return
        }
        files.upload(copy, to: directory, on: profile)
    }

    /// A file's directory is the one on screen; a directory's is itself.
    private func openInTerminal(_ entry: SFTPEntry) {
        let target = entry.isDirectory ? child(entry) : directory
        let session = sessions.start(profile)
        session.openingDirectory = target
        sessions.present(session)
    }

    private func child(_ entry: SFTPEntry) -> String {
        directory.hasSuffix("/") ? directory + entry.name : directory + "/" + entry.name
    }
}

/// A 54pt row: a folder or file glyph, the name, and a meta line of size and time.
struct FileRow: View {
    let entry: SFTPEntry
    let theme: TerminalTheme

    // A catalogue lookup outside a `Text` reads the device's language unless it
    // is told otherwise, and the app's language is the one the root injected.
    @Environment(\.locale) private var locale

    var body: some View {
        DesignRow(
            theme: theme,
            minHeight: 54,
            padding: EdgeInsets(top: 11, leading: 14, bottom: 11, trailing: 14)
        ) {
            // The design's own folder and document, not the nearest SF Symbol:
            // the folder is the one the Files tab wears, at the row's 17 points.
            DesignIcon(
                glyph: entry.isDirectory ? .files : .file,
                size: 17,
                strokeWidth: 1.9,
                color: Color(entry.isDirectory ? theme.accent : theme.ink3)
            )
            .frame(width: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: entry.name)
                    .font(Design.mono(13))
                    .foregroundStyle(Color(theme.ink))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(verbatim: meta)
                    .font(Design.mono(11))
                    .foregroundStyle(Color(theme.ink3))
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            // The design's `600` tag. A file no one else can read is worth saying
            // so about before it is pulled onto a phone.
            if isOwnerOnly {
                DesignChip(
                    text: String(format: "%o", entry.attributes.permissions & 0o777),
                    theme: theme,
                    style: .warn
                )
            }

            Text(verbatim: "›")
                .font(Design.text(16))
                .foregroundStyle(Color(theme.ink3))
        }
        .contentShape(Rectangle())
    }

    private var isOwnerOnly: Bool {
        !entry.isDirectory && entry.attributes.permissions & 0o077 == 0
    }

    /// A directory shows its modification time and no size: SFTP reports the size
    /// of the directory entry itself, which is not what anyone reads it as.
    private var meta: String {
        let time = entry.modified.formatted(date: .abbreviated, time: .shortened)
        if entry.isDirectory { return time }
        let size = entry.size.formatted(.byteCount(style: .file))
        return isOwnerOnly
            ? "\(size) · \(String(localized: "owner only", in: locale)) · \(time)"
            : "\(size) · \(time)"
    }
}

/// The design's transfer card: name, bytes, a progress bar, then speed and an
/// action. The action is Cancel rather than the design's "Background" — a transfer
/// is already in the background the moment the tab is left, so a control that only
/// said so would do nothing.
struct TransferCard: View {
    @ObservedObject var transfer: FileTransfer
    let theme: TerminalTheme
    let cancel: () -> Void

    @Environment(\.languageMetrics) private var metrics
    @Environment(\.locale) private var locale

    var body: some View {
        DesignCard(theme: theme) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 9) {
                    // The design draws a bare down-arrow at 14, and the same arrow
                    // the other way up is what an upload is. A finished transfer is
                    // the one state it does not draw, and a tick is what says so.
                    Group {
                        if transfer.state == .finished {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .semibold))
                        } else {
                            DesignIcon(
                                glyph: transfer.direction == .upload ? .upload : .download,
                                size: 14,
                                strokeWidth: 2.2,
                                color: Color(theme.accent)
                            )
                        }
                    }
                    .foregroundStyle(Color(theme.accent))
                    Text(verbatim: transfer.name)
                        .font(Design.mono(13))
                        .foregroundStyle(Color(theme.ink))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer(minLength: 0)
                    Text(verbatim: "\(transfer.received.formatted(.byteCount(style: .file)))/\(transfer.total.formatted(.byteCount(style: .file)))")
                        .font(Design.mono(11))
                        .foregroundStyle(Color(theme.ink3))
                }

                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(theme.sunken))
                        Capsule()
                            .fill(Color(theme.accent))
                            .frame(width: proxy.size.width * transfer.fraction)
                    }
                }
                .frame(height: 5)
                .padding(.top, 9)

                HStack(spacing: 9) {
                    Text(verbatim: status)
                        .font(Design.mono(11))
                        .foregroundStyle(Color(theme.ink3))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    // A ternary of two literals is a `String`, and `Text(_:)` takes
                    // a `String` verbatim. The label has to be built as a key.
                    Button(action: cancel) {
                        Text(localized: transfer.state == .finished ? "Done" : "Cancel")
                    }
                    .buttonStyle(.plain)
                    .font(Design.text(metrics.caption, .semibold))
                        .foregroundStyle(Color(theme.accent))
                }
                .padding(.top, 8)
            }
        }
    }

    private var status: String {
        switch transfer.state {
        case .finished:
            return String(localized: "Saved to Downloads", in: locale)
        case .interrupted(let reason):
            return reason
        case .running:
            guard let speed = transfer.speed else { return String(localized: "Starting…", in: locale) }
            let rate = Int64(speed).formatted(.byteCount(style: .file))
            guard let remaining = transfer.remaining else { return "\(rate)/s" }
            return "\(rate)/s · \(Duration.seconds(remaining).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .narrow)))"
        }
    }
}
