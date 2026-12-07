#!/usr/bin/env python3
"""Redraw an image as a wall of quote text, each letter colored by the brightness under it."""
import argparse
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

TEXT = (
    "presentday,presenttime."
    "nomatterwhereyougo,everyoneisconnected."
    "closetheworld,openthenext."
    "ifyouarenotremembered,thenyouneverexisted."
    "letsalllovelain."
)
FONT = "/usr/share/fonts/TTF/DejaVuSans.ttf"
FONT_SIZE = 10
LINE_HEIGHT = 12
SIZE = (1920, 1080)
FAINTEST_LEVEL = 0.06
GLOW_RADIUS = 50
GLOW_STRENGTH = 0.22
RAMPS = {
    "rose-pine": ((0.0, "1b1927"), (0.2, "26233a"), (0.4, "403d52"), (0.6, "524f67"), (0.78, "6e6a86"),
                  (0.9, "908caa"), (1.0, "ebbcba")),
    "night": ((0.0, "1b1b29"), (0.12, "24283b"), (0.3, "3b4261"), (0.48, "565f89"), (0.64, "7aa2f7"),
              (0.78, "bb9af7"), (0.9, "ebbcba"), (1.0, "e0def4")),
}
GRAVITY = {"north": 0.0, "center": 0.5, "south": 1.0}
BACKGROUNDS = {"rose-pine": "#191724", "night": "#191826"}


def channels(color):
    return tuple(int(color[i:i + 2], 16) for i in (0, 2, 4))


def ramp_color(ramp, level):
    for (low, dark), (high, light) in zip(ramp, ramp[1:]):
        if level <= high:
            mix = (level - low) / (high - low)
            return tuple(round(a + (b - a) * mix) for a, b in zip(channels(dark), channels(light)))
    return channels(ramp[-1][1])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("image", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--ramp", choices=sorted(RAMPS), default="rose-pine")
    parser.add_argument("--gravity", choices=("north", "center", "south"), default="center")
    parser.add_argument("--line-width", type=int, default=1, help="odd; widens thin dark lines so letters catch them")
    parser.add_argument("--gamma", type=float, default=0.7, help="below 1 lifts the dark areas")
    args = parser.parse_args()

    levels = ImageOps.fit(Image.open(args.image).convert("L"), SIZE, Image.LANCZOS, centering=(0.5, GRAVITY[args.gravity]))
    levels = ImageOps.autocontrast(levels, cutoff=1).filter(ImageFilter.MinFilter(args.line_width))
    glow = levels.filter(ImageFilter.GaussianBlur(GLOW_RADIUS)).point(lambda value: value * GLOW_STRENGTH)
    levels = ImageChops.screen(levels, glow).filter(ImageFilter.BoxBlur(2)).load()

    font = ImageFont.truetype(FONT, FONT_SIZE)
    wall = Image.new("RGB", SIZE, BACKGROUNDS[args.ramp])
    draw = ImageDraw.Draw(wall)
    letter = 0
    for y in range(0, SIZE[1], LINE_HEIGHT):
        x = 0.0
        while x < SIZE[0]:
            char = TEXT[letter % len(TEXT)]
            width = font.getlength(char)
            level = levels[min(SIZE[0] - 1, int(x + width / 2)), min(SIZE[1] - 1, y + LINE_HEIGHT // 2)] / 255
            level = FAINTEST_LEVEL + (1 - FAINTEST_LEVEL) * level ** args.gamma
            draw.text((x, y), char, fill=ramp_color(RAMPS[args.ramp], level), font=font)
            x += width
            letter += 1
    wall.save(args.output)


if __name__ == "__main__":
    main()
