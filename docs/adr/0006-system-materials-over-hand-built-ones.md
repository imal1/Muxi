# System materials over hand-built ones, and the iOS 26 floor that buys them

The design-fidelity round built the card, row, chip, button, segmented control, sunken block, screen header and tab bar by hand, because `List`, `Form` and `.pickerStyle(.segmented)` bring the system's own greys, insets and separators and those overwrite the design's numbers wholesale. That reasoning was sound for a flat design. It stopped being sound once the design's principle became *no borders and no shadows on any component*: a hand-built pill with its border and shadow removed has nothing left to separate it from what scrolls underneath, because it never had the system's separation to begin with.

Liquid Glass is a material composed of a highlight layer, a shadow layer and an illumination layer, and Apple's guidance is to let the system draw all three rather than adding your own border, shadow or reflection. So the principle and the platform agree on the code and disagree on the wording: it is not that a floating bar has no shadow, it is that the shadow is not ours to draw. Honouring the principle therefore *requires* the real material — `.ultraThinMaterial`, which is what `RootTabView` and `SessionGridView` use today, predates Liquid Glass and carries none of those three layers, which is exactly the gap the short-lived `glassShadow` token was invented to paper over.

Every Liquid Glass API is iOS 26 or later: `.glassEffect`, `GlassEffectContainer`, the glass `TabView`, `.tabBarMinimizeBehavior`, `.buttonStyle(.glass)` and `.glassProminent`, `ConcentricRectangle`, `concentricCornerRadii`. We raise `deploymentTarget` from 17.0 to 26.0 and prefer the system component wherever one exists, rather than gating the material behind `if #available`. A conditional would leave the principle true only on new systems, which makes it an aspiration rather than an invariant and doubles the surface every future component has to satisfy.

## Consequences

Pixel-exact fidelity to the design file is no longer achievable for the components that move to system equivalents, and the parts of `TerminalThemeTests` that assert exact shadow and border values are asserting things the system now owns. Those tests should be rewritten to guard the invariant — that no component draws its own border or shadow — rather than specific radii and alphas, which is the assertion that actually carries the principle.

`DesignSegmentedControl` stays hand-built. `Picker` cannot disable an individual segment, and three pickers depend on that: Mosh, private keys, and agent credentials are shown so the shape of the app is honest but cannot yet be chosen. `DesignIcon` also stays, because the glyphs are drawn to the design and are covered by `DesignIconTests`.

The floor costs install base. iOS 26 is the price of the material, and there is no partial version of that payment.
