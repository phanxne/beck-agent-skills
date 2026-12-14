---
name: beck-ios-app-icon
description: Design, draw, export and ship iOS app icons end to end. Runs a short design brief, draws icon concepts as layered SVG, builds an Icon Composer .icon bundle (Liquid Glass, light/dark/tinted/clear), renders real previews with Apple's ictool, wires the icon into the Xcode project (build settings, alternate icons, watchOS/macOS) and validates it for the App Store. Use this skill whenever the user wants a new app icon, a redesign (including "redo the logo on the home screen"), icon variants, an alternate/seasonal icon, a dark or tinted icon, an Icon Composer file, an AppIcon asset, an App Store 1024 marketing icon, or says their icon looks bad, generic, blurry or wrong on the home screen, even if they don't say "skill" or "Icon Composer". Also use for iPadOS, watchOS and macOS app icons built from the same art.
---

# iOS app icon

Make an icon the user would be proud of and get it
building in their project. Five phases: setup → brief → concepts → refine →
ship. Do not skip the brief or the previews: icon work is judged by eye, and
the user should see real renders before anything touches their project.

`SKILL_DIR` below means this skill's folder.

## Bundled resources

| File | Use |
|---|---|
| `references/style-guide.md` | House style: 8 archetypes, palettes, SVG rendering moves, anti-list. Read before the brief. |
| `references/specs.md` | Canvas, safe zones, appearances, icon.json schema, alternates, watch/mac, rejection rules. Read before drawing. |
| `references/xcode-integration.md` | Wiring for plain Xcode, XcodeGen, Expo/RN, Flutter + build verification. Read before shipping. |
| `scripts/build_icon.py` | spec.json + layer SVGs → `NAME.icon`; `--png` real glass render; `--store` flat opaque 1024; `--renders` all renditions; `--appiconset` legacy set. |
| `scripts/preview.py` | Review sheets: one icon in 6 appearances + real sizes, or N concepts side by side. |
| `scripts/validate.py` | Pre-ship checks (assets, SVG hygiene, ictool, actool, alpha, size). |
| `scripts/wire_xcode.py` | Adds the `.icon` to an Xcode target and sets build settings (primary or `--alternate`). |
| `scripts/render_svg.swift`, `scripts/flatten_png.swift` | No-install fallbacks used by the scripts. |

## Phase 0: setup check

```bash
command -v resvg || echo "resvg missing (brew install resvg; scripts fall back to Swift)"
ls "/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool"
xcodebuild -version | head -1
```

ictool ships with Xcode 26+. Without it you can still draw and preview flat
SVG concepts, but cannot build `.icon` renders; tell the user.

## Phase 1: context, then brief

First learn the app without asking: name, what it does, audience, existing
brand colors (asset catalog color sets, theme/Color extension files, website
in README), current icon (look at it). Then read `references/style-guide.md`.

Ask the brief in one round (AskUserQuestion, up to 4 questions), each with your
recommended answer first, grounded in what you learned:

