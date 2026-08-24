# 07 — Put the primary and secondary buttons on the system glass style

**What to build:** The two button shapes the design repeats — the accent-filled primary and the quieter secondary — become capsules on the system's glass button styles, tinted rather than hand-filled, with the press state the system provides.

**Blocked by:** 01, 02.

**Status:** built, awaiting a look on device

The design moved both buttons from a twelve-point rounded rectangle to a capsule. The accent gradient the material spec lists is a three-percent vertical shift; the system's tinting produces its own, so the token is a description of the intended weight rather than a value to reproduce by hand.

Press today is an opacity dip. The spec asks for something more physical: the fill changes opacity — losing white in day, gaining it in night — and the whole control scales to 0.97. Where the system style already expresses press convincingly, prefer it and note that in the comments; where it does not, the spec's version is the fallback.

The haptic on press stays. It was added because nothing in the app produced haptics at all, which is a large part of why the controls felt like a picture of controls.

- [x] Both buttons are capsules on the system glass styles
- [x] Neither draws a stroke or a shadow of its own
- [ ] The primary button is legible against both themes at both ends of the system's transparency slider
- [ ] Press is visible without being a downward shove, and still fires its haptic
- [x] Buttons that hug their label rather than stretching still do so

## Notes from the build

`DesignButtonStyle` stayed a `ButtonStyle` rather than becoming a call to
`.buttonStyle(.glass)`, and the reason is the haptic: a `PrimitiveButtonStyle`
that re-wraps into a system style loses `configuration.isPressed`, which is what
the haptic triggers on. `.glassEffect(.regular.tint(...).interactive(), in: .capsule)`
gives the same material, the same capsule and the system's own press response
while keeping the press signal — so all thirteen call sites are untouched.

`.interactive()` was taken over the spec's opacity-plus-0.97: the system press is
the more physical of the two, per the ticket's own instruction to prefer it where
it convinces. The rim from 02 came off these — glass draws its own highlight.
