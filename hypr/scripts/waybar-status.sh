#!/usr/bin/env bash
# Feeds the waybar focus and keep on modules and flips them on click, the same switches as the dashboard.
set -euo pipefail

KEEP_ON="${XDG_RUNTIME_DIR:-/run/user/$UID}/hyprdots-keep-on"
BELL_OFF=$'\U000F009B'
BELL=$'\U000F009A'
COFFEE=$'\U000F0176'
MOON=$'\U000F0594'

refresh() {
    pkill -RTMIN+8 -x waybar || true
}

module() {
    printf '{"text": "%s", "class": "%s", "tooltip": "%s"}\n' "$1" "$2" "$3"
}

case "${1:-}" in
    focus)
        if [[ "$(dunstctl is-paused)" == true ]]; then
            module "$BELL_OFF focus" on "focus: notifications wait in the history"
        else
            module "$BELL" off "focus is off. click to silence notifications"
        fi
        ;;
    keep-on)
        if [[ -e "$KEEP_ON" ]]; then
            module "$COFFEE awake" on "keep on: the screen never locks when idle"
        else
            module "$MOON" off "locks after 30 idle minutes. click to keep on"
        fi
        ;;
    toggle-focus)
        if [[ "$(dunstctl is-paused)" == true ]]; then
            dunstctl set-paused false
            dunstctl close-all
        else
            dunstctl set-paused true
        fi
        refresh
        ;;
    toggle-keep-on)
        if [[ -e "$KEEP_ON" ]]; then rm -f "$KEEP_ON"; else touch "$KEEP_ON"; fi
        refresh
        ;;
    *)
        echo "usage: waybar-status.sh focus|keep-on|toggle-focus|toggle-keep-on" >&2
        exit 2
        ;;
esac
