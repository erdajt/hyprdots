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
DUR_SHADES_DARK_TO_LIGHT = (13, 11, 15, 10, 9, 12, 4)
SHADE_QUANTILES = (0.27, 0.51, 0.70, 0.84, 0.90, 0.945)
TOP_MARGIN = 2
BOTTOM_MARGIN = 1
FRAMERATE = 12.0
SWEEP_LINES_PER_FRAME = 2


def cell_peaks(image, columns, lines):
    command = ["magick", str(image), "-colorspace", "Gray", "-depth", "8", "pgm:-"]
    pgm = subprocess.run(command, check=True, capture_output=True).stdout
    width, height = (int(field) for field in pgm.split(maxsplit=3)[1:3])
    pixels = pgm[-width * height:]
    peaks = bytearray()
    for line in range(lines):
        top, bottom = line * height // lines, (line + 1) * height // lines
        for column in range(columns):
            left, right = column * width // columns, (column + 1) * width // columns
            peaks.append(max(max(pixels[y * width + left:y * width + right]) for y in range(top, bottom)))
    return peaks


def shade_levels(pixels):
    ordered = sorted(pixels)
    cuts = [ordered[int(len(ordered) * quantile)] for quantile in SHADE_QUANTILES]
    return [sum(value >= cut for cut in cuts) for value in pixels]


def wall(levels, columns, lines):
    rows = []
    for y in range(lines):
        rows.append([
            (" ", 0) if y < TOP_MARGIN or y >= lines - BOTTOM_MARGIN else
            (TEXT[(y * columns + x) % len(TEXT)], levels[y * columns + x])
            for x in range(columns)
        ])
    return rows


def glitch(rows, seed):
    rng = random.Random(seed)
    rows = [list(row) for row in rows]
    top = len(DUR_SHADES_DARK_TO_LIGHT) - 1
    for _ in range(rng.randint(1, 3)):
        start = rng.randrange(TOP_MARGIN, len(rows) - BOTTOM_MARGIN - 3)
        shift = rng.choice((-1, 1)) * rng.randint(2, 9)
        for y in range(start, start + rng.randint(1, 3)):
            rows[y] = [(char, min(top, level + 1)) for char, level in rows[y][shift:] + rows[y][:shift]]
    return rows


def sweep(rows, line):
    top = len(DUR_SHADES_DARK_TO_LIGHT) - 1
    return [
        [(char, min(top, level + 1)) for char, level in row] if line <= y < line + SWEEP_LINES_PER_FRAME else row
        for y, row in enumerate(rows)
    ]


def animation(clean):
    yield 8.0, clean
    for seed in (1, 2):
        yield 0.0, glitch(clean, seed)
    yield 10.0, clean
    for line in range(TOP_MARGIN, len(clean) - BOTTOM_MARGIN, SWEEP_LINES_PER_FRAME):
        yield 0.0, sweep(clean, line)
    yield 6.0, clean
    for seed in (3, 4, 5):
        yield 0.0, glitch(clean, seed)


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

    clean = wall(shade_levels(cell_peaks(args.image, args.columns, args.lines)), args.columns, args.lines)
    frames = [frame(number, delay, rows) for number, (delay, rows) in enumerate(animation(clean), 1)]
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
