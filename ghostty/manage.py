#!/usr/bin/env python3
"""Keep Ghostty colors and opacity integrated with the Hyprland desktop."""
import argparse
import fcntl
import json
import os
from pathlib import Path
import re
import signal
import subprocess
import tempfile
import tomllib

BASE = Path(__file__).resolve().parent
CONFIG = BASE / "config.ghostty"
CONFIG_ROOT = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
COLOR_NAMES = ("black", "red", "green", "yellow", "blue", "magenta", "cyan", "white")


def atomic_write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix=".ghostty-", dir=path.parent)
    try:
        with os.fdopen(fd, "w") as stream:
            stream.write(text)
        os.replace(temporary, path)
    finally:
        Path(temporary).unlink(missing_ok=True)


def theme_text(source):
    colors = tomllib.loads(source.read_text())["colors"]
    lines = ["# Converted from " + source.name]
    for key in ("background", "foreground"):
        lines.append(f"{key} = {colors['primary'][key]}")
    for group, offset in (("normal", 0), ("bright", 8)):
        for index, name in enumerate(COLOR_NAMES, offset):
            lines.append(f"palette = {index}={colors[group][name]}")
    for group, key, output in (
        ("cursor", "cursor", "cursor-color"),
        ("cursor", "text", "cursor-text"),
        ("selection", "background", "selection-background"),
        ("selection", "text", "selection-foreground"),
    ):
        if key in colors.get(group, {}):
            lines.append(f"{output} = {colors[group][key]}")
    return "\n".join(lines) + "\n"


def reload_ghostty():
    # Ghostty handles SIGUSR2 as a config reload. Only signal processes that
    # have installed the handler, so an instance still starting cannot die.
    handler_bit = 1 << (signal.SIGUSR2 - 1)
    for process in Path("/proc").iterdir():
        if not process.name.isdecimal():
            continue
        try:
            if process.stat().st_uid != os.getuid():
                continue
            if (process / "comm").read_text().strip() != "ghostty":
                continue
            status = (process / "status").read_text()
            caught = re.search(r"(?m)^SigCgt:\s*([0-9a-fA-F]+)", status)
            if caught and int(caught[1], 16) & handler_bit:
                os.kill(int(process.name), signal.SIGUSR2)
        except (OSError, ProcessLookupError):
            continue


def opacity_text(text, direction):
    pattern = r"(?m)^(background-opacity\s*=\s*)([0-9.]+)(\s*(?:#.*)?)$"
    match = re.search(pattern, text)
    if not match:
        raise ValueError("No background-opacity setting found in Ghostty config")
    current = float(match[2])
    value = max(0.2, min(1.0, round(current + (0.05 if direction == "+" else -0.05), 2)))
    return text[:match.start(2)] + f"{value:.2f}" + text[match.end(2):]


def adjust_opacity(direction, focused_only, config=CONFIG, alacritty_config=None):
    if focused_only:
        active = json.loads(subprocess.check_output(["hyprctl", "-j", "activewindow"], text=True))
        app = active.get("class", "").lower()
        if app == "alacritty":
            env = os.environ.copy()
            env["TERMINAL_CONFIG"] = str(alacritty_config or CONFIG_ROOT / "alacritty/alacritty.toml")
            subprocess.run([str(CONFIG_ROOT / "alacritty/opacity.sh"), direction], env=env, check=True)
            return
        if app not in ("com.mitchellh.ghostty", "ghostty"):
            # Preserve the shortcut in other applications.
            key = "A" if direction == "-" else "D"
            subprocess.run(["hyprctl", "dispatch", "sendshortcut", f"SUPER SHIFT,{key},activewindow"], check=True)
            return
    with (config.parent / ".opacity.lock").open("w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        atomic_write(config, opacity_text(config.read_text(), direction))
    reload_ghostty()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    theme = commands.add_parser("theme")
    theme.add_argument("source", type=Path)
    opacity = commands.add_parser("opacity")
    opacity.add_argument("direction", choices=("+", "-"))
    opacity.add_argument("--focused", action="store_true")
    opacity.add_argument("--config", type=Path, default=CONFIG)
    opacity.add_argument("--alacritty-config", type=Path)
    commands.add_parser("reload")
    args = parser.parse_args()
    if args.action == "theme":
        atomic_write(BASE / "themes/active.conf", theme_text(args.source))
        reload_ghostty()
    elif args.action == "opacity":
        adjust_opacity(args.direction, args.focused, args.config, args.alacritty_config)
    else:
        reload_ghostty()


if __name__ == "__main__":
    main()
