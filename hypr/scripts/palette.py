#!/usr/bin/python3
"""Recolor the lock screen, the ly login screen, gtk, spotify, vesktop, brave's new tab and fastfetch for a theme from hypr/themes/palettes.json."""
import argparse
import base64
import json
import os
from pathlib import Path
import re
import sys
import zlib

CONFIG = Path(__file__).resolve().parents[1]
PALETTES = CONFIG / "themes/palettes.json"
# the lock screen frames are drawn in the first theme of the file; every other theme swaps colors by role
FRAMES = CONFIG / "hyprlock/lain.pango"
LOCK_CONFIG = CONFIG / "hyprlock/active.conf"
CACHE = Path.home() / ".cache/hyprdots"
# boot/ly-theme.sh makes this file yours, so a theme switch reaches the login screen without sudo
LY_COLORS = Path(os.environ.get("LY_COLORS", "/etc/ly/lain/colors"))
# the ascii animations are drawn by art/cells_apng.py with palette entry n for role n
APPS = CONFIG / "themes/apps"
SPICETIFY = Path(os.environ.get("SPICETIFY_THEME", Path.home() / ".config/spicetify/Themes/lain"))
VESKTOP = Path(os.environ.get("VESKTOP_THEMES", Path.home() / ".config/vesktop/themes"))
GTK = Path(os.environ.get("GTK_CONFIG", Path.home() / ".config"))
BRAVE = Path(os.environ.get("BRAVE_CONFIG", Path.home() / ".config/BraveSoftware/Brave-Browser"))
FETCH = Path(os.environ.get("FASTFETCH_CONFIG", Path.home() / ".config/fastfetch"))
GAME = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "hyprdots-game"
MARK = "/* written by hypr/scripts/palette.py on every theme switch */\n"
SPICE = {"text": "text", "subtext": "subtle", "main": "base", "main-elevated": "surface", "highlight": "overlay",
         "highlight-elevated": "highlight_med", "sidebar": "base", "player": "base", "card": "surface",
         "shadow": "base", "selected-row": "text", "button": "rose", "button-active": "rose",
         "button-disabled": "muted", "tab-active": "overlay", "notification": "pine", "notification-error": "love",
         "misc": "muted"}
LIKED = ("<svg xmlns='http://www.w3.org/2000/svg' viewBox='-12 -12 48 48'><path fill='#{}' d='M12 21.35l-1.45-1.32"
         "C5.4 15.36 2 12.28 2 8.5 2 5.42 4.42 3 7.5 3c1.74 0 3.41.81 4.5 2.09C13.09 3.81 14.76 3 16.5 3 19.58 3 22 "
         "5.42 22 8.5c0 3.78-3.4 6.86-8.55 11.54L12 21.35z'/></svg>\n")


def palettes():
    data = json.loads(PALETTES.read_text())
    return data["roles"], data["themes"]


