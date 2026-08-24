# 02 — Give the specular highlight its second rim

**What to build:** Every surface that currently carries a lit top edge gains a matching darker rim along its bottom edge, so light reads as coming from above the screen rather than from a single stroke. This is the expand half of the token migration: the new rim is added beside the existing shadow tokens and nothing is removed yet, so the app stays buildable while later tickets migrate their own consumers.

**Blocked by:** None — can start immediately. It does not depend on the deployment floor.

**Status:** ready-for-agent

iOS 27 removed the gyroscopic specular highlight that shipped with iOS 26 and replaced it with a subtler pair of highlights at the top and bottom of a glass element. The design's material spec matches that shape: a bright top rim and a much fainter bottom one, at half a point each.

The night theme's top rim is currently a warm off-white left over from an earlier guess. The spec calls for pure white — the note in the token table reads 白色，不带暖色 — because a warm rim on a warm surface reads as a colour cast rather than as light.

- [x] A second, fainter rim token exists alongside the existing top-edge token, with day and night values from the material spec
- [x] The shared edge modifier draws both rims — top bright, bottom faint — rather than a single top stroke
- [x] The night top rim is pure white at the spec's alpha, not the warm value it holds today
- [x] No existing shadow or border token is removed or changed in this ticket
- [ ] Cards, buttons and keys all show the pair on a device, in both themes

## Comments

The rim is one stroke, not two. A single `strokeBorder` carries a three-stop gradient — `edge` at the top, clear at the halfway mark, `edgeLow` at the bottom — which is cheaper than two overlays and, more usefully, makes the two rims impossible to change independently and drift apart.

Stroke width went from one point to a half. The material spec asks for half a point at each rim, and the distinction matters more than it looks: at a full point this reads as a border, and a border is the thing the principle exists to remove.

Values landed from the spec's token table: day `#FFFFFF` at .85 and .32, night `#FFFFFF` at .24 and .09. The night top rim was the theme's warm off-white at .14 — my own earlier guess, made before the spec pinned it — and it is now white like the rest.

Three token assertions added to the theme tests, plus one invariant: both rims are pure white in both themes, and the top rim is always more opaque than the bottom. The warm-rim mistake is invisible in a screenshot and obvious on a panel, which is exactly the kind that deserves a test.

The keys and secondary buttons draw from the general rim token for now. The spec gives them a slightly softer one of their own — .70 and .22 rather than .85 and .24 — which belongs to the button and key tickets, not this one.

Last box needs a human: look at a card, a button and a key on a device, in both themes. The thing to check is that the bottom rim reads as light and not as a line.
