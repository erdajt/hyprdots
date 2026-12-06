#!/usr/bin/env python3
"""Turn an image into the text-wall background that ly plays as a dur animation."""
import argparse
import gzip
import json
from pathlib import Path
import random
import subprocess

TEXT = (
    "presentday,presenttime."
    "nomatterwhereyougo,everyoneisconnected."
    "closetheworld,openthenext."
    "ifyouarenotremembered,thenyouneverexisted."
    "letsalllovelain."
)
DUR_SHADES_DARK_TO_LIGHT = (13, 11, 15, 10, 9)
SHADE_CUTS = (0.2, 0.55, 0.92)
TOP_MARGIN = 2
FRAMERATE = 12.0
HOLD_SECONDS_AND_GLITCH_SEED = ((9.0, None), (0.0, 1), (0.0, 2), (14.0, None), (0.0, 3), (0.0, 4), (0.0, 5))


def luminance(image, columns, lines):
    command = ["magick", str(image), "-colorspace", "Gray", "-resize", f"{columns}x{lines}!",
               "-blur", "0x0.7", "-depth", "8", "gray:-"]
    pixels = subprocess.run(command, check=True, capture_output=True).stdout
    if len(pixels) != columns * lines:
        raise SystemExit(f"magick returned {len(pixels)} pixels, expected {columns * lines}")
    return pixels


def shade_levels(pixels):
    ordered = sorted(pixels)
    low = ordered[len(ordered) // 50]
    high = ordered[-len(ordered) // 50]
    span = max(high - low, 1)
    return [sum((value - low) / span >= cut for cut in SHADE_CUTS) for value in pixels]


def wall(levels, columns, lines):
    rows = []
    for y in range(lines):
        rows.append([
            (" ", 0) if y < TOP_MARGIN else
            (TEXT[(y * columns + x) % len(TEXT)], levels[y * columns + x])
            for x in range(columns)
        ])
    return rows


def glitch(rows, seed):
    rng = random.Random(seed)
    rows = [list(row) for row in rows]
    top = len(DUR_SHADES_DARK_TO_LIGHT) - 1
    for _ in range(rng.randint(1, 3)):
        start = rng.randrange(TOP_MARGIN, len(rows) - 3)
        shift = rng.choice((-1, 1)) * rng.randint(2, 9)
        for y in range(start, start + rng.randint(1, 3)):
            rows[y] = [(char, min(top, level + 1)) for char, level in rows[y][shift:] + rows[y][:shift]]
    return rows


def frame(number, delay, rows):
    return {
        "frameNumber": number,
        "delay": delay,
        "contents": ["".join(char for char, _ in row) for row in rows],
        "colorMap": [[[DUR_SHADES_DARK_TO_LIGHT[row[x][1]], 0] for row in rows] for x in range(len(rows[0]))],
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("image", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--columns", type=int, default=240)
    parser.add_argument("--lines", type=int, default=67)
    args = parser.parse_args()

    clean = wall(shade_levels(luminance(args.image, args.columns, args.lines)), args.columns, args.lines)
    frames = [
        frame(number, delay, clean if seed is None else glitch(clean, seed))
        for number, (delay, seed) in enumerate(HOLD_SECONDS_AND_GLITCH_SEED, 1)
    ]
    movie = {"DurMovie": {
        "formatVersion": 7,
        "colorFormat": "16",
        "preferredFont": "fixed",
        "encoding": "utf-8",
        "name": "lain",
        "artist": "",
        "framerate": FRAMERATE,
        "sizeX": args.columns,
        "sizeY": args.lines,
        "extra": None,
        "frames": frames,
    }}
    args.output.write_bytes(gzip.compress(json.dumps(movie).encode(), mtime=0))


if __name__ == "__main__":
    main()
