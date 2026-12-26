# beck-agent-skills

Agent skills for shipping iOS apps. Each skill is a folder of instructions and
scripts that a coding agent loads when the task calls for it.

| Skill | What it does |
|---|---|
| [`beck-ios-app-design`](skills/beck-ios-app-design) | Designs and builds polished SwiftUI screens: compares three directions as real screens, builds the best one, then uses it and fixes what it finds |
| [`beck-ios-app-icon`](skills/beck-ios-app-icon) | Designs an app icon, renders it with Apple's own renderer, and wires it into your Xcode project |

```bash
npx skills add phanxne/beck-agent-skills
```

---

## beck-ios-app-design

"It works, but it looks like every other app" to screens with an idea of their own.

![A reading tracker made with the skill: main screen, one book, logging pages, dark mode](assets/design-app.png)

<sub>A made-up reading tracker, built in one session from a two-sentence request. Read pages pile up on the left in the color of the cover, and each layer is one sitting. Main screen, one book, logging, dark mode. Source in [`examples/reading-app`](examples/reading-app).</sub>

### What you get

- **Three directions as real screens**, compared side by side before the app is built
- **One visual idea** carried through every screen, in place of a stack of cards
- **One small system** for color, type, spacing, corners and motion
- **Working flows**, tapped through in the simulator: open, add, change, finish, undo
- **The states people forget**: empty, very long names, dark mode, large text
- An honest list of what was not checked

### How a session goes

```text
/beck-ios-app-design an app for the books I'm reading, so I can see how far I am in each one
```

1. **Understand.** It works out the one fact people open the app for. In an existing app it keeps your brand and structure.
2. **Sketch.** Three rough screens with real data. Here the open book won over title bars and hanging bookmarks:

   ![Three directions for the reading tracker](assets/design-sketches.png)

3. **Build.** The core screen first, then the rest from the same system.
4. **Use and polish.** It taps through every flow, records animations to look at them frame by frame, and works through a polish list.

### More things to ask

```text
/beck-ios-app-design my settings screen looks unfinished. polish it, keep the brand
/beck-ios-app-design show me three directions for the home screen and let me pick
/beck-ios-app-design add empty states that match the rest of the app
```

It also starts without the command when you ask for an app or screen design in plain words.

---

## beck-ios-app-icon

"My app still has the blank grid icon" to an icon that builds, in one session.

![Eight app icons made with the skill, one per style](assets/hero.png)

<sub>Eight made-up apps, one per house style: package tracker, habit tracker, writing app, transit, quiz, audio, sleep, creative tool. All rendered with Liquid Glass by Apple's `ictool`. Sources in [`examples/`](examples).</sub>

### What you get

- An **Icon Composer `.icon`** file: Liquid Glass, with light, dark, tinted and clear appearances
- **Three different concepts** to choose from before anything touches your project
- **Real renders**, not mockups: every appearance, down to 29 px
- **Xcode wiring**: target membership and build settings, with a backup of `project.pbxproj`
- **Alternate icons** with the Swift switching code, plus watchOS and macOS
- A **flat 1024 px PNG** for your website or press kit
- A **validator** that catches alpha channels, missing assets and broken SVGs before an upload does

### How a session goes

Ask for what you want:

```text
/beck-ios-app-icon my tea timer app Steep needs an icon
```

1. **Brief.** It reads your project (name, brand colors, current icon), then asks about metaphor, style, color and mood.
2. **Three concepts**, side by side with home screen sizes:

   ![Three icon concepts for a tea timer app](assets/concepts.png)

3. **Refine** the one you pick, checked in all six appearances and at real sizes:

   ![The chosen icon in all appearances and sizes](assets/review.png)

4. **Ship.** It validates, adds the icon to your Xcode target and builds for the simulator.

### Fixing an icon that vanishes in dark mode

```text
/beck-ios-app-icon my icon disappears in dark mode and tinted. fix it without changing light mode
```

Default, Dark and Tinted Dark, before:

![Navy glyph nearly invisible in dark and tinted modes](assets/dark-before.png)

After (the light version is unchanged):

![The same glyph, clearly visible in all three](assets/dark-after.png)

### More things to ask

```text
/beck-ios-app-icon add a Halloween alternate icon with a settings toggle
/beck-ios-app-icon turn design/glyph.svg into an .icon file and hook it up
/beck-ios-app-icon the watch app needs an icon that matches the phone one
/beck-ios-app-icon App Store rejected my icon for having an alpha channel
```

It also starts without the command when you ask about app icons in plain words.

## Requirements

For `beck-ios-app-design`:

- macOS with Xcode and an iOS simulator. The example and scripts are tested with Xcode 27 and iOS 18.6.
- SwiftUI for iOS 17 or later. The design steps also apply to React Native and Flutter, but have not been tested there.
- Tapping through flows needs an agent with a simulator tool. Without one it opens each state from code and says that touch is untested.

For `beck-ios-app-icon`:

- macOS with **Xcode 26 or later** (for `ictool` and Icon Composer files). Tested on Xcode 27.
- Python 3, included with Xcode's command line tools
- Optional: [`resvg`](https://github.com/linebender/resvg) (`brew install resvg`) for faster previews. Without it, a Swift fallback is used.
- Tested with plain Xcode projects, XcodeGen, Expo (SDK 58) and Flutter (3.50)

## Install

With the [`skills` installer](https://github.com/vercel-labs/skills), which supports Claude Code, Codex, Cursor and other agents:

```bash
npx skills add phanxne/beck-agent-skills
```

Or copy it by hand (Claude Code path shown; use your agent's skills folder):

```bash
git clone https://github.com/phanxne/beck-agent-skills
```

```bash
cp -R beck-agent-skills/skills/* ~/.claude/skills/
```

Invoking with a `/` command depends on your agent; asking in plain words works everywhere skills do.

## Make it yours

The taste lives in readable files. Delete what you dislike, add your own, and new
work follows it.

- **App design:** [`references/direction.md`](skills/beck-ios-app-design/references/direction.md) says what makes a direction strong, with example pictures, and [`references/polish.md`](skills/beck-ios-app-design/references/polish.md) is the finishing list.
- **Icons:** [`references/style-guide.md`](skills/beck-ios-app-icon/references/style-guide.md) has eight styles, palettes, SVG rendering techniques and an anti-list.

## Use the scripts without an agent

From a clone of this repo:

```bash
python3 skills/beck-ios-app-icon/scripts/build_icon.py examples/b-sprout/spec.json --out build --png build/icon.png
```

```bash
python3 skills/beck-ios-app-icon/scripts/validate.py build/AppIcon.icon
```

Build the reading tracker and open it in a booted simulator:

```bash
DEVICE=booted skills/beck-ios-app-design/scripts/preview.sh "RootView()" build/reading examples/reading-app/*.swift
```

`preview.py` makes the review sheets and `wire_xcode.py --dry-run` shows what it would change in a project.

## Limits

- App design: drawings are made in code. Photos, characters and detailed illustration have to come from you.
- Icons: art is vector drawn in code. It suits bold, simple icons, not painted or photographic ones.
- `wire_xcode.py` edits plain Xcode projects. XcodeGen, Expo and Flutter are handled through their own config.
- Look at the result before shipping. The icon validator checks the files, not whether the design is good.

## License

[MIT](LICENSE)
