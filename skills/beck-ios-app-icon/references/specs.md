# iOS app icon specs (Xcode 26/27, iOS 26+ Liquid Glass)

Verified on this machine with Xcode 27.0 / Icon Composer 27.0 (ictool bundle 129).

## Contents
1. Formats and which one to ship
2. Canvas, grid and safe zones
3. Appearances (renditions)
4. icon.json schema (what build_icon.py writes)
5. Legacy AppIcon.appiconset
6. Alternate icons
7. watchOS and macOS
8. App Review / HIG rules that cause rejections

## 1. Formats

| Format | When |
|---|---|
| `NAME.icon` (Icon Composer bundle) | Default. Layered, Liquid Glass, one file for iOS/iPadOS/macOS/watchOS. |
| `NAME.appiconset` in Assets.xcassets | Only when the project builds with Xcode < 26, or a non-Xcode pipeline needs PNGs (Flutter, some React Native/Expo setups). |

`actool` compiles a `.icon` into everything older OS versions need: tested with
`--minimum-deployment-target 17.0`, it emitted `AppIcon60x60@2x.png`,
`AppIcon76x76@2x~ipad.png` and 1024 light/dark/tintable renditions in
`Assets.car`. So a `.icon` alone covers iOS 17/18 too. Do not keep an
`.appiconset` with the same name next to the `.icon`: two assets define one
name. `wire_xcode.py` moves the old one to `.icon-backup/`.

## 2. Canvas

- Layer SVGs: `viewBox="0 0 1024 1024"`, transparent background, art only.
  The system applies the squircle mask (iOS/macOS) or circle (watchOS);
  never draw the rounded-rect mask yourself.
- Background color/gradient goes in the `.icon` fill, not in a layer, unless
  the background itself is art (texture, pattern, scene).
- Keep the main subject inside a ~840px centered square (about 82%). For
  watchOS, the subject must survive a circle of 1024 diameter: corners are cut.
  Bleeding off-edge on purpose is fine (see style guide), but key details stay inside.
- Up to 4 groups. Each group gets its own glass, shadow, translucency. Front group first in JSON.
- Size check targets: 1024 (store), 180 (iPhone home @3x), 120, 87 (settings),
  60, 40 (spotlight), 29 pt (smallest). The silhouette must read at 29.

## 3. Appearances

ictool renditions: `Default`, `Dark`, `TintedLight`, `TintedDark`, `ClearLight`, `ClearDark`.

- **Dark:** system darkens glass; give a dark `fill` specialization (charcoal
  #1C1D22→#0E0F12 is safe) and, if the glyph is dark, a light glyph
  specialization (`dark_svg` or `dark_fill`; `dark_fill` works alone, no
  `fill` needed, and leaves the light art untouched).
- **Tinted:** system converts to luminance and tints. Glyph contrast vs
  background luminance is what survives. Test by eye in the preview. If the
  glyph goes muddy, set `tinted_fill` (layer) or `fill.tinted` (background):
  only brightness counts, so white for the glyph is the usual fix. It also
  applies to Clear. Icon Composer ignores tinted image swaps, so there is
  no `tinted_svg`; change the fill, not the art.
- **Clear:** glass only, background shows through. Glyph shape carries the icon.

## 4. icon.json (fields build_icon.py emits)

```json
{
  "fill-specializations": [
    {"value": {"linear-gradient": ["display-p3:r,g,b,a", "display-p3:r,g,b,a"],
               "orientation": {"start": {"x": 0.5, "y": 0}, "stop": {"x": 0.5, "y": 0.7}}}},
    {"appearance": "dark", "value": {"solid": "display-p3:0.11,0.11,0.13,1"}}
  ],
  "groups": [
    {"name": "Glyph",
     "layers": [{"image-name": "glyph.svg", "name": "glyph", "glass": true, "opacity": 1,
                 "position": {"scale": 1.0, "translation-in-points": [0, 0]},
                 "fill": {"solid": "extended-gray:1,1"}}],
     "shadow": {"kind": "neutral", "opacity": 0.5},
     "translucency": {"enabled": true, "value": 0.5}}
  ],
  "supported-platforms": {"squares": "shared", "circles": ["watchOS"]}
}
```

Other values seen in real files: `"fill": {"solid": ...}`, `"fill": "automatic"`
(layer), `"automatic-gradient": "extended-srgb:..."`, `"blend-mode": "normal"`,
`"hidden": false`, `"shadow": {"kind": "layer-color"}`. `position.scale` is relative
to the SVG's viewBox in points: a 32-unit SVG needs scale 32 to fill 1024; a
1024 viewBox needs 1.0 (build_icon.py computes it).

Per-appearance art: `image-name-specializations` / `fill-specializations` with
`{"appearance": "dark", "value": ...}`. Verified: the dark fill renders in
ictool and actool emits `UIAppearanceDark` renditions.

## 5. Legacy appiconset (only if needed)

`build_icon.py --appiconset` composes three flat full-bleed 1024 PNGs from the
spec (no glass, no mask: older iOS masks them itself): light, dark (dark fill +
dark art), tinted (grayscale of dark art on black), all opaque, plus `Contents.json` with
`appearances: [{appearance: luminosity, value: dark|tinted}]`, idiom
`universal`, platform `ios`, size `1024x1024`.

## 6. Alternate icons

- Each alternate is its own `.icon` (e.g. `AltIcon-Ember.icon`) in the app target.
- Build settings: `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES = "AltIcon-Ember AltIcon-Slate"`
  and `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS = YES`
  (`wire_xcode.py --alternate` sets both).
- Switch at runtime:
  ```swift
  try await UIApplication.shared.setAlternateIconName("AltIcon-Ember") // nil = primary
  ```
  Guard with `UIApplication.shared.supportsAlternateIcons`. The system shows its
  own alert on change; that is expected.
- For an in-app picker, export a 180px preview per alternate with
  `build_icon.py --png` and display it scaled down.

## 7. watchOS / macOS

- Same `.icon`: `supported-platforms.circles = ["watchOS"]` makes watchOS use a
  circle mask. Preview with `ictool --platform watchOS`. Add the `.icon` to the
  watch app target and set its `ASSETCATALOG_COMPILER_APPICON_NAME`.
- macOS: `squares: "shared"` reuses the iOS art with the macOS shape. macOS icons
  traditionally allow more depth/perspective; check the macOS render.

## 8. Rejection-proofing

- No alpha in any 1024 PNG you upload yourself (`--store` writes a flat opaque one).
- Do not use Apple hardware/product images, SF Symbols as the main mark
  (licensing), or another app's trademarked shapes.
- No UI screenshots, no "Beta"/"Free"/"New" badges, no price.
- Text only if it is the brand mark (≤ ~4 chars), converted to paths.
- Icon must match the app's brand inside the app (App Review 4.1, 2.3.8 metadata accuracy).
