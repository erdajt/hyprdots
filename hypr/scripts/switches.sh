#!/usr/bin/env bash
# Focus (dunst paused), keep on (no idle lock) and game (nothing animates), for waybar and the dashboard.
# Setting one signals waybar and writes all three to a file the dashboard watches, so neither polls.
set -euo pipefail

RUN="${XDG_RUNTIME_DIR:-/run/user/$UID}"
KEEP_ON="$RUN/hyprdots-keep-on"
GAME="$RUN/hyprdots-game"
SCRIPTS="$(dirname -- "${BASH_SOURCE[0]}")"
CHANGED="$RUN/hyprdots-switches"
BELL_OFF=$'\U000F009B'
BELL=$'\U000F009A'
COFFEE=$'\U000F0176'
MOON=$'\U000F0594'
PAD=$'\U000F0297'

usage() {
    echo "usage: switches.sh focus|keep-on|game [on|off|toggle], or switches.sh sync" >&2
    exit 2
}

module() {
    printf '{"text": "%s", "class": "%s", "tooltip": "%s"}\n' "$1" "$2" "$3"
}

is_on() {
    case "$1" in
        focus) [[ "$(dunstctl is-paused)" == true ]] ;;
        keep-on) [[ -e "$KEEP_ON" ]] ;;
        game) [[ -e "$GAME" ]] ;;
    esac
}

state() {
    is_on "$1" && echo on || echo off
}

sync() {
    printf '%s %s %s\n' "$(state focus)" "$(state keep-on)" "$(state game)" > "$CHANGED"
}

# hyprland reads the flag from game.lua when it reloads, the shell from the changed file, vesktop from its theme
apply_game() {
    local theme
    hyprctl reload > /dev/null
    theme="$(cat "$HOME/.config/hypr/.theme-state" 2>/dev/null)" || return 0
    "$SCRIPTS/palette.py" "$theme" --only vesktop
}

show() {
    case "$1" in
        focus) if is_on focus; then module "$BELL_OFF focus" on "focus: notifications wait in the history"
               else module "$BELL" off "focus is off. click to silence notifications"; fi ;;
        keep-on) if is_on keep-on; then module "$COFFEE awake" on "keep on: the screen never locks when idle"
                 else module "$MOON" off "locks after 30 idle minutes. click to keep on"; fi ;;
        game) if is_on game; then module "$PAD game" on "game mode: no animations, blur or shadows"
              else module "$PAD" off "click for game mode: everything for the frame rate"; fi ;;
    esac
}

set_switch() {
    local switch=$1 want=$2
    if [[ "$want" == toggle ]]; then
        is_on "$switch" && want=off || want=on
    fi
    case "$switch:$want" in
        focus:on) dunstctl set-paused true ;;
        # what arrived during focus goes straight to the history instead of popping up at once
        focus:off) dunstctl set-paused false; dunstctl close-all ;;
        keep-on:on) touch "$KEEP_ON" ;;
        keep-on:off) rm -f "$KEEP_ON" ;;
        game:on) touch "$GAME"; apply_game ;;
        game:off) rm -f "$GAME"; apply_game ;;
        *) usage ;;
    esac
    sync
    pkill -RTMIN+8 -x waybar || true
}

[[ "$*" != sync ]] || { sync; exit; }
[[ "${1:-}" == focus || "${1:-}" == keep-on || "${1:-}" == game ]] || usage
case "$#" in
    1) show "$1" ;;
    2) set_switch "$1" "$2" ;;
    *) usage ;;
esac
