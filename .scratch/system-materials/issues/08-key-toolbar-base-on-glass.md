# 08 — Put the key toolbar's base on glass, and leave the keys off it

**What to build:** The bar behind the terminal keys becomes real glass, so it reads as floating above the terminal. The keys themselves stay a translucent fill over that bar rather than each becoming a glass surface of their own.

**Blocked by:** 01, 07.

**Status:** built, awaiting a look on device

The material spec offers both options for the keys and this is the deliberate choice between them: the terminal behind these keys is a full screen of high-contrast characters, and real glass on a 44-point key samples that background live, so every key would shimmer while the user types. iOS 27's improved diffusion exists to keep text readable through glass, not to make small controls come alive. The base carries the floating, the keys carry the touch.

Each key loses the drop shadow it gained earlier and stands on the dual rim from ticket 02 plus its fill difference. The theme's key-shadow token loses its only reader and goes with it. Press follows the same treatment as the buttons: fill opacity changes, the key scales to 0.97, the top rim dims by half — the key does not sink.

The keys are the one surface the user's finger is on continuously, so this is the ticket where the whole principle either reads as physical or reads as flat. Judge it by typing on a device, not by looking at a screenshot.

- [x] The bar's base is system glass; the keys are not individually glass
- [x] No key draws a stroke or a shadow
- [x] The key-shadow token is gone from the theme
- [ ] Keys do not shimmer while terminal output scrolls behind them
- [ ] Press reads as a press, with its haptic, and does not look like the key sinking
- [ ] Keys stay legible against both a dark and a light terminal background

## Notes from the build

The base is `glassEffect(.regular, in: .rect(cornerRadius: 0))`, replacing
`--barGrad` plus a `--rule` hairline. The keys keep their fill and lost both the
rim and the cast; press is the fill change plus `scaleEffect(0.97)`, so the key
no longer reads as sinking.

The top-rim-dims-by-half half of the spec's press is not there: with the rim gone
from the key there is no rim left to dim.
