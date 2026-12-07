#!/usr/bin/env python3
"""Turn an image or animation into colored ASCII: a dur file for ly, console steps for the LUKS prompt,
Pango markup frames for hyprlock, or a PNG."""
import argparse
import bisect
import collections
import colorsys
import gzip
import html
import io
import json
import math
from pathlib import Path
import random
import struct
import subprocess

from PIL import Image

CONSOLE_FONT = "/usr/share/kbd/consolefonts/default8x16.psfu.gz"
ZONE_COLUMNS, ZONE_ROWS = 2, 4
LEVEL_STEPS = 8
# a palette in console slot order, the slots a glyph takes by tone or for an off-hue accent, and the slots
# that can sit behind a glyph: the console only shows its first eight there, and the light ones wash the picture out
Scheme = collections.namedtuple("Scheme", "palette main accent backdrops")
LOVE, PINE, GOLD, FOAM, IRIS, ROSE, TEXT, MUTED, OVERLAY, HIGHLIGHT_MED, HIGHLIGHT_HIGH, SUBTLE = (
    1, 2, 3, 4, 5, 6, 7, 8, 10, 11, 12, 14)
PLAIN = Scheme(
    ("191724", "eb6f92", "31748f", "f6c177", "9ccfd8", "c4a7e7", "ebbcba", "e0def4",
     "6e6a86", "1f1d2e", "26233a", "403d52", "524f67", "c4a7e7", "908caa", "e0def4"),
    (OVERLAY, HIGHLIGHT_MED, HIGHLIGHT_HIGH, MUTED, SUBTLE, IRIS, ROSE, TEXT),
    (HIGHLIGHT_MED, PINE, LOVE, GOLD),
    (0,),
)
SHADED = Scheme(
    ("191724", "26233a", "403d52", "524f67", "6e6a86", "908caa", "ebbcba", "e0def4",
     "eb6f92", "31748f", "f6c177", "9ccfd8", "c4a7e7", "1f1d2e", "21202e", "e0def4"),
    (1, 2, 3, 4, 5, 12, 6, 7),
    (2, 9, 8, 10),
    (0, 1, 2, 3, 4),
)
DUR_COLOR_OF_SLOT = (1, 5, 3, 7, 2, 6, 4, 8, 9, 13, 11, 15, 10, 14, 12, 16)
ACCENT_HUE_DISTANCE = 0.2
ACCENT_SATURATION = 0.3
MAX_FRAMES = 24
STILL_FRAMES = 16
LY_TOP_MARGIN, LY_BOTTOM_MARGIN = 2, 1
WINDOW_WIDTH = 66
KEYS = " enter connect   esc plain prompt "
LOCK_KEYS = " enter connect   esc clear "
CLOCK_WIDTH, CLOCK_ROWS, CLOCK_TOP = 44, 9, 2
LOGO = ("█   ▄▀█ █ █▄ █", "█▄▄ █▀█ █ █ ▀█")


