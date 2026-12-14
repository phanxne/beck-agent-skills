#!/usr/bin/env python3
"""Build an Icon Composer .icon bundle (and optional AppIcon.appiconset) from a spec.

Usage:
    build_icon.py spec.json --out DIR [--png glass.png] [--store flat.png] [--renders] [--appiconset]

Spec (JSON), paths relative to the spec file:
{
  "name": "AppIcon",                       # bundle name -> AppIcon.icon / AppIcon.appiconset
  "fill":  {"light": ["#5AA9FF", "#1E5BFF"],   # 1 color = solid, 2 = top->bottom gradient
            "dark":  ["#1C1D22", "#0E0F12"],   # optional dark-appearance fill
            "tinted": "#FFFFFF"},              # optional tinted/clear-mode fill (luminance only)
  "groups": [                               # FRONT group first, back group last
    {"name": "Glyph",
     "layers": [{"svg": "glyph.svg", "glass": true,
                 "dark_svg": "glyph-dark.svg",     # optional per-appearance art
                 "fill": "#FFFFFF",                 # optional: recolor layer to solid
                 "dark_fill": "#E8E8EA",            # optional dark recolor (works without fill)
                 "tinted_fill": "#FFFFFF",          # optional tinted/clear recolor; only its
                                                    # brightness matters, the OS adds the hue
                 "opacity": 1.0, "scale": 1.0, "offset": [0, 0]}],   # +x right, +y down
     "shadow": "neutral",          # neutral | layer-color | none
     "translucency": 0.5,          # 0..1, or null to disable
     "specular": true}
  ],
  "platforms": ["iOS", "macOS", "watchOS"]
}

Layer SVGs are drawn on a 1024x1024 canvas (viewBox="0 0 1024 1024"), transparent
background, art only. scale 1.0 + offset [0,0] = art lands exactly where drawn.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys

ICTOOL = ("/Applications/Xcode.app/Contents/Applications/Icon Composer.app/"
          "Contents/Executables/ictool")
ICON_SVG_CANVAS = 1024.0


def color(hex_str):
    h = str(hex_str).lstrip("#")
    if len(h) in (3, 4):
        h = "".join(c * 2 for c in h)
    if len(h) not in (6, 8) or any(c not in "0123456789abcdefABCDEF" for c in h):
        sys.exit(f"bad color {hex_str!r}: use #RGB, #RRGGBB or #RRGGBBAA")
    if len(h) == 6:
        h += "FF"
    r, g, b, a = (int(h[i:i + 2], 16) / 255 for i in range(0, 8, 2))
    return f"display-p3:{r:.5f},{g:.5f},{b:.5f},{a:.5f}"


def css_color(hex_str):
    color(hex_str)  # same validation as the .icon
    return "#" + str(hex_str).lstrip("#")


def fill_value(colors):
    if isinstance(colors, str):
        colors = [colors]
    if len(colors) == 1:
        return {"solid": color(colors[0])}
    return {
        "linear-gradient": [color(c) for c in colors[:2]],
        "orientation": {"start": {"x": 0.5, "y": 0}, "stop": {"x": 0.5, "y": 0.7}},
    }


def specialized(conv, light, dark=None, tinted=None):
    """Return {"fill": v} or {"fill-specializations": [...]}; {} when nothing set.
    A specialization without a default entry is valid: unset appearances keep the art."""
    if dark is None and tinted is None:
        return {"fill": conv(light)} if light is not None else {}
    entries = []
    if light is not None:
        entries.append({"value": conv(light)})
    if dark is not None:
        entries.append({"appearance": "dark", "value": conv(dark)})
    if tinted is not None:
        entries.append({"appearance": "tinted", "value": conv(tinted)})
    return {"fill-specializations": entries}


def svg_scale(svg_path):
    """Icon Composer sizes SVGs by their viewBox in points. Our canvas is 1024."""
    import re
    head = open(svg_path, encoding="utf-8").read(4000)
    m = re.search(r'viewBox="\s*[-\d.]+[\s,]+[-\d.]+[\s,]+([\d.]+)[\s,]+([\d.]+)', head)
    if not m:
        return 1.0
    return ICON_SVG_CANVAS / float(m.group(1))


def check_sources(spec, base):
    """Every layer file exists, and no two different files share an asset name."""
    seen = {}
    for g in spec["groups"]:
        for layer in g["layers"]:
            for key in ("svg", "dark_svg"):
                if not layer.get(key):
                    if key == "svg":
                        sys.exit("every layer needs an \"svg\"")
                    continue
                path = os.path.realpath(os.path.join(base, layer[key]))
                if not os.path.isfile(path):
                    sys.exit(f"layer file not found: {path}")
                other = seen.setdefault(os.path.basename(path).lower(), path)
                if other != path:
                    sys.exit(f"two layer files named {os.path.basename(path)!r}; rename one")


def build_icon(spec, base, out_dir):
    name = spec.get("name", "AppIcon")
    if os.path.basename(name) != name or name in ("", ".", ".."):
        sys.exit(f"bad icon name {name!r}")
    if not spec.get("groups") or not all(g.get("layers") for g in spec["groups"]):
        sys.exit("spec needs at least one group, each with at least one layer")
    check_sources(spec, base)
    final = os.path.join(out_dir, f"{name}.icon")
    bundle = final + ".new"  # swap in at the end, so a failure keeps the old icon
    shutil.rmtree(bundle, ignore_errors=True)
    assets = os.path.join(bundle, "Assets")
    os.makedirs(assets)

    doc = {}
    fills = spec.get("fill", {})
    spec_fill = specialized(fill_value, fills.get("light"), fills.get("dark"), fills.get("tinted"))
    if spec_fill:
        doc.update(spec_fill)

    groups = []
    for gi, g in enumerate(spec["groups"]):
        layers = []
        for li, layer in enumerate(g["layers"]):
            src = os.path.join(base, layer["svg"])
            img_name = os.path.basename(src)
            shutil.copy(src, os.path.join(assets, img_name))
            entry = {
                "image-name": img_name,
                "name": os.path.splitext(img_name)[0],
                "glass": bool(layer.get("glass", False)),
                "opacity": layer.get("opacity", 1.0),
                "position": {
                    "scale": svg_scale(src) * layer.get("scale", 1.0),
                    "translation-in-points": layer.get("offset", [0, 0]),  # +y is down
                },
            }
            if layer.get("dark_svg"):
                dsrc = os.path.join(base, layer["dark_svg"])
                dname = os.path.basename(dsrc)
                shutil.copy(dsrc, os.path.join(assets, dname))
                entry["image-name-specializations"] = [
                    {"value": img_name},
                    {"appearance": "dark", "value": dname},
                ]
                del entry["image-name"]
            solid = lambda c: {"solid": color(c)}
            entry.update(specialized(solid, layer.get("fill"), layer.get("dark_fill"),
                                     layer.get("tinted_fill")))
            layers.append(entry)
        group = {"name": g.get("name", f"Group {gi + 1}"), "layers": layers}
        shadow = g.get("shadow", "neutral")
        if shadow == "chromatic":  # Icon Composer calls this layer-color
            shadow = "layer-color"
        if shadow != "none":
            group["shadow"] = {"kind": shadow, "opacity": g.get("shadow_opacity", 0.5)}
        t = g.get("translucency", 0.5)
        group["translucency"] = {"enabled": t is not None, "value": t if t is not None else 0.5}
        if g.get("specular") is False:
            group["specular"] = False
        groups.append(group)
    doc["groups"] = groups

    plats = spec.get("platforms", ["iOS"])
    sp = {"squares": "shared"}
    if "watchOS" in plats:
        sp["circles"] = ["watchOS"]
    doc["supported-platforms"] = sp

    with open(os.path.join(bundle, "icon.json"), "w") as f:
        json.dump(doc, f, indent=2)
    shutil.rmtree(final, ignore_errors=True)
    os.rename(bundle, final)
    return final


def ictool_export(bundle, out_png, rendition="Default", platform="iOS", size=1024):
    if not os.path.exists(ICTOOL):
        sys.exit("ictool not found: install Xcode 26+ (Icon Composer ships inside it).")
    cmd = [ICTOOL, bundle, "--export-image", "--output-file", out_png,
           "--platform", platform, "--rendition", rendition,
           "--width", str(size), "--height", str(size), "--scale", "1"]
    if rendition == "TintedLight":
        cmd += ["--tint-color", "0.6", "--tint-strength", "0.75"]
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0 or not os.path.exists(out_png):
        sys.exit(f"ictool failed for {rendition}: {r.stderr.strip() or r.stdout.strip()}")
    return out_png


def flatten_opaque(png, bg="#000000"):
    """Strip alpha losslessly (App Store and legacy light icons must be opaque)."""
    here = os.path.dirname(os.path.abspath(__file__))
    subprocess.run(["swift", os.path.join(here, "flatten_png.swift"), png, png, bg],
                   capture_output=True, check=True)


def render_svg(svg_text, out_png, size=1024):
    import tempfile
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False) as f:
        f.write(svg_text)
        tmp = f.name
    try:
        if shutil.which("resvg"):
            subprocess.run(["resvg", "-w", str(size), "-h", str(size), tmp, out_png], check=True)
        else:
            here = os.path.dirname(os.path.abspath(__file__))
            subprocess.run(["swift", os.path.join(here, "render_svg.swift"), tmp, out_png, str(size)],
                           check=True, capture_output=True)
    finally:
        os.remove(tmp)


def compose_flat(spec, base, appearance="light", tinted=False):
    """Full-bleed square SVG: fill + layers back-to-front, no glass, no mask.
    Used for legacy appiconset images and the App Store / web 1024 PNG."""
    import base64
    import re
    fills = spec.get("fill", {})
    colors = fills.get("dark" if appearance == "dark" and "dark" in fills else "light", ["#000000"])
    if isinstance(colors, str):
        colors = [colors]
    if tinted:
        colors = ["#000000"]
    colors = [css_color(c) for c in colors]
    stops = "".join(f'<stop offset="{i / max(len(colors) - 1, 1) * 0.7:.2f}" stop-color="{c}"/>'
                    for i, c in enumerate(colors[:2]))
    defs = [f'<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">{stops}</linearGradient>']
    body = ['<rect width="1024" height="1024" fill="url(#bg)"/>']
    n = 0
    for g in reversed(spec["groups"]):
        for layer in reversed(g["layers"]):
            src = layer.get("dark_svg") if appearance == "dark" and layer.get("dark_svg") else layer["svg"]
            uri = "data:image/svg+xml;base64," + base64.b64encode(open(os.path.join(base, src), "rb").read()).decode()
            color = layer.get("fill")
            if appearance == "dark" and layer.get("dark_fill"):
                color = layer["dark_fill"]
            if tinted and layer.get("tinted_fill"):
                color = layer["tinted_fill"]
            scale = layer.get("scale", 1.0)
            dx, dy = layer.get("offset", [0, 0])
            tx, ty = 512 - 512 * scale + dx, 512 - 512 * scale + dy
            attrs = f'opacity="{layer.get("opacity", 1.0)}" transform="translate({tx} {ty}) scale({scale})"'
            filt = ""
            if color:
                color = css_color(color)
                n += 1
                defs.append(f'<filter id="f{n}"><feFlood flood-color="{color}"/>'
                            f'<feComposite in2="SourceAlpha" operator="in"/></filter>')
                filt = f' filter="url(#f{n})"'
            body.append(f'<g {attrs}{filt}><image href="{uri}" width="1024" height="1024"/></g>')
    inner = "".join(body)
    if tinted:  # luminance-only art on black; the OS applies the user's tint
        defs.append('<filter id="gray"><feColorMatrix type="saturate" values="0"/></filter>')
        inner = f'<g filter="url(#gray)">{inner}</g>'
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">'
            f'<defs>{"".join(defs)}</defs>{inner}</svg>')


def build_appiconset(spec, base, out_dir, name):
    """Single-size 1024 light/dark/tinted set, for Xcode < 26 or non-Xcode pipelines.
    Flat full-bleed art (the OS applies its own mask and effects on these versions)."""
    aset = os.path.join(out_dir, f"{name}.appiconset")
    if os.path.exists(aset):
        shutil.rmtree(aset)
    os.makedirs(aset)
    light, dark, tint = f"{name}-1024.png", f"{name}-1024-dark.png", f"{name}-1024-tinted.png"
    render_svg(compose_flat(spec, base, "light"), os.path.join(aset, light))
    flatten_opaque(os.path.join(aset, light))
    render_svg(compose_flat(spec, base, "dark"), os.path.join(aset, dark))
    flatten_opaque(os.path.join(aset, dark))
    render_svg(compose_flat(spec, base, "dark", tinted=True), os.path.join(aset, tint))
    flatten_opaque(os.path.join(aset, tint))
    contents = {
        "images": [
            {"filename": light, "idiom": "universal", "platform": "ios", "size": "1024x1024"},
            {"appearances": [{"appearance": "luminosity", "value": "dark"}],
             "filename": dark, "idiom": "universal", "platform": "ios", "size": "1024x1024"},
            {"appearances": [{"appearance": "luminosity", "value": "tinted"}],
             "filename": tint, "idiom": "universal", "platform": "ios", "size": "1024x1024"},
        ],
        "info": {"author": "xcode", "version": 1},
    }
    with open(os.path.join(aset, "Contents.json"), "w") as f:
        json.dump(contents, f, indent=2)
    return aset


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("spec")
    ap.add_argument("--out", required=True)
    ap.add_argument("--appiconset", action="store_true", help="also write fallback .appiconset")
    ap.add_argument("--png", metavar="PNG",
                    help="export the real Liquid Glass Default render, 1024, masked with alpha corners (previews, concept sheets)")
    ap.add_argument("--store", metavar="PNG",
                    help="export flat full-bleed opaque 1024 (App Store Connect / website / press kit)")
    ap.add_argument("--renders", action="store_true",
                    help="export all 6 iOS renditions to OUT/renders/ for preview")
    a = ap.parse_args()

    spec = json.load(open(a.spec))
    base = os.path.dirname(os.path.abspath(a.spec))
    os.makedirs(a.out, exist_ok=True)
    bundle = build_icon(spec, base, a.out)
    print(f"icon: {bundle}")

    if a.appiconset:
        print(f"appiconset: {build_appiconset(spec, base, a.out, spec.get('name', 'AppIcon'))}")

    if a.png:
        ictool_export(bundle, a.png, "Default")
        print(f"png: {a.png}")

    if a.store:
        render_svg(compose_flat(spec, base, "light"), a.store)
        flatten_opaque(a.store)
        print(f"store: {a.store}")

    if a.renders:
        rdir = os.path.join(a.out, "renders")
        os.makedirs(rdir, exist_ok=True)
        for rend in ["Default", "Dark", "TintedLight", "TintedDark", "ClearLight", "ClearDark"]:
            ictool_export(bundle, os.path.join(rdir, f"{rend}.png"), rend)
        for plat in spec.get("platforms", []):
            if plat != "iOS":
                ictool_export(bundle, os.path.join(rdir, f"{plat}-Default.png"), "Default", plat)
        print(f"renders: {rdir}")


if __name__ == "__main__":
    main()
