# beck-agent-skills

Agent skills for shipping iOS apps. Each skill is a folder of instructions and
scripts that a coding agent loads when the task calls for it.

| Skill | What it does |
|---|---|
| [`beck-ios-app-icon`](skills/beck-ios-app-icon) | Designs an app icon, renders it with Apple's own renderer, and wires it into your Xcode project |

```bash
npx skills add phanxne/beck-agent-skills
```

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

- macOS with **Xcode 26 or later** (for `ictool` and Icon Composer files). Tested on Xcode 27.
- Python 3, included with Xcode's command line tools
- Optional: [`resvg`](https://github.com/linebender/resvg) (`brew install resvg`) for faster previews. Without it, a Swift fallback is used.

Tested with plain Xcode projects, XcodeGen, Expo (SDK 58) and Flutter (3.50).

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
cp -R beck-agent-skills/skills/beck-ios-app-icon ~/.claude/skills/
```

Invoking with `/beck-ios-app-icon` depends on your agent; asking in plain words works everywhere skills do.

## Make it yours

The design taste lives in one readable file,
[`references/style-guide.md`](skills/beck-ios-app-icon/references/style-guide.md):
eight styles, palettes, SVG rendering techniques and an anti-list. Delete what
you dislike, add your own, and new concepts follow it.

## Use the scripts without an agent

From a clone of this repo:

```bash
python3 skills/beck-ios-app-icon/scripts/build_icon.py examples/b-sprout/spec.json --out build --png build/icon.png
```

```bash
python3 skills/beck-ios-app-icon/scripts/validate.py build/AppIcon.icon
```

`preview.py` makes the review sheets and `wire_xcode.py --dry-run` shows what it would change in a project.

## Limits

- Art is vector drawn in code. It suits bold, simple icons, not painted or photographic ones.
- `wire_xcode.py` edits plain Xcode projects. XcodeGen, Expo and Flutter are handled through their own config.
- Look at the result before shipping. The validator checks the files, not whether the design is good.

## License

[MIT](LICENSE)
