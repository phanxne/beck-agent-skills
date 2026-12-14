"""Writes the eight showcase icons (made-up apps): layer SVGs + spec.json each."""
import json, os

def svg(body, defs=""):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">'
            f'<defs>{defs}</defs>{body}</svg>\n')

def grad(i, stops, x2=0, y2=1, x1=0, y1=0):
    s = "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops)
    return f'<linearGradient id="{i}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{s}</linearGradient>'

def group(name, file, glass=False, translucency=None, shadow="neutral", **kw):
    return {"name": name, "shadow": shadow, "translucency": translucency,
            "layers": [{"svg": file, "glass": glass, **kw}]}

def write(slug, fill, layers):
    os.makedirs(slug, exist_ok=True)
    groups = []
    for file, content, opts in layers:
        open(f"{slug}/{file}", "w").write(content)
        groups.append(group(file[:-4].title(), file, **opts))
    json.dump({"name": "AppIcon", "fill": fill, "groups": groups},
              open(f"{slug}/spec.json", "w"), indent=2)

# A: hero object, package tracker
write("a-parcel", {"light": ["#FF9A2E", "#FF5F00"], "dark": ["#3A2012", "#160C07"]}, [
    ("box.svg", svg(
        '<path d="M512 176 838 334 512 492 186 334Z" fill="#F4D3A0"/>'
        '<path d="M186 334 512 492V868L186 706Z" fill="url(#l)"/>'
        '<path d="M838 334 512 492V868L838 706Z" fill="url(#r)"/>'
        '<path d="M400 230 726 388V520L664 516 600 578V450L274 291Z" fill="#B9854A"/>'
        '<path d="M250 556 418 640V748L250 664Z" fill="#FFF9EF"/>'
        '<path d="M274 594 394 654M274 634 356 675" stroke="#5B3A1C" stroke-width="20" stroke-linecap="round"/>',
        grad("l", [(0, "#DDB176"), (1, "#C4925A")]) + grad("r", [(0, "#C59158"), (1, "#A2713F")])), {}),
])

# B: frosted glass glyph, habit tracker
write("b-sprout", {"light": ["#5BE08F", "#0E9F5B"], "dark": ["#123524", "#07160F"]}, [
    ("leaves.svg", svg(
        '<path d="M496 560C300 580 176 470 180 270 396 250 516 366 496 560Z" fill="#fff"/>'
        '<path d="M536 500C520 300 650 176 850 196 862 408 738 524 536 500Z" fill="#fff"/>'),
     {"glass": True, "translucency": 0.45}),
    ("stem.svg", svg(
        '<path d="M512 850C512 700 512 620 500 540" fill="none" stroke="#EFFFF5" stroke-width="84" stroke-linecap="round"/>'),
     {"glass": True, "translucency": 0.3}),
])

# C: bold mono glyph on white, writing app
write("c-quill", {"light": ["#FFFFFF", "#F1EEE7"], "dark": ["#1C1D22", "#0E0F12"]}, [
    ("nib.svg", svg(
        '<path fill-rule="evenodd" d="M512 850 318 500C300 468 300 440 312 408L376 196H648L712 408C724 440 724 468 706 500Z'
        'M512 420a62 62 0 1 0 .1 0Z" fill="url(#k)"/>'
        '<path d="M512 500V812" stroke="#F6F4F0" stroke-width="24" stroke-linecap="round"/>',
        grad("k", [(0, "#3D3D40"), (1, "#0F0F10")])),
     {"glass": False, "dark_fill": "#F4F2EC"}),
    ("cursor.svg", svg('<rect x="756" y="660" width="54" height="190" rx="27" fill="#FF6A1A"/>'), {}),
])

# D: flat brand field + one white mark, transit app
write("d-hopline", {"light": ["#0FB36B"], "dark": ["#0B3A27"]}, [
    ("route.svg", svg(
        '<path d="M292 744V560C292 470 352 424 440 424H584C672 424 732 372 732 286" fill="none" stroke="#fff" stroke-width="112" stroke-linecap="round"/>'
        '<circle cx="292" cy="756" r="104" fill="#fff"/><circle cx="732" cy="276" r="104" fill="#fff"/>'),
     {"shadow": "none"}),
])

# E: expressive type, quiz app
write("e-quiz", {"light": ["#FF4FA3", "#D5006D"], "dark": ["#4A0B2C", "#1D0411"]}, [
    ("q.svg", svg(
        '<circle cx="486" cy="474" r="236" fill="none" stroke="#FFF4E6" stroke-width="150"/>'
        '<path d="M566 562 784 800" stroke="#FFD43B" stroke-width="142" stroke-linecap="round"/>'), {}),
])

# F: dark premium, audio app
bars = [(232, 200), (344, 372), (456, 568), (568, 452), (680, 300), (792, 160)]
write("f-lumen", {"light": ["#23252D", "#0E0F12"]}, [
    ("wave.svg", svg("".join(
        f'<rect x="{x-38}" y="{512-h/2}" width="76" height="{h}" rx="38" fill="url(#g)"/>' for x, h in bars),
        '<linearGradient id="g" gradientUnits="userSpaceOnUse" x1="200" y1="240" x2="830" y2="790">'
        '<stop offset="0" stop-color="#9BF6FF"/><stop offset="0.55" stop-color="#4D8DFF"/>'
        '<stop offset="1" stop-color="#8A5CFF"/></linearGradient>'), {"shadow": "chromatic"}),
])

# G: mascot, sleep app
write("g-mochi", {"light": ["#A99BF5", "#6D4AE0"], "dark": ["#211A47", "#0D0A20"]}, [
    ("face.svg", svg(
        '<path d="M352 560q50 48 100 0M572 560q50 48 100 0" fill="none" stroke="#2B2350" stroke-width="34" stroke-linecap="round"/>'
        '<path d="M470 650q42 36 84 0" fill="none" stroke="#2B2350" stroke-width="28" stroke-linecap="round"/>'
        '<ellipse cx="318" cy="638" rx="48" ry="30" fill="#FF9FB8"/><ellipse cx="706" cy="638" rx="48" ry="30" fill="#FF9FB8"/>'),
     {"shadow": "none"}),
    ("body.svg", svg(
        '<path d="M512 262C742 262 866 462 866 632 866 782 722 830 512 830S158 782 158 632C158 462 282 262 512 262Z" fill="url(#b)"/>'
        '<path d="M650 140h120l-120 130h120" fill="none" stroke="#fff" stroke-width="36" stroke-linecap="round" stroke-linejoin="round"/>',
        grad("b", [(0, "#FFFFFF"), (1, "#E4DCFF")])), {}),
])

# H: iridescent, creative app
write("h-prism", {"light": ["#17171C", "#050507"]}, [
    ("star.svg", svg(
        '<path d="M512 132C548 368 656 476 892 512 656 548 548 656 512 892 476 656 368 548 132 512 368 476 476 368 512 132Z" fill="url(#i)"/>'
        '<path d="M512 268C524 420 560 480 640 512 560 500 524 470 512 268Z" fill="#fff" opacity="0.75"/>',
        grad("i", [(0, "#FF8AD8"), (0.35, "#A78BFA"), (0.65, "#7DF9FF"), (1, "#FFF27A")], x2=1, y2=1)),
     {"shadow": "chromatic"}),
])
