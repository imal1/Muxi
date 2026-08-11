# The second interface pass: language, navigation, and the three things a terminal cannot do

Status: ready-for-agent

## Problem Statement

The first interface pass landed ten screens on top of the terminal engine. The design has since moved, and what it added is not more of the same — it is four kinds of work the app has no foundation for at all.

The app speaks one language, and it speaks it in hardcoded string literals scattered through every view. There is no `.xcstrings` catalogue, no `.lproj`, no localisation of any kind. The design now shows an explicit Chinese/English segmented control in Settings, and it asks for more than translation: switching language retunes the typography, because English body text at the metrics tuned for Chinese reads cramped. Adding this later, after more screens exist, means touching every screen a second time.

Navigation is a single root. `RootView` mounts `HomeView` and everything else pushes from there. The design now puts a four-slot tab bar at the bottom — Sessions, Snippets, Files, Settings — visible on six screens and hidden on the terminal, the connecting screen, the failure screen and the profile editor. Two of those four slots are features that do not exist.

Then there are three capabilities that share nothing with each other except that they are all things a raw shell handles badly on a phone. Transferring a file means `scp` in another window, or `base64` and a lot of hope. Re-running a saved command means retyping it, because a phone keyboard makes shell history unusable. Running a known multi-step procedure means doing it from memory. The design answers these with Files, Snippets and Runbooks.

Finally, some smaller gaps: the Keychain holds SSH keys with no biometric gate on them, there is no way to generate a key from inside the app, and an old RSA key gets no more comment than a modern ed25519 one.

## Solution

Three milestones. The first lays foundations that get more expensive the longer they wait; the second adds the new capabilities, which are mutually independent; the third handles the two things that depend on the first two.

### M1 — Foundations

Localisation arrives as a `.xcstrings` catalogue with the language chosen in-app rather than inherited from the system, because the design shows a explicit control and a user whose phone is in English may well want the app in Chinese. The chosen language is persisted and injected as `\.locale` at the root, so every view below reads it the ordinary way. The typography that travels with language — English body text one point larger, line height relaxed from 1.65 to 1.55, buttons and segmented controls scaled to match — is not translation and does not live in the string catalogue. It is a set of metrics selected by language, and it belongs in `DesignSystem.swift` alongside the rest of the design system.

The foundation ships proved on one screen. The backfill across every other existing screen is mechanical work that follows the pattern the foundation sets, and it is a separate ticket because a diff that touches every view in the app cannot be reviewed alongside the decisions that shaped it.

The tab bar replaces the single root. `TabView` becomes the root and the terminal is presented over it as a full-screen cover rather than pushed inside one of the tabs, because a Session does not belong to a tab: `SessionStore` is already global, and a user tapping "open this directory in the terminal" from the Files tab must reach the terminal without first travelling through the Sessions tab. The Snippets and Files tabs land with empty states, and the features fill them in M2.

Face ID covers two different things that the design mentions in two places. One is a door on the app itself. The other is the access control on the Keychain items holding the SSH keys, which is the only one of the two that is a real security boundary — before it, a key can be read without any presence check at all.

### M2 — The three capabilities

**Files** needs an SFTP client, and swift-nio-ssh does not have one. It gives the SSH transport and the channel machinery; SFTP is a subsystem protocol that has to be written on top. The read-only subset is small — `open`, `read`, `close`, `opendir`, `readdir`, `stat` — and resumption falls out of it for free, because `SSH_FXP_READ` carries an offset. The alternative of parsing `ls -l` over an exec channel was rejected: it breaks on filenames containing spaces or newlines, and a file browser that is wrong about filenames is worse than no file browser. Uploading, deleting and renaming are out of scope; the design does not show them.

The SFTP client opens its own SSH connection from a Profile rather than borrowing the Session's. The design says transfers ride the same connection, and that is not implementable: a Mosh Session closes its SSH connection once `mosh-server` is up (ADR-0002), so a Mosh Session has no channel to hang SFTP on. Recorded as ADR-0005.

The Files tab therefore opens on the Profile list — active ones first — and drills into one host's tree from there. There is no implicit "current host", because a user with four live Sessions would have that guess made wrong for them, and the cost of guessing wrong is browsing the wrong machine. Each tree starts at `~`, not at the Profile's configured working directory: that field sets where a Session opens, which is a different question, and coupling them means changing one silently changes the other.

**Snippets and Runbooks** are one storage model with two surfaces. A Runbook is a name and a list of steps; a Snippet is a Runbook whose list has one entry. The difference between them is entirely in how they are run — inserted into the terminal versus stepped through with confirmation — and splitting the storage would turn "promote this snippet to a three-step procedure" into a migration between two stores. Storage follows `ProfileStore`: a `UserDefaults` key holding JSON, published from a `@MainActor` observable object.

Snippets reach the terminal through the key toolbar, which is already a swipeable three-page control. They become a fourth page. The design's "swipe the toolbar" is that existing gesture, not a new one, and layering a second gesture onto the toolbar would fight the paging.

Snippets have no parameter syntax. Long-pressing one opens its whole command in a text field to edit before running. A placeholder language would need a parser, a dynamic form and a syntax for the user to learn, all to save typing a few characters — and if it turns out to be needed, the storage model does not have to change to add it.

**Keys** gain local generation and import, and an RSA key gets an advisory badge suggesting rotation to ed25519. Nothing is written to the Host. Completing a rotation means appending the new public key to the remote `authorized_keys`, and an app that gets that wrong locks the user out of their own machine. The app generates the key and offers the public half for copying; putting it on the server is the user's move.

### M3 — What depends on the rest

**Runbook execution** writes one step into the terminal and stops. The user reads the output and taps for the next one. The app does not decide whether a step succeeded, because it cannot: a byte stream carries no completion signal, and inferring one from prompt matching is fragile and breaks entirely under tmux. The confirmation in "step by step" comes from the person, not from the program. This is the same position as ADR-0003 — stages are reported, not declared — applied to a different problem.

**Parsing diffs and tool calls in the AI drawer** is not a ticket yet. It is a settings toggle in the design (`Parse diffs & tool calls` / `Rendered as tappable cards, the byte stream is untouched`), and the question underneath it — whether tool-call boundaries can be recognised reliably in a real Claude Code output stream, after ANSI colour, cursor addressing and progress animation have had their way with it — cannot be answered on paper. It needs a prototype fed with a genuine recorded stream.

That prototype waits for M2. Capturing a real stream is awkward today; once the SFTP client exists, a `typescript` recorded on the Host can simply be pulled down and replayed into the prototype. Building a sampling tool now, only to throw it away, is work that the SFTP client makes unnecessary.

## Out of scope

- Mosh itself. It remains deferred per ADR-0002, and nothing here depends on it landing.
- The `Dim unconfirmed input` settings toggle. The cell flag and the theme colour already exist and the renderer will learn to honour them, but a switch that can never do anything until Mosh arrives is a control that lies about the app's capabilities.
- Uploading, deleting or renaming over SFTP.
- Writing to a Host's `authorized_keys`.
- The existing `.scratch/design-landing/` and `.scratch/design-fidelity/` tickets. Their code is fair game — the localisation backfill necessarily edits the screens they produced — but their ticket files and statuses are not touched.
