#!/usr/bin/env bash
# Focus (dunst paused) and keep on (no idle lock), for waybar and the dashboard. Setting one tells both, so neither polls.
set -euo pipefail

RUN="${XDG_RUNTIME_DIR:-/run/user/$UID}"
KEEP_ON="$RUN/hyprdots-keep-on"
CHANGED="$RUN/hyprdots-switches"
BELL_OFF=$'\U000F009B'
BELL=$'\U000F009A'
COFFEE=$'\U000F0176'
MOON=$'\U000F0594'

usage() {
    echo "usage: switches.sh focus|keep-on [on|off|toggle]" >&2
    exit 2
}

module() {
    printf '{"text": "%s", "class": "%s", "tooltip": "%s"}\n' "$1" "$2" "$3"
}

is_on() {
    case "$1" in
        focus) [[ "$(dunstctl is-paused)" == true ]] ;;
        keep-on) [[ -e "$KEEP_ON" ]] ;;
    esac
}

show() {
    case "$1" in
        focus) if is_on focus; then module "$BELL_OFF focus" on "focus: notifications wait in the history"
               else module "$BELL" off "focus is off. click to silence notifications"; fi ;;
        keep-on) if is_on keep-on; then module "$COFFEE awake" on "keep on: the screen never locks when idle"
                 else module "$MOON" off "locks after 30 idle minutes. click to keep on"; fi ;;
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
        *) usage ;;
    esac
    touch "$CHANGED"
    pkill -RTMIN+8 -x waybar || true
}

[[ "${1:-}" == focus || "${1:-}" == keep-on ]] || usage
case "$#" in
    1) show "$1" ;;
    2) set_switch "$1" "$2" ;;
    *) usage ;;
esac
