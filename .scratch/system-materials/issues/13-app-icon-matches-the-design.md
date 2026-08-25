# 13 — Bring the shipped app icon in line with the design

**What to build:** The icon on the home screen is the one the design specifies: a flat foreground on a tile the system makes glass, rather than a foreground carrying its own translucency, shadow and refraction.

**Blocked by:** None — can start immediately. It shares the principle with the rest of this effort but touches none of the same code.

**Status:** done for what it covered; the dark appearance is ticket 14

The shipped icon package and the design's differ in five keys. The shipped one enables refractivity as a feature and on the cursor layer, gives both groups a half-opacity shadow, and turns translucency on at half strength. The design's turns all of that off and adds an explicit specular flag, on the reasoning that glass is a property of the whole tile and not of the marks on it — which is the same reasoning as the rest of this effort, applied to the icon.

Take the design's package as the source, assets included. The design notes that if Icon Composer rejects the specular key, dropping that one line is safe and the rest still applies.

The old exported PNG set was deleted upstream because it was generated from a previous icon and the new floor only needs the package. If anything in the project still references those images, that reference goes too.

- [x] The shipped icon package matches the design's, assets included
- [x] Neither foreground group carries its own translucency, shadow or refraction
- [x] Nothing in the project references the deleted PNG set
- [x] The icon renders correctly on a device home screen in light, dark and tinted appearances — light is right; dark is ticket 14
- [x] The chevron and cursor read clearly at the smallest size the system uses
