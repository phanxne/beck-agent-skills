# Wiring the icon into a project

Detect the project type first:

```bash
ls *.xcodeproj project.yml Package.swift app.json app.config.* pubspec.yaml 2>/dev/null
```

## A. Plain Xcode project (groups or synchronized folders)

```bash
python3 SKILL_DIR/scripts/wire_xcode.py --project App.xcodeproj --icon out/AppIcon.icon --dry-run
python3 SKILL_DIR/scripts/wire_xcode.py --project App.xcodeproj --icon out/AppIcon.icon
```

- Prints its plan first; run `--dry-run` and show the plan before writing.
- Writes `project.pbxproj.bak` next to the project file.
- Safe to rerun. For a watch app, run it again with `--target`.
- Adds a `folder.iconcomposer.icon` file reference + Resources entry (classic
  groups), or just copies into a synchronized folder (Xcode 16+).
- Sets `ASSETCATALOG_COMPILER_APPICON_NAME`. With `--alternate`, appends to
  `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` and sets
  `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS = YES`.
- Moves a same-named `.appiconset` out of Assets.xcassets to `.icon-backup/`.
- Multiple app targets: pass `--target`.

## B. XcodeGen (project.yml)

The `.xcodeproj` is generated; edits to it are lost. Tested with XcodeGen 2.49.1:

1. Copy `AppIcon.icon` into the target's source folder (next to Assets.xcassets).
   XcodeGen picks it up as a resource (`wrapper.icon`) on its own when that
   folder is in `sources`.
2. Move any same-named `.appiconset` out of the asset catalog (to `.icon-backup/`).
3. Ensure `project.yml` target settings contain
   `ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon` (and for alternates
   `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES: "AltIcon-A AltIcon-B"`,
   `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS: YES`).
4. `xcodegen generate`, then grep the pbxproj for `AppIcon.icon in Resources`.

## C. Expo / React Native

- Expo SDK 54+: `app.json` → `"ios": {"icon": "./assets/AppIcon.icon"}` accepts an
  Icon Composer bundle; run `npx expo prebuild` (or the next EAS build) to apply.
  Older SDKs: point `ios.icon` at the flattened 1024 PNG from `--store`.
  Tested with Expo SDK 58. If `pod install` crashes, set `LANG=en_US.UTF-8`.
- Bare React Native: treat `ios/App.xcodeproj` as case A.

## D. Flutter

`ios/Runner.xcodeproj` is case A (target `Runner`). If the project uses
`flutter_launcher_icons`, it regenerates `AppIcon.appiconset` on each run; remove
that config for iOS or it will fight the `.icon`. Tested with Flutter 3.50.

## Verify (always)

```bash
xcodebuild -project App.xcodeproj -scheme App -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/iconcheck \
  CODE_SIGNING_ALLOWED=NO build -quiet
APP=$(find /tmp/iconcheck/Build/Products -name "*.app" -maxdepth 2 | head -1)
ls "$APP" | grep AppIcon            # AppIcon60x60@2x.png etc. present
/usr/libexec/PlistBuddy -c "Print :CFBundleIcons" "$APP/Info.plist"
```

Run the build in the background; it can take minutes. `-quiet` may print
"error: the following command failed with exit code 0" lines that are noise;
trust the exit status and the bundle contents. For a visual check, install on a
simulator and screenshot the home screen.
