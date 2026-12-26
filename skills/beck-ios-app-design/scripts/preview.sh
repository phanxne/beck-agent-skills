#!/bin/bash
# Build SwiftUI files into a throwaway simulator app, without an Xcode project.
# Usage: preview.sh "WickScreen(secondsPerMinute: 1)" OUT_DIR file.swift [more.swift ...]
# Prints the .app path and its bundle id. Install it with your simulator tool or with
#   xcrun simctl install <udid> <app> && xcrun simctl launch <udid> <bundle id>
# Or set DEVICE=<booted udid> to install and launch it, and SHOT=file.png to take a picture.
set -euo pipefail
if [ $# -lt 3 ]; then sed -n '2,6p' "$0"; exit 2; fi
view=$1; out=$2; shift 2
app="$out/Preview.app"
id="local.preview.$(printf %s "${view%%(*}" | tr -cd A-Za-z0-9)"
mkdir -p "$app"
cat > "$out/PreviewMain.swift" <<SWIFT
import SwiftUI
@main struct PreviewMain: App { var body: some Scene { WindowGroup { $view } } }
SWIFT
cat > "$app/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>$id</string>
<key>CFBundleName</key><string>Preview</string>
<key>CFBundleExecutable</key><string>Preview</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>LSRequiresIPhoneOS</key><true/>
<key>MinimumOSVersion</key><string>17.0</string>
<key>UIDeviceFamily</key><array><integer>1</integer></array>
<key>UILaunchScreen</key><dict/>
</dict></plist>
PLIST
xcrun --sdk iphonesimulator swiftc -swift-version 5 -parse-as-library -enable-bare-slash-regex \
  -target "$(uname -m)-apple-ios17.0-simulator" \
  "$@" "$out/PreviewMain.swift" -o "$app/Preview"
codesign --force --sign - "$app" >/dev/null 2>&1
echo "$app"
echo "$id"
if [ -n "${DEVICE:-}" ]; then
  xcrun simctl install "$DEVICE" "$app"
  xcrun simctl launch --terminate-running-process "$DEVICE" "$id" >/dev/null
  if [ -n "${SHOT:-}" ]; then
    sleep "${WAIT:-4}"
    xcrun simctl io "$DEVICE" screenshot "$SHOT" >/dev/null 2>&1
    sips -Z 1300 "$SHOT" >/dev/null
    echo "$SHOT"
  fi
fi
