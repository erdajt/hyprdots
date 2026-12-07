#!/usr/bin/env python3
"""Turn an image into the text wall shown behind the ly login and the LUKS prompt."""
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
ANSI_SLOT_OF_DUR_COLOR = (0, 0, 4, 2, 6, 1, 5, 3, 7, 8, 12, 10, 14, 9, 13, 11, 15)
SHADE_QUANTILES = (0.27, 0.51, 0.70, 0.84, 0.90, 0.945)
TOP_MARGIN = 2
BOTTOM_MARGIN = 1
FRAMERATE = 12.0
SWEEP_LINES_PER_FRAME = 2
PROMPT_LINES = 5
LOVE, GOLD, FOAM, IRIS, ROSE, PLAIN, MUTED, SUBTLE = "22;31", "22;33", "22;34", "22;35", "22;36", "22;37", "1;30", "1;36"
HUD_LEFT_AND_RIGHT = (
    ([(IRIS, "rule")], []),
    ([(ROSE, "  █   ▄▀█ █ █▄ █   "), (PLAIN, "copland os enterprise"), (MUTED, " // "), (FOAM, "navi")],
     [(LOVE, "[ sealed ]  ")]),
    ([(ROSE, "  █▄▄ █▀█ █ █ ▀█   "), (GOLD, "layer 00"), (MUTED, " :: "), (SUBTLE, "the wired asks who you are")],
     [(MUTED, "present day, present time  ")]),
    ([], []),
    ([(IRIS, '  "no matter where you go, everyone is connected."')], []),
    ([(MUTED, "rule")], []),
)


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


def dur(clean):
    frames = [frame(number, delay, rows) for number, (delay, rows) in enumerate(animation(clean), 1)]
    movie = {"DurMovie": {
        "formatVersion": 7,
        "colorFormat": "16",
        "preferredFont": "fixed",
        "encoding": "utf-8",
        "name": "lain",
        "artist": "",
        "framerate": FRAMERATE,
        "sizeX": len(clean[0]),
        "sizeY": len(clean),
        "extra": None,
        "frames": frames,
    }}
    return gzip.compress(json.dumps(movie).encode(), mtime=0)


def wall_row(y, row):
    out = [f"\033[{y + 1};1H"]
    shade = None
    for char, level in row:
        if char != " " and level != shade:
            slot = ANSI_SLOT_OF_DUR_COLOR[DUR_SHADES_DARK_TO_LIGHT[level]]
            out.append(f"\033[{1 if slot >= 8 else 22};{30 + slot % 8}m")
            shade = level
        out.append(char)
    return "".join(out)


def hud_row(y, columns, left, right):
    def paint(segments):
        return "".join(f"\033[{color}m{'─' * columns if text == 'rule' else text}" for color, text in segments)
    right_column = columns + 1 - sum(len(text) for _, text in right)
    return f"\033[{y + 1};1H{paint(left)}\033[{y + 1};{right_column}H{paint(right)}"


def ansi(clean):
    lines, columns = len(clean), len(clean[0])
    hud_top = lines - PROMPT_LINES - len(HUD_LEFT_AND_RIGHT)
    picture = clean[:hud_top]
    frames = [picture, *(glitch(picture, seed) for seed in (1, 2, 3)), picture]
    steps = ["\033[2J" + "".join(wall_row(y, row) for y, row in enumerate(picture))]
    for before, after in zip(frames, frames[1:]):
        steps.append("".join(wall_row(y, row) for y, row in enumerate(after) if row != before[y]))
    for offset, (left, right) in enumerate(HUD_LEFT_AND_RIGHT):
        if left:
            steps.append(hud_row(hud_top + offset, columns, left, right))
    prompt_top = lines - PROMPT_LINES + 1
    steps.append(f"\033[{prompt_top};{lines}r\033[0m\033[{prompt_top};1H")
    return "".join(step + "\n" for step in steps).encode()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("image", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--columns", type=int, default=240)
    parser.add_argument("--lines", type=int, default=67)
    parser.add_argument("--format", choices=("dur", "ansi"), default="dur")
    args = parser.parse_args()

    clean = wall(shade_levels(cell_peaks(args.image, args.columns, args.lines)), args.columns, args.lines)
    args.output.write_bytes(ansi(clean) if args.format == "ansi" else dur(clean))


if __name__ == "__main__":
    main()
