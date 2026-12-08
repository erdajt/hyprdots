#!/usr/bin/env bash
# Puts a cliphist entry back on the clipboard and pastes it into the window that had focus.
set -euo pipefail

TERMINALS='^(com\.mitchellh\.ghostty|Alacritty|kitty|foot)$'

[[ $# -eq 2 && "$1" == paste && "$2" =~ ^[0-9]+$ ]] || { echo "usage: clipboard.sh paste ID" >&2; exit 2; }

cliphist decode "$2" | wl-copy
# the picker has to unmap before focus is back on the window the paste is for
sleep 0.15
class="$(hyprctl activewindow | sed -n 's/^\tclass: //p')"
mods=CTRL
[[ "$class" =~ $TERMINALS ]] && mods="CTRL SHIFT"
hyprctl eval "hl.dispatch(hl.dsp.send_shortcut({ mods = \"$mods\", key = \"V\" }))" > /dev/null
