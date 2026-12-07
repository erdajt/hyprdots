#!/usr/bin/python3
"""Print a dynamic wallpaper drawn in a theme's colors, rendering it into the cache when it is missing.

A dynamic wallpaper is drawn in the first palette of palettes.json: a picture is redrawn by lightness along
the theme's tones, an animation (.ascii.json) gets its first frame as the still behind the animated one."""
import hashlib
import json
from pathlib import Path
import sys

from PIL import Image, ImageFilter

PALETTES = Path(__file__).resolve().parents[1] / "themes/palettes.json"
CACHE = Path.home() / ".cache/hyprdots/wallpapers"
# colors the pictures were drawn with that are not in the palette, by the role each stands for
EXTRA = {"1b1927": "base", "1b1b29": "base", "21202e": "surface", "24283b": "overlay", "3b4261": "highlight_med",
         "565f89": "highlight_high", "7aa2f7": "pine", "bb9af7": "iris"}
LUT_SIZE = 33
CELL_WIDTH, CELL_HEIGHT = 8, 16


def rgb(color):
    return tuple(int(color[i:i + 2], 16) for i in (0, 2, 4))


def recolor(source, colors, roles):
    """Move every color towards the theme by the colors of the first palette nearest to it."""
    themes = json.loads(PALETTES.read_text())["themes"]
    by_role = dict(zip(roles, colors))
    anchors = {color: by_role[role] for color, role in zip(next(iter(themes.values())), roles)}
    anchors.update({color: by_role[role] for color, role in EXTRA.items()})
    pairs = [(rgb(old), rgb(new)) for old, new in anchors.items()]

    def move(red, green, blue):
        point = (red * 255, green * 255, blue * 255)
        weights = [(1 / (sum((a - b) ** 2 for a, b in zip(point, old)) ** 2 + 1e-3), old, new) for old, new in pairs]
        total = sum(weight for weight, _, _ in weights)
        return tuple(sum(weight * (point[channel] + new[channel] - old[channel]) for weight, old, new in weights)
                     / total / 255 for channel in range(3))

    lut = ImageFilter.Color3DLUT.generate(LUT_SIZE, move)
    return Image.open(source).convert("RGB").filter(lut)


def poster(source, colors):
    meta = json.loads(source.read_text())
    cells = Image.open(source.with_name(meta["cells"])).convert("RGBA")
    glyphs = Image.open(source.with_name(meta["glyphs"])).convert("L")
    columns, lines = meta["columns"], meta["lines"]
    image = Image.new("RGB", (columns * CELL_WIDTH, lines * CELL_HEIGHT))
    data = cells.load()
    for y in range(lines):
        for x in range(columns):
            code, front, back, _ = data[x, y]
            box = (x * CELL_WIDTH, y * CELL_HEIGHT)
            image.paste("#" + colors[back], box + (box[0] + CELL_WIDTH, box[1] + CELL_HEIGHT))
            mask = glyphs.crop(((code - 32) * CELL_WIDTH, 0, (code - 31) * CELL_WIDTH, CELL_HEIGHT))
            image.paste("#" + colors[front], box, mask)
    return image


def main():
    if len(sys.argv) != 3:
        raise SystemExit("Usage: dynamic-wallpaper.py THEME PATH")
    theme, source = sys.argv[1], Path(sys.argv[2]).resolve()
    data = json.loads(PALETTES.read_text())
    if theme not in data["themes"]:
        raise SystemExit(f"dynamic-wallpaper.py: no palette for {theme}")
    animated = source.name.endswith(".ascii.json")
    if not animated and theme == next(iter(data["themes"])):
        print(source)
        return
    stamp = hashlib.sha1(f"{source}:{source.stat().st_mtime_ns}".encode()).hexdigest()[:12]
    target = CACHE / theme / f"{source.name.split('.')[0]}-{stamp}.png"
    if not target.exists():
        colors = data["themes"][theme]
        image = poster(source, colors) if animated else recolor(source, colors, data["roles"])
        target.parent.mkdir(parents=True, exist_ok=True)
        temporary = target.with_suffix(".tmp")
        image.save(temporary, "PNG")
        temporary.replace(target)
    print(target)


if __name__ == "__main__":
    main()
