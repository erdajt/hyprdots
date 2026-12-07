#!/usr/bin/env bash
# swayidle runs this after the idle timeout: it locks unless keep on is switched on in the dashboard.
set -euo pipefail

[[ -e "${XDG_RUNTIME_DIR:-/run/user/$UID}/hyprdots-keep-on" ]] && exit 0
pidof hyprlock > /dev/null || exec hyprlock
