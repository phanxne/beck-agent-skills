#!/usr/bin/env python3
"""Validate an .icon bundle (and optional .appiconset / marketing PNG) before shipping.

Usage:
    validate.py path/AppIcon.icon [--appiconset path/AppIcon.appiconset] [--marketing icon-1024.png]
                [--min-ios 17.0]

Checks:
  .icon       icon.json parses; every referenced asset exists; SVG viewBox is square;
              no <text> elements (fonts are not embedded); no raster <image> inside SVG;
              ictool renders every iOS rendition; actool compiles it (also builds the
              pre-iOS-26 fallback images) with no errors.
  appiconset  Contents.json parses; each PNG is 1024x1024; light image has no alpha.
  marketing   1024x1024, no alpha, sRGB or Display P3.
Exit code 1 when any check fails.
"""
import argparse
import json
import os
import re
import subprocess
import sys
import tempfile

ICTOOL = ("/Applications/Xcode.app/Contents/Applications/Icon Composer.app/"
          "Contents/Executables/ictool")
fails, warns = [], []


def sips(path, *keys):
    out = subprocess.run(["sips", *sum([["-g", k] for k in keys], []), path],
                         capture_output=True, text=True).stdout
    return dict(re.findall(r"^\s+(\w+): (.+)$", out, re.M))


def check_png(path, need_opaque, label):
    if not os.path.exists(path):
        fails.append(f"{label}: missing {path}")
        return
    info = sips(path, "pixelWidth", "pixelHeight", "hasAlpha", "space", "profile")
    if (info.get("pixelWidth"), info.get("pixelHeight")) != ("1024", "1024"):
        fails.append(f"{label}: {os.path.basename(path)} is {info.get('pixelWidth')}x{info.get('pixelHeight')}, need 1024x1024")
    if need_opaque and info.get("hasAlpha") == "yes":
        fails.append(f"{label}: {os.path.basename(path)} has an alpha channel; App Store rejects it")
    prof = info.get("profile", "")
    if prof and not any(p in prof for p in ("sRGB", "P3", "Display")):
        warns.append(f"{label}: color profile {prof!r}; use sRGB or Display P3")


def check_icon(bundle, min_ios):
    jpath = os.path.join(bundle, "icon.json")
    try:
        doc = json.load(open(jpath))
    except Exception as e:
        fails.append(f"icon.json: {e}")
        return
    names = set()
    for g in doc.get("groups", []):
        for layer in g.get("layers", []):
            if "image-name" in layer:
                names.add(layer["image-name"])
            for s in layer.get("image-name-specializations", []):
                names.add(s["value"])
    if not names:
        fails.append("icon.json: no layers")
    if len(doc.get("groups", [])) > 4:
        warns.append("more than 4 groups; Icon Composer supports up to 4")
    for n in names:
        p = os.path.join(bundle, "Assets", n)
        if not os.path.exists(p):
            fails.append(f"asset missing: Assets/{n}")
            continue
        if n.endswith(".svg"):
            s = open(p, encoding="utf-8").read()
            m = re.search(r'viewBox="\s*[-\d.]+[\s,]+[-\d.]+[\s,]+([\d.]+)[\s,]+([\d.]+)', s)
            if not m:
                warns.append(f"{n}: no viewBox")
            elif abs(float(m.group(1)) - float(m.group(2))) > 0.01:
                fails.append(f"{n}: viewBox not square ({m.group(1)}x{m.group(2)})")
            if "<text" in s:
                fails.append(f"{n}: contains <text>; convert lettering to paths")
            if "<image" in s:
                warns.append(f"{n}: embeds a raster <image>; keep layers vector")
            if re.search(r"<filter", s):
                warns.append(f"{n}: uses SVG filters; Icon Composer may ignore them (let glass/shadow do depth)")

    if os.path.exists(ICTOOL):
        with tempfile.TemporaryDirectory() as td:
            for rend in ["Default", "Dark", "TintedLight", "TintedDark", "ClearLight", "ClearDark"]:
                out = os.path.join(td, f"{rend}.png")
                r = subprocess.run([ICTOOL, bundle, "--export-image", "--output-file", out,
                                    "--platform", "iOS", "--rendition", rend, "--width", "256",
                                    "--height", "256", "--scale", "1"], capture_output=True, text=True)
                if r.returncode or not os.path.exists(out):
                    fails.append(f"ictool {rend}: {r.stderr.strip() or 'no output'}")
    else:
        warns.append("ictool not found (needs Xcode 26+); skipped render check")

    with tempfile.TemporaryDirectory() as td:
        name = os.path.splitext(os.path.basename(bundle))[0]
        r = subprocess.run(["xcrun", "actool", bundle, "--compile", td, "--platform", "iphoneos",
                            "--minimum-deployment-target", min_ios, "--app-icon", name,
                            "--target-device", "iphone", "--target-device", "ipad",
                            "--output-partial-info-plist", os.path.join(td, "p.plist"),
                            "--errors", "--warnings"], capture_output=True, text=True)
        for kind in ("error", "warning"):
            for m in re.finditer(rf"<key>com.apple.actool.{kind}s</key>(.*?)</array>", r.stdout, re.S):
                for msg in re.findall(r"<string>(.*?)</string>", m.group(1)):
                    (fails if kind == "error" else warns).append(f"actool {kind}: {msg}")
        if r.returncode:
            fails.append(f"actool exit {r.returncode}: {r.stderr.strip()[:300]}")
        elif not os.path.exists(os.path.join(td, "Assets.car")):
            fails.append("actool produced no Assets.car")


def check_appiconset(aset):
    try:
        c = json.load(open(os.path.join(aset, "Contents.json")))
    except Exception as e:
        fails.append(f"appiconset Contents.json: {e}")
        return
    for im in c.get("images", []):
        if "filename" not in im:
            continue
        dark_or_tint = any(a.get("value") in ("dark", "tinted") for a in im.get("appearances", []))
        check_png(os.path.join(aset, im["filename"]), not dark_or_tint, "appiconset")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("icon")
    ap.add_argument("--appiconset")
    ap.add_argument("--marketing")
    ap.add_argument("--min-ios", default="17.0")
    a = ap.parse_args()
    check_icon(os.path.abspath(a.icon.rstrip("/")), a.min_ios)
    if a.appiconset:
        check_appiconset(os.path.abspath(a.appiconset))
    if a.marketing:
        check_png(os.path.abspath(a.marketing), True, "marketing")
    for w in warns:
        print("WARN ", w)
    for f in fails:
        print("FAIL ", f)
    print("PASS" if not fails else f"{len(fails)} failure(s)")
    sys.exit(1 if fails else 0)


if __name__ == "__main__":
    main()
