# 02 — The front door's content

**What to build:** Everything inside `WelcomeView` except the bottom-right control, which is ticket 03.

**Blocked by:** 01.

**Status:** done

Top to bottom, from the design's `isWelcome` markup: a `❯ MUXI` wordmark over a `muxi status` line; a 38px "Welcome back" with a blinking cursor block beside it; a status line; then a full-width card into Sessions, and below it two equal-height cards side by side into Snippets and Files.

The status line has **two** figures, not the design's three. Live sessions and host count come from `SessionStore` and `ProfileStore`, which `RootView` already owns and injects. The design's third figure — "1 waiting on you" — has no source in the app and is out of scope; ADR-0007 records why.

Colour lands only on the three icons — sessions green, snippets magenta, files blue, each on its own colour at 16% behind it — and the text stays ink. The header deliberately does not reuse the lists' large-title treatment: this screen should be recognisable as a different layer at a glance, not as a fourth list.

The whole thing is a scroll with generous bottom padding, so ticket 03's floating control never covers a card at rest. The screen draws no tab bar and no border and no shadow, same as everything else (ADR-0006).

- [x] Wordmark, greeting and cursor match the design's type and spacing
- [x] Status line shows live sessions and host count from the real stores, and reads sensibly at zero of each
- [x] The Sessions card and the Snippets/Files pair navigate to their tabs and dismiss the layer
- [x] Icon tinting matches the design; no component draws its own border or shadow
- [x] Builds, and looks right on a device in both appearances
