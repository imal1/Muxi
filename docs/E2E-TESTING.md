# End-to-end testing: editing over SSH

Rounds of testing on a device kept finding the same kind of fault: things go
wrong once the user is connected and *editing* — in vim, nano, the shell's own
line editor, a pager, tmux. The unit tests did not see any of it, because each
one checks a sequence somebody thought of, against an answer somebody wrote
down. This bench checks Muxi against a real terminal instead, while real
programs run.

## The idea

A terminal is correct when, given the bytes a program writes, it shows what
the program meant — and when, given a key, it sends what the program expects.
Both halves can be checked mechanically, against a reference:

```text
          keystrokes (Muxi's own encoder)
               │
               ▼
  ┌──────────────────────┐  raw output, copied out   ┌───────────────────────────┐
  │ real program in a PTY │ ─────────────────────────▶│ Muxi: VTParser → buffer    │
  │ vim · nano · bash ·   │      (pipe-pane, or the    │ → TerminalEngine deltas    │
  │ less · tmux           │       SSH channel)         │ → TerminalGridCache (view) │
  └──────────────────────┘                            └─────────────┬─────────────┘
               │ same bytes                                          │
               ▼                                                     ▼
       tmux renders them ────────── compare: text, cursor, ──── Muxi's screen
       (the oracle)                 colours, attributes, modes
               │
               └── and the file the program saved, read back from disk
```

**The oracle is tmux.** It is a complete, heavily used xterm-compatible
emulator that will report exactly what it has on screen — every cell's text and
attributes (`capture-pane -e`), the cursor, and the modes (`#{alternate_on}`,
`#{keypad_cursor_flag}`, `#{insert_flag}`, …). Where tmux knowingly differs from
xterm, which is what Muxi advertises (`TERM=xterm-256color`), the case is moved
out of the oracle suites into `XtermPolicyTests` and asserted explicitly. See
[ADR-0008](adr/0008-tmux-is-the-terminal-oracle.md).

**What is compared is what the user sees**: not just the buffer, but the grid
the view draws, after every delta snapshot the engine handed out has been
merged in order (`TerminalGridCache`, extracted from `TerminalView` for this).
A second, synchronous parser runs alongside as a model, so a failure says
whether the fault is in the parser and buffer or in the delta path.

**Input goes through the app's own code.** The virtual keyboard models where a
key comes from on the phone — the system keyboard (`insertText`, including its
return key, which iOS delivers as `"\n"`), `deleteBackward`, the toolbar, a
latched ctrl or alt, a paste — and produces bytes with `TerminalInputEncoder`
and the session's last step, exactly as the app does.

**Output arrives in pieces.** The bytes are fed to Muxi cut whole, one byte at
a time, and at random, because the network decides where an escape sequence
or a UTF-8 character is split.

## Layers

