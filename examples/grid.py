import glob, sys
from PIL import Image
files = sorted(glob.glob("*/out/glass.png"))
size, gap = 400, 60
sheet = Image.new("RGBA", (4 * size + 5 * gap, 2 * size + 3 * gap), (0, 0, 0, 0))
for i, f in enumerate(files):
    im = Image.open(f).convert("RGBA").resize((size, size), Image.LANCZOS)
    sheet.alpha_composite(im, (gap + (i % 4) * (size + gap), gap + (i // 4) * (size + gap)))
sheet.save(sys.argv[1])
