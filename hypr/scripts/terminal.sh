#!/usr/bin/env bash
set -euo pipefail

TERMINAL_SETTINGS="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)/terminal.conf"
source "$TERMINAL_SETTINGS"
CONFIG_ROOT="${XDG_CONFIG_HOME:-$HOME/.config}"
TERMINAL="${TERMINAL:-ghostty}"
case "$TERMINAL" in
    ghostty)
        TERMINAL_CONFIG="${TERMINAL_CONFIG:-$CONFIG_ROOT/ghostty/config.ghostty}"
        TERMINAL_THEME_EXTENSION=conf
        ;;
    alacritty)
        TERMINAL_CONFIG="${TERMINAL_CONFIG:-$CONFIG_ROOT/alacritty/alacritty.toml}"
        TERMINAL_THEME_EXTENSION=toml
        ;;
    *) printf 'Unsupported TERMINAL: %s (use ghostty or alacritty)\n' "$TERMINAL" >&2; exit 1 ;;
esac
TERMINAL_THEMES="${TERMINAL_THEMES:-$(dirname -- "$TERMINAL_CONFIG")/themes}"
TERMINAL_ACTIVE="$TERMINAL_THEMES/active.$TERMINAL_THEME_EXTENSION"

reload_terminal() {
    if [[ "$TERMINAL" == ghostty ]]; then
        python3 "$CONFIG_ROOT/ghostty/manage.py" reload
    fi
    # Alacritty watches its imported theme and reloads automatically.
}

apply_terminal_theme() {
    local theme="$1" source
    [[ "$theme" =~ ^[a-z0-9-]+$ ]] || { echo 'Invalid terminal theme name' >&2; return 1; }
    source="$TERMINAL_THEMES/$theme.$TERMINAL_THEME_EXTENSION"
    [[ -f "$source" ]] || { printf 'Missing terminal theme: %s\n' "$source" >&2; return 1; }
    cp -- "$source" "$TERMINAL_ACTIVE"
    reload_terminal
}

terminal_main() {
    local action="${1:-launch}" theme
    case "$action" in
        launch)
            # Switching TERMINAL also picks up the current desktop palette.
            if [[ -f "$CONFIG_ROOT/hypr/.theme-state" ]]; then
                read -r theme < "$CONFIG_ROOT/hypr/.theme-state" || true
                # nothing to copy or reload when the palette is already the active one
                [[ -z "$theme" ]] || cmp -s "$TERMINAL_THEMES/$theme.$TERMINAL_THEME_EXTENSION" "$TERMINAL_ACTIVE" \
                    || apply_terminal_theme "$theme"
            fi
            case "$TERMINAL" in
                # one process holds every window, so only the first one pays ghostty's half second of startup
                ghostty) exec ghostty --gtk-single-instance=true --config-default-files=false --config-file="$TERMINAL_CONFIG" ;;
                alacritty) exec alacritty --config-file "$TERMINAL_CONFIG" ;;
            esac
            ;;
        opacity)
            [[ "${2:-}" == + || "${2:-}" == - ]] || { echo 'Usage: terminal.sh opacity +/-' >&2; return 1; }
            if [[ "$TERMINAL" == ghostty ]]; then
                python3 "$CONFIG_ROOT/ghostty/manage.py" opacity --focused --config "$TERMINAL_CONFIG" "$2"
            else
                python3 "$CONFIG_ROOT/ghostty/manage.py" opacity --focused --alacritty-config "$TERMINAL_CONFIG" "$2"
            fi
            ;;
        *) echo 'Usage: terminal.sh [launch | opacity +/-]' >&2; return 1 ;;
    esac
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    terminal_main "$@"
fi