| Layer | Suite | What it proves |
|---|---|---|
| Harness | `HarnessSelfTests` | the oracle sees text, styles, wide characters and modes; the diff reports differences — a comparison that cannot fail proves nothing |
| Sequence conformance | `PrintingAndControlTests`, `CursorAndEraseTests`, `ScrollRegionTests`, `AttributeTests`, `ModesAndStringsTests`, `UnicodeTests` | each control sequence an editor really sends renders as tmux renders it, cut three ways |
| xterm policy | `XtermPolicyTests` | the cases where tmux is not the reference, plus terminal replies (DSR/CPR, DA1) and hostile input (huge parameters, unterminated strings) |
| Engine → view | `EngineDeliveryTests` | delta snapshots, coalescing, scrollback deltas and limits, resize, the alternate screen: the view's grid never drifts from the buffer |
| Keyboard | `KeyboardInputTests` | every key the user can press puts the right bytes on the wire, in both cursor-key modes |
| Editors | `VimScenarioTests`, `NanoScenarioTests`, `ShellScenarioTests` | real programs, typed at through Muxi's keyboard path; the screen matches at every step and the saved file is what was typed |
| Terminfo | `TerminfoCapabilityTests` | every output capability of the host's `xterm-256color` entry, spelled by the host's own `tput`, against a full screen with a colour set: what ncurses programs — htop, mc, dialog, nano, less, top — emit and nothing else |
| Everyday commands | `OutputCommandTests`, `PagerCommandTests`, `MonitorAndProgressCommandTests`, `InteractiveProgramTests`, `PromptAndShellCommandTests` | the commands most likely to break a terminal, run for real: colour output (`ls`, `grep`, `diff`, `git`, `jq`, `tree`, `column`), pagers (`man`, git's pager, `less -S`/`+F`, `tail -f`, `--More--`), monitors (`top`, `htop`, `watch`, `ncdu`, resize), progress bars (`\r` bars, multi-line bars, `pv`, `curl`, dialog gauges), TUIs (`dialog`, `whiptail`, `mc`, `fzf`, `emacs`, `vimdiff`, GNU `screen`, Ctrl-Z and `fg`), REPLs and prompts (`python3`, `bc`, `sqlite3`, `read -s`, `stty -echo`, reverse search, vi mode, zsh, fish), and `reset` after binary garbage |
| SSH, all the way | `LiveSSHTests` | Muxi's own `SSHTransport` to OpenSSH: stages, auth, host-key pinning, the PTY (size, TERM, env, IUTF8), editing in vim and nano over the wire, a 20 000-line burst, terminal queries answered, the side channel, disconnect |
| Commands over SSH | `LiveSSHCommandTests` | `top`, `htop`, `mc`, `emacs`, `python3`, a password prompt, Ctrl-Z/`fg`, `less` and colour listings with Muxi as the only terminal — nothing answers a program's queries for it — including how long each takes to put its first screen up |
| App unit tests | `MuxiUnitTests` | the app's existing tests for these layers, symlinked from `MuxiTests`, build and pass here unchanged |

Counts as of this writing: **444 new test methods** in the bench — 181
oracle-checked sequence cases (each fed three ways), 74 terminfo capabilities,
24 xterm-policy cases, 13 engine-to-view, 21 keyboard, 8 harness self-checks,
49 editor scenarios, 49 everyday-command scenarios, 16 live SSH tests and 9
commands over SSH. **35** of the app's existing unit tests run alongside, 479
in all, and **4** new session tests in `MuxiTests` need UIKit and run in Xcode.

Line coverage of the app sources the bench compiles, from `Scripts/e2e.sh`:

| File | Lines | Covered |
|---|---:|---:|
| `VTParser.swift` | 616 | 92.9% |
| `TerminalBuffer.swift` | 1175 | 94.7% |
| `TerminalGridCache.swift` | 118 | 91.5% |
| `TerminalEngine.swift` | 90 | 88.9% |
| `TerminalCell.swift` | 45 | 86.7% |
| `TerminalInputEncoder.swift` | 148 | 97.3% |
| `SSHTransport.swift` | 440 | 85.0% |
| `KnownHostStore.swift` | 68 | 95.6% |
| `ConnectionProfile.swift` | 74 | 33.8% |
| `TerminalSignposts.swift` | 3 | 66.7% |
| **Total** | **2777** | **90.8%** |

That is coverage of the terminal pipeline below the UIKit boundary, not of the
app: the SwiftUI screens and `TerminalView`'s drawing do not build on Linux and
are not counted.

## Running it

```sh
Scripts/e2e.sh                  # everything, in Docker, with line coverage
Scripts/e2e.sh --filter Vim     # one area
Scripts/e2e.sh --local          # on this Mac: brew install tmux; vim, nano, less are there
```

The Docker image (`E2E/docker/Dockerfile`) is the Swift toolchain plus a real
OpenSSH server on `127.0.0.1:2222` with a throwaway account, and the editors.
Run locally, the SSH suite skips unless it is pointed at a host:

```sh
MUXI_E2E_SSH_HOST=… MUXI_E2E_SSH_PORT=22 MUXI_E2E_SSH_USER=… MUXI_E2E_SSH_PASSWORD=… Scripts/e2e.sh --local --filter LiveSSH
```

Use a throwaway account: the suite writes under `~/e2e` there.

The package (`E2E/Package.swift`) builds the app's own source files — symlinked,
never copied — under the app's module name, for every layer that does not need
UIKit. Two production files gained `#if canImport` guards to build on Linux
(`TerminalSignposts`, `KnownHostStore`); the Keychain-backed key store is
replaced by a password-only shim (`E2E/Sources/Muxi/E2EKeyStoreShim.swift`).

## Adding a case

A sequence: one line in the matching conformance file.

```swift
func testSomething() throws { try assertRendersLikeOracle("\(CSI)5;5Hx") }
```

An editing flow: an `EditorSession` per program, keystrokes named for where
they come from, a screen check after each step that matters, and the file at
the end.

```swift
let s = try EditorSession("nano --ignorercfiles notes.txt", files: ["notes.txt": ""])
s.send(.type("first"), .softReturn, .type("second"), .ctrl("o"))
assertScreensMatch(s)
```

A failure prints both screens, the first differing rows and style runs, whether
the model buffer agrees (parser fault) or not (delta-path fault), and the bytes
typed, escaped, so it can be replayed.

## What the bench found

Run against the code before this change — same harness, original parser,
buffer, encoder and transport — **221 of 443 new tests failed** (the 444th came later), one of them
by crashing the test process outright (one long number in an escape sequence
overflowed). 24 of 25 vim scenarios, all 9 nano scenarios, 41 of the 74 terminfo
capabilities, and top, htop, man, git's pager, less, watch, mc, dialog,
whiptail, emacs, vimdiff, screen, zsh's prompt and Ctrl-Z/`fg` all failed. After
the fixes all 479 pass. The faults:

| Area | Fault | What the user saw |
|---|---|---|
| Parser | `CHA`, `VPA`, `HPA`, `CNL`, `CPL`, `CBT`, `CHT`, `SU`, `SD`, `REP`, `IND`, `NEL`, `HTS`/`TBC`, `DECALN` unimplemented | nano's screen in pieces: ncurses positions with `VPA`/`CHA` |
| Parser | BEL, VT, FF and DEL printed as `�` | junk on the line at every failed tab completion |
| Parser | DCS, APC, PM, SOS strings printed | `+q436f` on screen when neovim or vim queries capabilities |
| Parser | `CSI ? u`, `CSI > 1 u` (kitty keyboard), `CSI ? … s`, `CSI > 4;2 m` read as other commands | cursor jumping home; text styled at random on editor start |
| Parser | colon sub-parameters run together (`4:3` read as `43`) | vim's spell-check underline painted the word yellow |
| Parser | unbounded numeric parameters | a host could crash the app with one long number (integer overflow trap) |
| Attributes | reverse, underline, dim, italic not stored or drawn | vim's status line and visual selection, nano's title and shortcut bars, less's prompt and search hits all invisible |
| Attributes | 24-bit colour dropped | a `termguicolors` scheme rendered colourless; now the nearest 256-colour entry |
| Erase | no background-colour erase (`bce`) | coloured editor backgrounds stopped at the last character |
| Tabs | `HT` wrote spaces | ncurses moves the cursor with tabs, wiping what it crossed |
| Scroll region | line feed and cursor motion outside the region scrolled it | tmux's and vim's status lines scrolled away with the text |
| Modes | DECCKM, IRM, DECAWM, DECOM, DECTCEM not implemented | arrows in vim's insert mode left the mode and typed `A`/`B`; a hidden cursor still drawn |
| Modes | one saved cursor for both screens; 1049 moved the cursor home | quitting an editor left the shell's cursor in the wrong place |
| Charsets | DEC line drawing ignored | `lqqk` instead of box borders |
| Unicode | emoji and CJK Extension B one column; combining marks and zero-width characters took a column; wide characters split at the margin and half-overwritten | every cursor move after an emoji or `é` landed one column off |
| Replies | DSR/CPR and DA1 never answered | prompt_toolkit's "terminal doesn't support CPR" warning; scripts reading the cursor position hung |
| View | scrollback dropped from the view on entering the alternate screen and never restored | after quitting vim or less, the earlier output could not be scrolled back to |
| Input | the system keyboard's return sent LF | nano justified the paragraph instead of breaking the line; vim moved down without going to the first character |
| Session | host output bypassed the session | the AI drawer never knew bracketed paste was on; cursor-key mode and replies had nowhere to go |
| Transport | no IUTF8 in the PTY request | backspace in `cat`, `read` or a password prompt left two bytes of a Chinese character behind |
| Transport | the connect error was the channel's "end of file", and the session let the disconnect overwrite it | a changed host key showed as a generic failure — the one warning that must be read |
| Modes | DECCOLM (`ESC [ ? 3 l`, in `reset` and `tput init`) ignored | `reset` and `tput init` did not clear the screen |
| Erase | erase-to-end-of-line with a wrap pending erased the last cell | top's reverse header bar, written to the full width, lost its last column |
| Charsets | the line-drawing set's control pictures were missing | `acsc` glyphs drawn as letters |

## Performance

The fixes make the parser and buffer do more per byte, and the core is faster
than it was all the same — on every workload the benchmark has, including five
added for what editors and commands actually send. The work it shed is listed
under "Optimizations Landed" in docs/PERFORMANCE.md; the largest were a hidden
copy of the whole screen on every line feed, a move of the whole history on
every line once the scrollback was full, and an `IndexSet` insertion per
character. Median of 9 alternating runs against the code before the bench:

| Workload | Change |
|---|---:|
| plain log output | −86.5% |
| full-screen repaint | −92.1% |
| mixed UTF-8 | −42.7% |
| CSI/OSC-dense stream | −52.4% |
| small update + snapshot | −49.0% |
| large update + snapshot | −92.2% |
| scrollback pressure | −84.9% |
| log longer than the scrollback | −99.5% |
| editor scrolling in a region | −76.9% |
| syntax-highlighted repaint | −35.1% |
| insert/delete lines | −80.9% |
| CJK text | −25.0% |

`Scripts/bench-compare.sh <ref>` reproduces the comparison against any commit.

## What it does not cover

The device checklist for what follows — with a throwaway SSH host for the
phone (`Scripts/device-host.sh`) — is docs/DEVICE-HANDOFF.md.

The bench stops at the UIKit boundary. Not covered, and worth an XCUITest
target on a simulator next:

- `TerminalView` drawing itself — the inverse, underline, dim and italic
  attributes are now drawn, but only reviewed, not pixel-tested here.
- The system keyboard's own behaviour: IME composition (pinyin marked text —
  `TerminalView` adopts `UIKeyInput`, not `UITextInput`, so the candidate bar
  is whatever iOS gives a plain key-input view), autocorrect, dictation.
- Gestures: selection, the edit menu, scrolling the history, mouse reports
  from touches.
- Background and foreground transitions (ADR-0001), which `TerminalSessionTests`
  covers with a fake transport.
