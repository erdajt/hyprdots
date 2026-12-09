#!/usr/bin/env python3
"""Draw a cells animation from console_art.py as an animated png indexed by palette role,
so hypr/scripts/palette.py recolors it for a theme by swapping its palette."""
import argparse
import json
from pathlib import Path

from PIL import Image

import console_art


def frames(meta_path, crop):
    meta = json.loads(meta_path.read_text())
    cells = Image.open(meta_path.parent / meta["cells"]).convert("RGBA")
    columns, lines = meta["columns"], meta["lines"]
    left, top, width, height = crop or (0, 0, columns, lines)
    if left < 0 or top < 0 or width <= 0 or height <= 0 or left + width > columns or top + height > lines:
        raise SystemExit(f"cells_apng.py: crop {crop} is outside the {columns}x{lines} grid")
    glyphs, glyph_width, glyph_height = console_art.console_font()
    masks = {char: Image.frombytes("L", (glyph_width, glyph_height), bytes(255 * lit for row in rows for lit in row))
             for char, rows in glyphs.items()}
    pixels = cells.load()
    drawn = []
    for frame in range(meta["frames"]):
        image = Image.new("P", (width * glyph_width, height * glyph_height), 0)
        for y in range(height):
            for x in range(width):
                char, front, back, _ = pixels[left + x, frame * lines + top + y]
                box = (x * glyph_width, y * glyph_height)
                image.paste(back, box + (box[0] + glyph_width, box[1] + glyph_height))
                image.paste(front, box, masks[chr(char)])
        drawn.append(image)
    return drawn, round(meta["frameSeconds"] * 1000)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cells", type=Path, help="the .ascii.json written next to the cells")
    parser.add_argument("output", type=Path)
    parser.add_argument("--crop", type=lambda text: tuple(map(int, text.split(","))),
                        help="left,top,columns,lines of the grid to keep")
    parser.add_argument("--still", action="store_true", help="only the first frame, as a plain png")
    args = parser.parse_args()
    drawn, duration = frames(args.cells, args.crop)
    palette = [channel for color in console_art.PLAIN.palette for channel in bytes.fromhex(color)]
    for image in drawn:
        image.putpalette(palette)
    if args.still:
        drawn[0].save(args.output, "PNG", optimize=True)
        return
    drawn[0].save(args.output, "PNG", save_all=True, append_images=drawn[1:], duration=duration, loop=0,
                  optimize=True)


if __name__ == "__main__":
    main()
