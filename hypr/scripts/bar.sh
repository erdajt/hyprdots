#!/usr/bin/env bash
# Shows or hides waybar. The shell reads the same state file to show the lain face under it only while it is up.
set -euo pipefail

STATE="$HOME/.config/hypr/.bar-state"

case "${1:-start}" in
    start) bar=on ;;
    toggle) [[ "$(cat "$STATE" 2>/dev/null)" == off ]] && bar=on || bar=off ;;
    *) echo "usage: bar.sh [start|toggle]" >&2; exit 2 ;;
esac

echo "$bar" > "$STATE"
pkill -x waybar || true
if [[ "$bar" == on ]]; then
    # the gpu module's path in the config is relative to here
    cd "$HOME"
    setsid -f waybar > /dev/null 2>&1
fi
