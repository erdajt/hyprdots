#!/usr/bin/python3
"""Recolor the lock screen and the ly login screen for a theme from hypr/themes/palettes.json."""
import argparse
import json
import os
from pathlib import Path
import re

CONFIG = Path(__file__).resolve().parents[1]
PALETTES = CONFIG / "themes/palettes.json"
# the lock screen frames are drawn in the first theme of the file; every other theme swaps colors by role
FRAMES = CONFIG / "hyprlock/lain.pango"
LOCK_CONFIG = CONFIG / "hyprlock/active.conf"
CACHE = Path.home() / ".cache/hyprdots"
# boot/ly-theme.sh makes this file yours, so a theme switch reaches the login screen without sudo
LY_COLORS = Path(os.environ.get("LY_COLORS", "/etc/ly/lain/colors"))


def palettes():
    data = json.loads(PALETTES.read_text())
    return data["roles"], data["themes"]


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(path.name + ".tmp")
    temporary.write_text(text)
    temporary.replace(path)


def lock(theme):
    roles, themes = palettes()
    if theme not in themes:
        raise SystemExit(f"palette.py: no palette for {theme}")
    source, colors = next(iter(themes.values())), themes[theme]
    frames = FRAMES
    if colors != source:
        swap = {}
        for old, new in zip(source, colors):
            swap.setdefault(old, new)
        frames = CACHE / "lock.pango"
        write(frames, re.sub(r"#([0-9a-f]{6})", lambda match: "#" + swap.get(match[1], match[1]), FRAMES.read_text()))
    color = dict(zip(roles, colors))
    if frames.is_relative_to(Path.home()):
        frames = "~" / frames.relative_to(Path.home())
    write(LOCK_CONFIG, "".join(f"${role} = {color[role]}\n" for role in ("base", "text", "love", "rose", "subtle"))
          + f"$lain = {frames}\n")


def ly(theme):
    if not LY_COLORS.exists():
        return
    if not os.access(LY_COLORS, os.W_OK):
        raise SystemExit(f"palette.py: cannot write {LY_COLORS}, run boot/ly-theme.sh again")
    LY_COLORS.write_text(" ".join(palettes()[1][theme]) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("theme")
    theme = parser.parse_args().theme
    lock(theme)
    ly(theme)


if __name__ == "__main__":
    main()
