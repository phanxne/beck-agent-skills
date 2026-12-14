#!/usr/bin/env python3
"""Compose a review sheet from icon renders, rendered with resvg (no Pillow needed).

Usage:
    preview.py RENDERS_DIR --out sheet.png [--title "Concept A"]
    preview.py --concepts a.png b.png c.png --labels A B C --out sheet.png

Single-icon mode (RENDERS_DIR from build_icon.py --renders) shows:
  row 1: all six iOS renditions at 220px (Default, Dark, TintedLight, TintedDark, ClearLight, ClearDark)
  row 2: real-size checks 180 / 120 / 87 / 60 / 40 / 29 px, on light and dark wallpaper,
         plus macOS and watchOS renders when present.
Concepts mode lays out N flat concept PNGs side by side at 300px and at 60/29px.
"""
import argparse
import base64
import functools
import os
import shutil
import subprocess
import sys
import tempfile
from xml.sax.saxutils import escape

RENDITIONS = ["Default", "Dark", "TintedLight", "TintedDark", "ClearLight", "ClearDark"]
WALLS = {
    "Default": "#D9DEE7", "Dark": "#15161A", "TintedLight": "#C7CBD3",
    "TintedDark": "#101114", "ClearLight": "url(#wallLight)", "ClearDark": "url(#wallDark)",
}


@functools.lru_cache(maxsize=None)
def data_uri(path):
    """Embedded at 600px: full 1024 renders make the sheet too big for the Swift fallback."""
    with tempfile.TemporaryDirectory() as td:
        small = os.path.join(td, "s.png")
        subprocess.run(["sips", "-Z", "600", path, "--out", small], check=True, capture_output=True)
        with open(small, "rb") as f:
            return "data:image/png;base64," + base64.b64encode(f.read()).decode()


def img(path, x, y, s):
    return f'<image href="{data_uri(path)}" x="{x}" y="{y}" width="{s}" height="{s}"/>'


def label(text, x, y, color="#333", size=18, anchor="middle"):
    text = escape(text)
    return (f'<text x="{x}" y="{y}" font-family="Helvetica, Arial" font-size="{size}" '
            f'fill="{color}" text-anchor="{anchor}">{text}</text>')


DEFS = """<defs>
<linearGradient id="wallLight" x1="0" y1="0" x2="1" y2="1">
 <stop offset="0" stop-color="#F7B267"/><stop offset=".5" stop-color="#F4845F"/><stop offset="1" stop-color="#7A9CC6"/></linearGradient>
<linearGradient id="wallDark" x1="0" y1="0" x2="1" y2="1">
 <stop offset="0" stop-color="#1B1F3B"/><stop offset=".6" stop-color="#3B2C5A"/><stop offset="1" stop-color="#0B0C10"/></linearGradient>
</defs>"""


def render(svg, out):
    resvg = shutil.which("resvg")
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False) as f:
        f.write(svg)
        tmp = f.name
    try:
        if resvg:
            subprocess.run([resvg, tmp, out], check=True)
        else:
            here = os.path.dirname(os.path.abspath(__file__))
            subprocess.run(["swift", os.path.join(here, "render_svg.swift"), tmp, out], check=True)
    finally:
        os.remove(tmp)
    print(out)


def single(rdir, out, title):
    big, gap, pad = 220, 24, 32
    w = pad * 2 + 6 * big + 5 * gap
    parts = []
    y = pad + 30
    parts.append(label(title, pad, pad + 8, "#111", 26, "start"))
    for i, r in enumerate(RENDITIONS):
        p = os.path.join(rdir, f"{r}.png")
        x = pad + i * (big + gap)
        parts.append(f'<rect x="{x - 10}" y="{y - 10}" width="{big + 20}" height="{big + 20}" rx="28" fill="{WALLS[r]}"/>')
        if os.path.exists(p):
            parts.append(img(p, x, y, big))
        parts.append(label(r, x + big / 2, y + big + 36))
    y2 = y + big + 80
    sizes = [180, 120, 87, 60, 40, 29]
    for row, (wall, rend, tcolor) in enumerate([("#E9ECF2", "Default", "#333"), ("#15161A", "Dark", "#ccc")]):
        yy = y2 + row * 220
        parts.append(f'<rect x="{pad}" y="{yy}" width="{w - 2 * pad}" height="200" rx="20" fill="{wall}"/>')
        x = pad + 24
        p = os.path.join(rdir, f"{rend}.png")
        for s in sizes:
            parts.append(img(p, x, yy + (200 - s) / 2 - 8, s))
            parts.append(label(f"{s}px", x + s / 2, yy + 192, tcolor, 14))
            x += s + 36
        for plat in ("macOS", "watchOS"):
            pp = os.path.join(rdir, f"{plat}-Default.png")
            if os.path.exists(pp) and row == 0:
                parts.append(img(pp, x + 20, yy + 20, 150))
                parts.append(label(plat, x + 95, yy + 192, tcolor, 14))
                x += 190
    h = y2 + 2 * 220 + pad
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}">{DEFS}'
           f'<rect width="{w}" height="{h}" fill="#F5F5F7"/>' + "".join(parts) + "</svg>")
    render(svg, out)


def concepts(pngs, labels, out, title):
    big, gap, pad = 300, 40, 32
    n = len(pngs)
    w = pad * 2 + n * big + (n - 1) * gap
    parts = [label(title, pad, pad + 8, "#111", 26, "start")]
    y = pad + 40
    for i, p in enumerate(pngs):
        x = pad + i * (big + gap)
        parts.append(img(p, x, y, big))
        parts.append(label(labels[i] if i < len(labels) else chr(65 + i), x + big / 2, y + big + 34, "#111", 22))
        parts.append(f'<rect x="{x}" y="{y + big + 56}" width="{big}" height="100" rx="18" fill="#E9ECF2"/>')
        parts.append(f'<rect x="{x}" y="{y + big + 166}" width="{big}" height="100" rx="18" fill="#15161A"/>')
        for k, yy in enumerate((y + big + 56, y + big + 166)):
            parts.append(img(p, x + 60, yy + 20, 60))
            parts.append(img(p, x + 170, yy + 35, 29))
    h = y + big + 290
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}">'
           f'<rect width="{w}" height="{h}" fill="#F5F5F7"/>' + "".join(parts) + "</svg>")
    render(svg, out)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("renders", nargs="?")
    ap.add_argument("--concepts", nargs="+")
    ap.add_argument("--labels", nargs="+", default=[])
    ap.add_argument("--title", default="")
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    if a.concepts:
        concepts([os.path.abspath(p) for p in a.concepts], a.labels, a.out, a.title or "Concepts")
    elif a.renders:
        if not any(os.path.exists(os.path.join(a.renders, f"{r}.png")) for r in RENDITIONS):
            sys.exit(f"no renders in {a.renders}; run build_icon.py --renders first")
        single(a.renders, a.out, a.title or "Icon review")
    else:
        sys.exit("give RENDERS_DIR or --concepts")


if __name__ == "__main__":
    main()
