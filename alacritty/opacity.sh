#!/usr/bin/env bash
set -euo pipefail

CONFIG="${TERMINAL_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/alacritty/alacritty.toml}"
STEP=0.05
MIN_OPACITY=0.2
MAX_OPACITY=1.0

usage() {
    echo "Usage: $0 [+|-]" >&2
    exit 1
}

[ $# -eq 1 ] || usage

case "$1" in
    +) DELTA="$STEP" ;;
    -) DELTA="-$STEP" ;;
    *) usage ;;
esac

python3 - "$CONFIG" "$DELTA" "$MIN_OPACITY" "$MAX_OPACITY" <<'PY'
import pathlib
import re
import sys

config_path = pathlib.Path(sys.argv[1])
text = config_path.read_text()
match = re.search(r"(?m)^opacity\s*=\s*([0-9.]+)", text)
if not match:
    raise SystemExit("Could not find window opacity in config.")

current = float(match.group(1))
delta = float(sys.argv[2])
new_value = max(float(sys.argv[3]), min(float(sys.argv[4]), current + delta))
updated = re.sub(r"(?m)^opacity\s*=.*$", f"opacity = {new_value:.2f}", text, count=1)
config_path.write_text(updated)
PY

# Alacritty reloads the updated config automatically.