1. **Metaphor**: 3 candidate subjects specific to this app (not generic: "a
   coffee bean with a stopwatch notch", not "a coffee cup").
2. **Archetype**: 2–3 from the style guide that fit the app kind (cheat sheet
   in section 6), described in plain words.
3. **Color**: 2–3 palettes from the guide or the app's brand.
4. **Mood**: e.g. playful toy / calm glass / bold graphic / dark premium.

If the user already gave a clear direction, skip the questions they answered.

## Phase 2: three concepts

Work in `design/app-icon/` at the project root (source art is worth keeping in
the repo). Make three genuinely different concepts (different metaphor or
archetype, not three colorways), each in its own folder:

```
design/app-icon/concept-a/spec.json
design/app-icon/concept-a/glyph.svg        # one SVG per layer
```

Drawing rules (details in `references/specs.md` and style-guide section 4):
- Every layer SVG: `viewBox="0 0 1024 1024"`, transparent, art only, no mask
  shape, no `<text>` (draw letters as paths), no embedded rasters.
- Background color/gradient goes in `spec.json` `fill`, not in a layer.
- Split parts that should float at different depths into groups (front group
  first). Typical: `Glyph` group (glass) over an optional `Base` group.
- Glass archetypes (B, glass-bodied G): draw flat solid white/tinted shapes and
  let `glass: true` add the material. Hand-painted gradients fight the glass.
- Object/toy archetypes (A, F, H): draw the shading in SVG (gradients,
  highlights), set `glass: false`, `translucency: null`, keep `shadow: neutral`.
- Big subject (60–85% of canvas), one focal point, ≤3 hues, top light.
- Give each concept a dark fill; add `dark_svg`/`dark_fill` if the glyph is dark,
  and `tinted_fill` if the glyph turns muddy in the tinted preview.

Build and compare:

```bash
for c in a b c; do
  python3 SKILL_DIR/scripts/build_icon.py design/app-icon/concept-$c/spec.json \
    --out design/app-icon/concept-$c/out --png design/app-icon/concept-$c/out/glass.png
done
python3 SKILL_DIR/scripts/preview.py --concepts design/app-icon/concept-{a,b,c}/out/glass.png \
  --labels "A · name" "B · name" "C · name" --out design/app-icon/concepts.png
```

Look at `concepts.png` yourself (Read it) and fix anything that fails the
style-guide anti-list or reads poorly at 29px before showing the user. Then
show it (SendUserFile with display render) with one line per concept on the
idea behind it, and ask which to take forward (or what to mix).

## Phase 3: refine the chosen concept

```bash
python3 SKILL_DIR/scripts/build_icon.py design/app-icon/concept-b/spec.json \
  --out design/app-icon/final --renders
python3 SKILL_DIR/scripts/preview.py design/app-icon/final/renders \
  --out design/app-icon/review.png --title "AppName icon"
```

Check every rendition in `review.png` before showing it:
- **Dark / TintedDark / Clear**: glyph still distinct? If it vanishes, raise
  glyph-vs-fill luminance contrast or add a dark specialization.
- **29/40px**: silhouette readable, no mush of fine detail.
- **watchOS circle**: nothing important clipped.
Iterate on user feedback; change one thing at a time so they can compare.

## Phase 4: ship

1. Name the final bundle as the asset name (`"name": "AppIcon"`) and rebuild into
   `design/app-icon/final/` with `--store design/app-icon/final/AppStore-1024.png` (flat, opaque: for the website, press kit, or App Store Connect if it asks; Xcode 26+ builds embed the store icon from the `.icon` themselves).
2. `python3 SKILL_DIR/scripts/validate.py design/app-icon/final/AppIcon.icon --marketing design/app-icon/final/AppStore-1024.png --min-ios <deployment target>`. Fix every FAIL.
3. Wire it in per `references/xcode-integration.md` (detect plain Xcode vs
   XcodeGen vs Expo vs Flutter). For plain Xcode, run `wire_xcode.py --dry-run`
   first and show the plan; it backs up `project.pbxproj` and moves a
   same-named `.appiconset` to `.icon-backup/`.
4. Build for the simulator (background) and confirm the app bundle contains
   the AppIcon files. If the user wants, install and screenshot the home screen.
5. Legacy `.appiconset` only when the project builds with Xcode < 26 or a
   non-Xcode tool needs PNGs (`--appiconset`). A `.icon` alone already
   produces the pre-iOS-26 fallbacks; two assets with one name conflict.

### Alternate icons
Each alternate is its own spec with a distinct `name` (e.g. `AltIcon-Ember`),
built and validated like the primary, wired with `wire_xcode.py --alternate`.
Offer the Swift snippet from `references/specs.md` section 6 and a small
picker preview per alternate.

### watchOS / macOS
Add `"platforms": ["iOS","watchOS","macOS"]` to the spec; previews then include
the circle and Mac renders. Wire the same `.icon` into the watch target with
`--target`.

## Originality

Use the style guide's principles (scale, material, palette logic,
cropping). Never copy a recognizable glyph, layout or color+shape combo
from a real app. If a concept starts to look like a specific
existing icon, change the metaphor.