def console_font():
    data = gzip.open(CONSOLE_FONT).read()
    if data[:2] == b"\x36\x04":
        offset, width, height = 4, 8, data[3]
    else:
        offset, height, width = struct.unpack_from("<I", data, 8)[0], *struct.unpack_from("<II", data, 24)
    row_bytes = (width + 7) // 8
    glyphs = {}
    for code in range(0x20, 0x7f):
        glyph = data[offset + code * height * row_bytes:]
        glyphs[chr(code)] = [[bool(glyph[y * row_bytes + x // 8] & (0x80 >> x % 8)) for x in range(width)]
                             for y in range(height)]
    return glyphs, width, height


def glyph_zones():
    glyphs, width, height = console_font()
    zone_pixels = width * height / (ZONE_COLUMNS * ZONE_ROWS)
    zones = {}
    for char, rows in glyphs.items():
        ink = [0] * (ZONE_COLUMNS * ZONE_ROWS)
        for y, row in enumerate(rows):
            for x, lit in enumerate(row):
                ink[y * ZONE_ROWS // height * ZONE_COLUMNS + x * ZONE_COLUMNS // width] += lit
        zones[char] = tuple(count / zone_pixels for count in ink)
    return zones, width, height


def magick_frames(source, crop, size, gravity, detail):
    command = ["magick", str(source), "-coalesce", "-resize", f"{crop}^", "-gravity", gravity, "-extent", crop,
               *(["-colorspace", "Gray"] if detail else []), "-resize", f"{size[0]}x{size[1]}!",
               *(["-unsharp", "0x1+0.7+0"] if detail else []), "-depth", "8", "gray:-" if detail else "rgb:-"]
    channels = 1 if detail else 3
    pixels = subprocess.run(command, check=True, capture_output=True).stdout
    length = size[0] * size[1] * channels
    frames = [pixels[start:start + length] for start in range(0, len(pixels), length)]
    return frames[::max(1, math.ceil(len(frames) / MAX_FRAMES))]


def moving_light(gray, colors, columns, lines, phase):
    gray_width, band = columns * ZONE_COLUMNS, phase * lines
    lit_gray, lit_colors = bytearray(), bytearray()
    for y in range(lines):
        distance = min(abs(y - band), lines - abs(y - band))
        gain = 1 + 0.05 * math.sin(2 * math.pi * phase) + 0.35 * math.exp(-(distance / 3) ** 2)
        shift = round(1.2 * math.sin(2 * math.pi * phase + y * 0.4))
        for zone_row in range(y * ZONE_ROWS, (y + 1) * ZONE_ROWS):
            row = gray[zone_row * gray_width:(zone_row + 1) * gray_width]
            row = row[shift * ZONE_COLUMNS:] + row[:shift * ZONE_COLUMNS]
            lit_gray += bytes(min(255, int(value * gain)) for value in row)
        row = colors[y * columns * 3:(y + 1) * columns * 3]
        lit_colors += row[shift * 3:] + row[:shift * 3]
    return bytes(lit_gray), bytes(lit_colors)


def dominant_hue(colors):
    x = y = 0.0
    for i in range(0, len(colors), 3):
        hue, saturation, _ = colorsys.rgb_to_hsv(colors[i] / 255, colors[i + 1] / 255, colors[i + 2] / 255)
        x += math.cos(2 * math.pi * hue) * saturation
        y += math.sin(2 * math.pi * hue) * saturation
    return math.atan2(y, x) / (2 * math.pi) % 1


def lightness(color):
    red, green, blue = (int(color[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return (0.2126 * red ** 2.2 + 0.7152 * green ** 2.2 + 0.0722 * blue ** 2.2) ** (1 / 3)


class Converter:
    def __init__(self, columns, lines, low, high, gamma, main_hue, scheme):
        self.columns, self.lines = columns, lines
        self.low, self.high, self.gamma, self.main_hue = low, high, gamma, main_hue
        self.scheme = scheme
        zones, _, _ = glyph_zones()
        base = lightness(scheme.palette[0])
        span = lightness(scheme.palette[TEXT]) - base
        if len(scheme.backdrops) == 1:
            # glyphs alone only get as bright as the densest one, so that is what a full level means
            span *= max(sum(zone) / len(zone) for zone in zones.values())
        self.span = span
        self.light = [lightness(color) - base for color in scheme.palette]
        self.tone = [light / span for light in self.light]
        self.backdrops = sorted(scheme.backdrops, key=lambda slot: self.tone[slot])
        self.backdrop_tones = [self.tone[slot] for slot in self.backdrops]
        if len(scheme.backdrops) > 1:
            # a blank cell over a shade is a flat block: every cell keeps a glyph
            del zones[" "]
        self.zones = zones
        self.shades = {}
        self.best = {}

    def shaded(self, front, back):
        if (front, back) not in self.shades:
            front_light, back_light = self.light[front], self.light[back]
            self.shades[front, back] = [
                (char, front, back, [(back_light + ink * (front_light - back_light)) / self.span for ink in zone])
                for char, zone in self.zones.items()
            ]
        return self.shades[front, back]

    def pairs(self, wanted, fronts):
        if len(self.backdrops) == 1:
            return [(front, self.backdrops[0]) for front in fronts]
        darkest = max(0, bisect.bisect_right(self.backdrop_tones, min(wanted)) - 1)
        backs = self.backdrops[darkest:darkest + 2]
        fronts = sorted(fronts, key=lambda slot: self.tone[slot])
        lightest = bisect.bisect_left([self.tone[slot] for slot in fronts], max(wanted))
        fronts = fronts[max(0, lightest - 1):lightest + 3] or fronts[-1:]
        return [(front, back) for back in backs for front in fronts if self.tone[front] > self.tone[back]] \
            or [(fronts[-1], backs[0])]

    def cell(self, levels, fronts):
        key = (fronts, *(round(level * LEVEL_STEPS) for level in levels))
        if key not in self.best:
            wanted = [step / LEVEL_STEPS for step in key[1:]]
            pairs = self.pairs(wanted, fronts)
            candidates = (shade for shades in zip(*(self.shaded(*pair) for pair in pairs)) for shade in shades)
            self.best[key] = min(candidates, key=lambda shade: sum(
                (have - want) ** 2 for have, want in zip(shade[3], wanted)))[:3]
        return self.best[key]

    def fronts(self, red, green, blue):
        hue, saturation, _ = colorsys.rgb_to_hsv(red / 255, green / 255, blue / 255)
        hue_distance = min(abs(hue - self.main_hue), 1 - abs(hue - self.main_hue))
        accent = saturation > ACCENT_SATURATION and hue_distance > ACCENT_HUE_DISTANCE
        return self.scheme.accent if accent else self.scheme.main

    def screen(self, gray, colors):
        gray_width = self.columns * ZONE_COLUMNS
        scale = 1 / (255 * (self.high - self.low))
        rows = []
        for y in range(self.lines):
            row = []
            for x in range(self.columns):
                levels = [
                    min(1.0, max(0.0, (gray[(y * ZONE_ROWS + zy) * gray_width + x * ZONE_COLUMNS + zx]
                                       - 255 * self.low) * scale)) ** self.gamma
                    for zy in range(ZONE_ROWS) for zx in range(ZONE_COLUMNS)
                ]
                cell = (y * self.columns + x) * 3
                row.append(self.cell(levels, self.fronts(*colors[cell:cell + 3])))
            rows.append(row)
        return rows


def glitched(rows, seed):
    rng = random.Random(seed)
    rows = list(rows)
    for _ in range(rng.randint(1, 3)):
        start = rng.randrange(len(rows) - 3)
        shift = rng.choice((-1, 1)) * rng.randint(2, 9)
        for y in range(start, start + rng.randint(1, 3)):
            rows[y] = rows[y][shift:] + rows[y][:shift]
    return rows


def sgr(slot):
    return f"\033[{1 if slot >= 8 else 22};{30 + slot % 8}m"


def paint(y, x, cells):
    out = [f"\033[{y + 1};{x + 1}H"]
    color = None
    for char, slot, _ in cells:
        if char != " " and slot != color:
            out.append(sgr(slot))
            color = slot
        out.append(char)
    return "".join(out)


def changes(before, after, hidden):
    out = []
    for y, row in enumerate(after):
        x = 0
        while x < len(row):
            if (before is not None and row[x] == before[y][x]) or (y, x) in hidden:
                x += 1
                continue
            end = x
            while end < len(row) and (y, end) not in hidden and (before is None or row[end] != before[y][end]):
                end += 1
            out.append(paint(y, x, row[x:end]))
            x = end
    return "".join(out)


def box(width, title, tag, body, footer):
    inner = width - 2
    return [
        [(IRIS, "┌" + title + "─" * (inner - len(title) - len(tag))), (LOVE, tag[:-1]), (IRIS, "─┐")],
        *([(IRIS, "│"), *segments, (TEXT, " " * (inner - sum(len(text) for _, text in segments))), (IRIS, "│")]
          for segments in body),
        [(IRIS, "└" + "─" * (inner - len(footer) - 1)), (MUTED, footer), (IRIS, "─┘")],
    ]


def window(columns, lines, center, keys):
    field_width = WINDOW_WIDTH - 12
    rows = box(WINDOW_WIDTH, "─ present day, present time ", "[ sealed ]─", [
        [],
        [(ROSE, "   " + LOGO[0] + "   "), (TEXT, "copland os enterprise"), (MUTED, " // "), (FOAM, "navi")],
        [(ROSE, "   " + LOGO[1] + "   "), (GOLD, "layer 00"), (MUTED, " :: "), (SUBTLE, "the wired asks who you are")],
        [],
        [(IRIS, '   "no matter where you go, everyone is connected."')],
        [],
        [(MUTED, "   ┌" + "─" * (field_width + 4) + "┐")],
        [(MUTED, "   │ "), (ROSE, "> "), (TEXT, " " * field_width), (MUTED, " │")],
        [(MUTED, "   └" + "─" * (field_width + 4) + "┘")],
        [],
    ], keys)
    top, left = round(lines * center - len(rows) / 2), (columns - WINDOW_WIDTH) // 2
    return rows, top, left, (top + 9, left + 9, field_width), (top + 11, left + 5)


def steps(screens, columns, lines, frame_seconds, window_center, _scheme):
    rows, top, left, field, status = window(columns, lines, window_center, KEYS)
    drawn = "".join(
        f"\033[{top + offset + 1};{left + 1}H" + "".join(sgr(slot) + text for slot, text in row)
        for offset, row in enumerate(rows)
    )
    hidden = {(top + offset, left + x) for offset in range(len(rows)) for x in range(WINDOW_WIDTH)}
    out = [
        " ".join(str(number) for number in (*field, *status, len(screens), frame_seconds)),
        "\033[?25l\033[2J" + changes(None, screens[0], hidden) + drawn + "\033[H",
        *(changes(screens[n], screens[(n + 1) % len(screens)], hidden) + "\033[H" for n in range(len(screens))),
    ]
    return "".join(step + "\n" for step in out).encode()


def markup(screens, columns, lines, _frame_seconds, window_center, scheme):
    rows, top, left, _, _ = window(columns, lines, window_center, LOCK_KEYS)
    clock = box(CLOCK_WIDTH, "─ wired time ", "[ synced ]─", [[]] * CLOCK_ROWS, "")
    boxed = {}
    for panel, panel_top, panel_left in ((rows, top, left), (clock, CLOCK_TOP, (columns - CLOCK_WIDTH) // 2)):
        for y, row in enumerate(panel, panel_top):
            for x, cell in enumerate(((char, slot, 0) for slot, text in row for char in text), panel_left):
                boxed[y, x] = cell
    frames = []
    for screen in screens:
        drawn = []
        for y, row in enumerate(screen):
            out, color = [], None
            for char, slot, _ in (boxed.get((y, x), cell) for x, cell in enumerate(row)):
                if char != " " and slot != color:
                    out.append(("</span>" if color is not None else "") + f'<span color="#{scheme.palette[slot]}">')
                    color = slot
                out.append(html.escape(char, quote=False))
            drawn.append("".join(out) + ("</span>" if color is not None else ""))
        # a frame stays on one line so the lock screen can pick it by number
        frames.append("&#10;".join(drawn) + "\n")
    return "".join(frames).encode()


def dur(screens, columns, lines, frame_seconds, _window_center, _scheme):
    frames = []
    for number, rows in enumerate(screens, 1):
        rows = [row if LY_TOP_MARGIN <= y < lines - LY_BOTTOM_MARGIN else [(" ", TEXT, 0)] * columns
                for y, row in enumerate(rows)]
        frames.append({
            "frameNumber": number,
            "delay": 0.0,
            "contents": ["".join(cell[0] for cell in row) for row in rows],
            "colorMap": [[[DUR_COLOR_OF_SLOT[row[x][1]], DUR_COLOR_OF_SLOT[row[x][2]] - 1] for row in rows]
                         for x in range(columns)],
        })
    movie = {"DurMovie": {
        "formatVersion": 7,
        "colorFormat": "16",
        "preferredFont": "fixed",
        "encoding": "utf-8",
        "name": "lain",
        "artist": "",
        "framerate": 1 / frame_seconds,
        "sizeX": columns,
        "sizeY": lines,
        "extra": None,
        "frames": frames,
    }}
    return gzip.compress(json.dumps(movie).encode(), mtime=0)


def png(screens, columns, lines, _frame_seconds, _window_center, scheme):
    glyphs, width, height = console_font()
    image = Image.new("RGB", (columns * width, lines * height), "#" + scheme.palette[0])
    masks = {char: Image.frombytes("L", (width, height), bytes(255 * lit for row in rows for lit in row))
             for char, rows in glyphs.items()}
    for y, row in enumerate(screens[0]):
        for x, (char, front, back) in enumerate(row):
            image.paste("#" + scheme.palette[back], (x * width, y * height, (x + 1) * width, (y + 1) * height))
            image.paste("#" + scheme.palette[front], (x * width, y * height), masks[char])
    out = io.BytesIO()
    image.save(out, "PNG")
    return out.getvalue()


def cells(screens, columns, lines, frame_seconds, _window_center, scheme):
    """One RGBA pixel per cell, frames stacked: glyph code, front role, back role. Colors are applied when drawn."""
    role = {color: index for index, color in reversed(list(enumerate(PLAIN.palette)))}
    lights = [lightness(color) for color in PLAIN.palette]
    roles = [role.get(color) if color in role else min(range(16), key=lambda slot: abs(lights[slot] - lightness(color)))
             for color in scheme.palette]
    image = Image.new("RGBA", (columns, lines * len(screens)))
    image.putdata([(ord(char), roles[front], roles[back], 255)
                   for screen in screens for row in screen for char, front, back in row])
    out = io.BytesIO()
    image.save(out, "PNG", optimize=True)
    return out.getvalue()


def glyph_atlas(path):
    glyphs, width, height = console_font()
    atlas = Image.new("L", (width * len(glyphs), height))
    for index, (char, rows) in enumerate(sorted(glyphs.items())):
        mask = Image.frombytes("L", (width, height), bytes(255 * lit for row in rows for lit in row))
        atlas.paste(mask, (index * width, 0))
    atlas.save(path, optimize=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--format", choices=("dur", "steps", "markup", "png", "cells"), required=True)
    parser.add_argument("--columns", type=int, default=240)
    parser.add_argument("--lines", type=int, default=67)
    parser.add_argument("--gravity", default="center")
    parser.add_argument("--gamma", type=float, default=1.0, help="below 1 lifts the dark areas")
    parser.add_argument("--frame-seconds", type=float, default=0.1)
    parser.add_argument("--shaded", action="store_true", help="put tones behind the glyphs too, as the ly picture does")
    parser.add_argument("--window-center", type=float, default=0.5, help="height of the prompt window, 0 top to 1 bottom")
    args = parser.parse_args()

    _, cell_width, cell_height = glyph_zones()
    crop = f"{args.columns * cell_width}x{args.lines * cell_height}"
    grays = magick_frames(args.source, crop, (args.columns * ZONE_COLUMNS, args.lines * ZONE_ROWS), args.gravity, True)
    colors = magick_frames(args.source, crop, (args.columns, args.lines), args.gravity, False)
    frames = list(zip(grays, colors))
    still = len(frames) == 1 and args.format != "png"
    if still:
        frames = [moving_light(*frames[0], args.columns, args.lines, n / STILL_FRAMES) for n in range(STILL_FRAMES)]

    spread = sorted(grays[0])
    low, high = spread[len(spread) // 50] / 255, spread[-len(spread) // 50] / 255
    scheme = SHADED if args.format == "dur" or args.shaded else PLAIN
    converter = Converter(args.columns, args.lines, low, max(high, low + 0.01), args.gamma, dominant_hue(colors[0]), scheme)
    screens = [converter.screen(gray, color) for gray, color in frames]
    if still:
        screens[5], screens[11] = glitched(screens[5], 1), glitched(screens[11], 2)

    write = {"dur": dur, "steps": steps, "markup": markup, "png": png, "cells": cells}[args.format]
    args.output.write_bytes(write(screens, args.columns, args.lines, args.frame_seconds, args.window_center, scheme))
    if args.format == "cells":
        glyph_atlas(args.output.with_name("glyphs.png"))
        args.output.with_suffix(".json").write_text(json.dumps({
            "cells": args.output.name, "glyphs": "glyphs.png", "columns": args.columns, "lines": args.lines,
            "frames": len(screens), "frameSeconds": args.frame_seconds}, indent=4) + "\n")


if __name__ == "__main__":
    main()
