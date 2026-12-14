# Icon style guide (house style)

The default look this skill designs toward. These are **principles and
archetypes**, never templates: a new icon must have its own glyph, silhouette
and palette. To make it yours, edit this file: cut the styles you dislike and
add your own palettes and rules.

## Contents
1. What every good icon has in common
2. The eight archetypes (pick one per concept)
3. Color palettes that recur
4. Rendering moves (how depth and material are faked)
5. What is absent (the anti-list)
6. Brief-to-archetype cheat sheet

---

## 1. Shared traits

- **One idea.** A single object, glyph or letter. Never a scene, never two
  competing subjects.
- **Silhouette first.** Squint test: the shape reads as a blob at 29 pt.
  Strong, chunky, rounded forms; thin details only as secondary texture.
- **Big.** The subject fills 60–85% of the canvas, and often runs off an edge on
  purpose. Cropping creates scale and confidence.
- **Few hues.** Background hue + subject hue + one accent. Lighting adds tints,
  not new colors.
- **Soft studio light from top.** Highlights top/top-left, shade at bottom,
  soft contact shadow under objects. Never harsh black drop shadows.
- **Rounded everything.** Corner radii on glyph strokes, pill shapes, squircles
  inside the squircle. Sharp corners appear only for deliberate brutal/type icons.
- **Craft is visible.** Specular rims, subtle inner gradients, glass edges.
  Even flat marks are perfectly balanced and optically centered.

## 2. Archetypes

### A. Hero object (tactile, toy-like realism)
A single real-world object rendered like a premium 3D toy: soft materials,
rounded bevels, gentle studio lighting, often seen straight-on.
Use when the app maps cleanly to a physical tool or object.
Rules: object is the whole icon; background is a flat or gently graded field in
a color that complements the object; slight perspective at most; one material
story (paper, metal, plastic, glass), not five.

### B. Frosted glass glyph on saturated field (Liquid Glass native)
A simple symbolic glyph made of translucent, milky glass with a bright rim
highlight, sitting on a vivid single-hue gradient.
This is the most native style for iOS 26+; it maps directly to Icon Composer
layers (glyph layer with `glass: true` over a gradient fill).
Rules: background = one hue, top-lighter linear gradient. Glyph = white or
tinted-white with 60–90% opacity look, a 1–3% brighter rim, soft inner shadow.

### C. Bold mono glyph on white
Heavy black (or near-black) glyph, sculpted with subtle bevel or soft
shadow, on clean white or warm off-white.
Use for tools, writing, productivity, AI.
Rules: one accent color max (orange, red, blue) used on a tiny element;
glyph slightly 3D (inner gradient black→charcoal, soft highlight edge) so it
does not feel like a favicon.

### D. Flat brand field + one white mark
Fully saturated flat background, single white (or cream) symbol, zero texture.
Use when the app needs a strong brand mark more than an illustration.
Rules: the mark must be ownable and geometric; background hue must be
distinctive in a home screen grid (avoid default iOS blue unless the mark is
very strong).

### E. Expressive type
The icon is lettering: custom, chunky, playful or editorial.
Rules: 1–3 characters, never a full word unless it is very short and the type
itself is the art. Letterforms custom-drawn as SVG paths, never a system font
dropped in.

### F. Dark premium
Near-black squircle, glowing or metallic subject, cinematic.
Use for pro tools, camera, audio, dev tools, finance.
Rules: background not pure #000; use #0E0F12–#1C1D22 with a faint top glow.
Subject carries the only light. Rim highlight on the squircle edge.

### G. Character / mascot
A friendly face or creature, minimal features (two eyes, maybe a mouth).
Rules: features are 2–3 simple shapes; character fills the icon; expression
is the hook. Works great combined with B (glass body) or A (toy).

### H. Iridescent / chromatic light
Holographic, chrome or prism gradients as the main material.
Rules: keep the shape dead simple; the material does the talking. Use on
black or white only.

## 3. Recurring palettes

- **Hot orange field:** #FF7A00→#FF5A00.
- **Cobalt/electric blue:** #1E6BFF→#0A4BFF.
- **Violet/lavender:** #8B5CF6→#6D28D9, #A99BF5.
- **Sky glass blue:** #7CC4FF→#3D8BFF.
- **Lime/acid:** #D7FF00, #C8F560.
- **Signal red:** #FF2D2D→#E00000.
- **Paper/kraft:** #E9C9A0, #C9965F.
- **Off-white:** #F6F4F0, #FAFAF8 with charcoal #1A1A1A glyph.
- **Charcoal:** #141518 with one glowing accent.
- **Mint/green brand:** #00D18C, #1DB954, #22C55E.

## 4. Rendering moves (SVG translation)

| Effect | SVG recipe |
|---|---|
| Studio top light on background | `linearGradient` y1=0→y2=1, top 6–10% lighter than bottom |
| Glass glyph | white fill at 0.55–0.8 opacity + `linearGradient` top white→bottom tint, plus 2–4px stroke white at 0.6 opacity on top edge (mask to top half) |
| Soft contact shadow | ellipse under object, `feGaussianBlur` stdDeviation 18–30, black 0.18–0.28 |
| Specular highlight | narrow white ellipse/path, opacity 0.35–0.6, blur 4–8 |
| Bevel on mono glyph | duplicate glyph, offset 0,6, darker; top copy with gradient #3A3A3A→#111 |
| Inner shadow | glyph clipped copy with `feOffset` + `feGaussianBlur` + `feComposite operator="arithmetic"` |
| Iridescence | 4–6 stop `linearGradient` (pink #FF8AD8, cyan #7DF9FF, yellow #FFF27A, violet #A78BFA) rotated 30–45°, plus white specular |
| Grain (rare, for warmth) | `feTurbulence` baseFrequency 0.9, numOctaves 2, opacity 0.06 blended over |

Keep filters modest: resvg renders all of the above, but Icon Composer layers
should stay clean shapes (glass/shadow are added by the system there).

## 5. Anti-list (avoid all of these)

- Screenshots of the app UI shrunk into the icon.
- Generic stock metaphors with no twist (plain gear, plain chat bubble, plain
  dollar sign) unless executed as a premium object or glass glyph.
- More than one focal point.
- Thin hairline strokes as the main shape.
- Words longer than ~4 letters (unless the type is the art).
- Busy multi-color gradients on the background behind a busy glyph.
- Hard black outer drop shadows, bevel-and-emboss 2010 look, lens flares.
- Default system-blue square with a white SF Symbol.

## 6. Brief → archetype cheat sheet

| App kind | Strong first choices |
|---|---|
| Camera / photo | A (camera object), F (lens), H (chromatic) |
| Productivity / tasks / notes | B (glass glyph), C (mono glyph), E (type) |
| AI assistant / dictation | C, F, H, G (blob character) |
| Finance / budget / crypto | A (coin, receipt), D (brand mark), F |
| Health / fitness / sleep | B, G, H (sunrise rings) |
| Tracker (packages, habits, shows) | A (box, TV), B |
| Social / events | H, E, G |
| Dev tools / utilities | F, C, A (LED, CLI) |
| Travel / transit | A (suitcase, plane), D (route mark) |
| Kids / games | G, A (toy objects) |
