#!/bin/bash
# Start an installed app once per named state and join the pictures side by side.
# Usage: DEVICE=<booted simulator id> looks.sh <bundle id> OUT.png state [state ...]
# The app gets "-look <name>"; read it with UserDefaults.standard.string(forKey: "look").
# A state can carry more launch arguments: "log -empty YES".
# MODE=dark and TEXT=accessibility-large apply to all pictures and are put back afterwards.
# WAIT=<seconds> before each picture, default 2.
set -euo pipefail
if [ $# -lt 3 ] || [ -z "${DEVICE:-}" ]; then sed -n '2,7p' "$0"; exit 2; fi
id=$1; out=$2; shift 2
tmp=$(mktemp -d); mode=""; text=""
finish() {
  [ -z "$mode" ] || xcrun simctl ui "$DEVICE" appearance "$mode" || true
  [ -z "$text" ] || xcrun simctl ui "$DEVICE" content_size "$text" || true
  rm -rf "$tmp"
}
trap finish EXIT
if [ -n "${MODE:-}" ]; then
  mode=$(xcrun simctl ui "$DEVICE" appearance)
  xcrun simctl ui "$DEVICE" appearance "$MODE"
fi
if [ -n "${TEXT:-}" ]; then
  text=$(xcrun simctl ui "$DEVICE" content_size)
  xcrun simctl ui "$DEVICE" content_size "$TEXT"
fi
shots=(); n=0
for state in "$@"; do
  read -r -a words <<< "$state"
  n=$((n + 1))
  xcrun simctl launch --terminate-running-process "$DEVICE" "$id" -look "${words[@]}" >/dev/null
  sleep "${WAIT:-2}"
  xcrun simctl io "$DEVICE" screenshot "$tmp/$n.png" >/dev/null 2>&1
  shots+=("$tmp/$n.png")
done
swift -suppress-warnings "$(dirname "$0")/sheet.swift" "$out" "${shots[@]}"