def write(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(path.name + ".tmp")
    if isinstance(content, bytes):
        temporary.write_bytes(content)
    else:
        temporary.write_text(content)
    temporary.replace(path)


def recolor(png, colors):
    at = 8
    while at < len(png):
        length = int.from_bytes(png[at:at + 4], "big")
        if png[at + 4:at + 8] == b"PLTE":
            if length != 3 * len(colors):
                raise SystemExit(f"palette.py: the picture has {length // 3} palette entries, not {len(colors)}")
            chunk = b"PLTE" + bytes.fromhex("".join(colors))
            return png[:at + 4] + chunk + zlib.crc32(chunk).to_bytes(4, "big") + png[at + 12 + length:]
        at += 12 + length
    raise SystemExit("palette.py: the picture has no palette to recolor")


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


def spotify(theme):
    if not SPICETIFY.is_dir():
        return
    roles, themes = palettes()
    color = dict(zip(roles, themes[theme]))
    write(SPICETIFY / "color.ini", "[lain]\n" + "".join(f"{key} = {color[role]}\n" for key, role in SPICE.items()))
    for name in ("strip", "room"):
        write(SPICETIFY / f"assets/lain/{name}.png", recolor((APPS / f"{name}.png").read_bytes(), themes[theme]))
    write(SPICETIFY / "assets/lain/liked.svg", LIKED.format(color["rose"]))


def still(png):
    """The first frame of an animated png, as a plain png."""
    chunks, at = [png[:8]], 8
    while at < len(png):
        length = int.from_bytes(png[at:at + 4], "big")
        if png[at + 4:at + 8] not in (b"acTL", b"fcTL", b"fdAT"):
            chunks.append(png[at:at + 12 + length])
        at += 12 + length
    return b"".join(chunks)


def vesktop(theme):
    if not VESKTOP.is_dir():
        return
    roles, themes = palettes()
    colors = themes[theme]
    variables = [f"--lain-{role.replace('_', '-')}: #{value};" for role, value in zip(roles, colors)]
    face = recolor((APPS / "face.png").read_bytes(), colors)
    # game mode: a still face, so discord repaints nothing
    if GAME.exists():
        face = still(face)
    variables.append(f"--lain-face: url(data:image/png;base64,{base64.b64encode(face).decode()});")
    write(VESKTOP / "lain.css", (APPS / "vesktop.css").read_text().replace("/* palette */", "\n    ".join(variables)))


def terminal(theme, colors):
    """The background and foreground of the terminal theme, so gtk windows look like the terminal."""
    for path in (CONFIG.parent / f"ghostty/themes/{theme}.conf", CONFIG.parent / f"alacritty/themes/{theme}.toml"):
        if path.exists():
            text = path.read_text()
            found = [re.search(rf'^{key} = "?#([0-9a-fA-F]{{6}})', text, re.M) for key in ("background", "foreground")]
            return tuple(match[1].lower() if match else colors[role] for match, role in zip(found, ("base", "text")))
    return colors["base"], colors["text"]


def gtk(theme):
    roles, themes = palettes()
    colors = dict(zip(roles, themes[theme]))
    colors["term_bg"], colors["term_fg"] = terminal(theme, colors)
    versions = {
        "gtk-3.0": "".join(f"@define-color lain_{role} #{value};\n" for role, value in colors.items()),
        "gtk-4.0": ":root {\n" + "".join(f"    --lain-{role.replace('_', '-')}: #{value};\n" for role, value in colors.items()) + "}\n",
    }
    for folder, palette in versions.items():
        css = GTK / folder / "gtk.css"
        if css.exists() and not css.read_text().startswith(MARK):
            print(f"palette.py: leaving {css} alone, it was not written by hyprdots", file=sys.stderr)
            continue
        template = (APPS / f"{folder.replace('-', '').replace('.0', '')}.css").read_text()
        write(css, MARK + template.replace("/* palette */\n", palette))


def brave(theme):
    """Brave's new tab takes the terminal's background, written only while brave is closed since it rewrites its preferences on exit."""
    preferences = BRAVE / "Default/Preferences"
    if not preferences.exists() or (BRAVE / "SingletonLock").is_symlink():
        return
    roles, themes = palettes()
    colors = dict(zip(roles, themes[theme]))
    data = json.loads(preferences.read_text())
    page = data.setdefault("brave", {}).setdefault("new_tab_page", {})
    page["background"] = {"random": False, "selected_value": f"#{terminal(theme, colors)[0]}", "type": "color"}
    page["show_background_image"] = True
    write(preferences, json.dumps(data, separators=(",", ":")))


def fetch(theme):
    """Fastfetch's face in the theme's colors, and its config with the key color and the theme's name."""
    if not FETCH.is_dir():
        return
    roles, themes = palettes()
    color = dict(zip(roles, themes[theme]))
    write(FETCH / "lain.png", recolor((APPS / "fetch.png").read_bytes(), themes[theme]))
    config = FETCH / "config.jsonc"
    if config.exists() and not config.read_text().startswith(MARK):
        print(f"palette.py: leaving {config} alone, it was not written by hyprdots", file=sys.stderr)
        return
    template = (APPS / "fastfetch.jsonc").read_text().replace("@theme", theme)
    write(config, MARK + re.sub(r"@(\w+)", lambda match: "#" + color[match[1]], template))


def main():
    steps = (lock, ly, gtk, spotify, vesktop, brave, fetch)
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("theme")
    parser.add_argument("--only", choices=[step.__name__ for step in steps], help="recolor just this")
    arguments = parser.parse_args()
    for step in steps:
        if arguments.only in (None, step.__name__):
            step(arguments.theme)


if __name__ == "__main__":
    main()
