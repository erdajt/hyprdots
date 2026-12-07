#!/usr/bin/env bash
# Remembers and shows the wallpaper of each theme. A wallpaper under a dynamic/ folder is redrawn in the
# theme's colors; an animation (.ascii.json, .gif) shows a still here and the shell animates it on top.
set -euo pipefail

WALL_STATE="$HOME/.config/hypr/.wallpaper-state"
THEME_STATE="$HOME/.config/hypr/.theme-state"
SCRIPTS="$(dirname -- "${BASH_SOURCE[0]}")"

usage() {
    echo "Usage: wallpaper.sh get THEME | set THEME PATH" >&2
    exit 1
}

get() {
    [[ -f "$WALL_STATE" ]] || return 0
    awk -F= -v t="$1" '$1==t{print substr($0, length(t) + 2)}' "$WALL_STATE"
}

remember() {
    local theme="$1" path="$2" temporary
    temporary="$(mktemp "$WALL_STATE.XXXXXX")"
    touch "$WALL_STATE"
    awk -F= -v t="$theme" -v p="$path" '$1==t{next} {print} END{print t"="p}' "$WALL_STATE" > "$temporary"
    mv "$temporary" "$WALL_STATE"
}

shown() {
    local theme="$1" path="$2"
    if [[ "$path" == */dynamic/* || "$path" == *.ascii.json ]]; then
        "$SCRIPTS/dynamic-wallpaper.py" "$theme" "$path"
    else
        printf '%s\n' "$path"
    fi
}

set_wallpaper() {
    local theme="$1" path="$2" image
    [[ -f "$path" ]] || { echo "No wallpaper at $path" >&2; exit 1; }
    image="$(shown "$theme" "$path")"
    remember "$theme" "$path"
    [[ "$(cat "$THEME_STATE" 2>/dev/null)" == "$theme" ]] || return 0
    command -v swaybg > /dev/null || return 0
    killall swaybg 2> /dev/null || true
    swaybg -i "$image" -m fill > /dev/null 2>&1 &
    disown
}

case "${1:-}" in
    get) [[ $# -eq 2 ]] || usage; get "$2" ;;
    set) [[ $# -eq 3 ]] || usage; set_wallpaper "$2" "$3" ;;
    *) usage ;;
esac
