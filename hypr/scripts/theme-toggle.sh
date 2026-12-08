#!/usr/bin/env bash
set -euo pipefail

THEMES=(everforest tokyo-night tokyo-dracula dracula nord catppuccin-mocha rose-pine)
STATE_FILE="$HOME/.config/hypr/.theme-state"
NVIM_THEME_FILE="$HOME/.config/nvim/.theme"
WALLPAPER="$(dirname -- "${BASH_SOURCE[0]}")/wallpaper.sh"

source "$(dirname -- "${BASH_SOURCE[0]}")/terminal.sh"
WAYBAR_ACTIVE="$HOME/.config/waybar/themes/active.css"
HYPR_ACTIVE="$HOME/.config/hypr/themes/active.lua"
DUNST_ACTIVE="$HOME/.config/dunst/dunstrc"

declare -A TERMINAL_THEME=()
for theme in "${THEMES[@]}"; do
    TERMINAL_THEME[$theme]="$TERMINAL_THEMES/$theme.$TERMINAL_THEME_EXTENSION"
done

declare -A WAYBAR_THEME=(
    [everforest]="$HOME/.config/waybar/themes/Everforest.css"
    [tokyo-night]="$HOME/.config/waybar/themes/Tokyo-Night.css"
    [tokyo-dracula]="$HOME/.config/waybar/themes/Tokyo-Night.css"
    [dracula]="$HOME/.config/waybar/themes/Dracula.css"
    [nord]="$HOME/.config/waybar/themes/Nord.css"
    [catppuccin-mocha]="$HOME/.config/waybar/themes/Catppuccin-Mocha.css"
    [rose-pine]="$HOME/.config/waybar/themes/Rose-Pine.css"
)

declare -A HYPR_THEME=(
    [everforest]="$HOME/.config/hypr/themes/everforest.lua"
    [tokyo-night]="$HOME/.config/hypr/themes/tokyo-night.lua"
    [tokyo-dracula]="$HOME/.config/hypr/themes/tokyo-night.lua"
    [dracula]="$HOME/.config/hypr/themes/dracula.lua"
    [nord]="$HOME/.config/hypr/themes/nord.lua"
    [catppuccin-mocha]="$HOME/.config/hypr/themes/catppuccin-mocha.lua"
    [rose-pine]="$HOME/.config/hypr/themes/rose-pine.lua"
)

declare -A DUNST_THEME=(
    [everforest]="$HOME/.config/dunst/themes/everforest.conf"
    [tokyo-night]="$HOME/.config/dunst/themes/tokyo-night.conf"
    [tokyo-dracula]="$HOME/.config/dunst/themes/tokyo-night.conf"
    [dracula]="$HOME/.config/dunst/themes/dracula.conf"
    [nord]="$HOME/.config/dunst/themes/nord.conf"
    [catppuccin-mocha]="$HOME/.config/dunst/themes/catppuccin-mocha.conf"
    [rose-pine]="$HOME/.config/dunst/themes/rose-pine.conf"
)

declare -A FIREFOX_THEME=(
    [everforest]="{0e5c8ff0-b54b-4bd1-b33e-d5e016e066f0}"
    [tokyo-night]="{4520dc08-80f4-4b2e-982a-c17af42e5e4d}"
    [tokyo-dracula]="{4520dc08-80f4-4b2e-982a-c17af42e5e4d}"
    [dracula]="{7c7f5097-d453-4951-8638-d1055726a76b}"
    [catppuccin-mocha]="{f5525f34-4102-4f6e-8478-3cf23cfeff7a}"
)
FIREFOX_FALLBACK="{0e5c8ff0-b54b-4bd1-b33e-d5e016e066f0}"

declare -A WALL_DEFAULT=(
    [everforest]="$HOME/Wallpapers/arch-everforest.jpg"
)

theme_label() {
    case "$1" in
        everforest) echo "Everforest" ;;
        tokyo-night) echo "Tokyo Night" ;;
        tokyo-dracula) echo "Tokyo/Dracula Mix" ;;
        dracula) echo "Dracula" ;;
        catppuccin-mocha) echo "Catppuccin Mocha" ;;
        rose-pine) echo "Rose Pine" ;;
        *) echo "$1" ;;
    esac
}

choose_theme() {
    local current="$1" selection
    if ${NO_MENU:-false}; then
        selection="$current"
    else
        hyprctl eval 'hl.dispatch(hl.dsp.global("quickshell:themes"))' > /dev/null
        selection=""
    fi
    selection="${selection//$'\n'/}"
    selection="${selection//$'\r'/}"
    selection="${selection## }"
    selection="${selection%% }"
    [[ -n "$selection" ]] && echo "$selection" || echo ""
}

pick_wallpaper() {
    local -a files
    mapfile -t files < <("$WALLPAPER" list "$1")
    [[ ${#files[@]} -gt 0 ]] && printf '%s\n' "${files[RANDOM % ${#files[@]}]}"
}

apply_theme() {
    local theme="$1" firefox_pref wp clients

    [[ -n "${TERMINAL_THEME[$theme]:-}" ]] || { printf 'Unknown theme: %s\n' "$theme" >&2; return 1; }
    [[ -f "${TERMINAL_THEME[$theme]}" ]] || { printf 'Missing terminal theme: %s\n' "${TERMINAL_THEME[$theme]}" >&2; return 1; }
    [[ -f "${WAYBAR_THEME[$theme]}" ]] || return 1
    [[ -f "${HYPR_THEME[$theme]:-}" ]] || return 1
    [[ -f "${DUNST_THEME[$theme]:-}" ]] || return 1

    mkdir -p "$(dirname "$TERMINAL_ACTIVE")" "$(dirname "$WAYBAR_ACTIVE")" "$(dirname "$HYPR_ACTIVE")"
    cp "${TERMINAL_THEME[$theme]}" "$TERMINAL_ACTIVE"
    reload_terminal
    cp "${WAYBAR_THEME[$theme]}" "$WAYBAR_ACTIVE"
    cp "${HYPR_THEME[$theme]}" "$HYPR_ACTIVE"
    cp "${DUNST_THEME[$theme]}" "$DUNST_ACTIVE"
    "$(dirname -- "${BASH_SOURCE[0]}")/palette.py" "$theme" || printf 'Could not recolor the lock and login screens for %s\n' "$theme" >&2
    if command -v spicetify > /dev/null && [[ -d "$HOME/.config/spicetify/Themes/lain" ]]; then
        spicetify refresh -n -q || printf 'Could not refresh the spotify theme, run spicetify backup apply\n' >&2
    fi
    # gtk reads its css once, so an idle thunar daemon would keep the old colors
    # read the whole list first: grep -q on a pipe hangs up on hyprctl early, and the failed pipe reads as no window
    if pgrep -x Thunar > /dev/null && clients="$(hyprctl clients)" && ! grep -q '^\s*class: thunar$' <<< "$clients"; then
        thunar --quit || printf 'Could not restart thunar for the new theme\n' >&2
    fi

    echo "$theme" > "$STATE_FILE"
    mkdir -p "$(dirname "$NVIM_THEME_FILE")"
    echo "$theme" > "$NVIM_THEME_FILE"

    pkill -SIGUSR2 waybar 2>/dev/null || true
    hyprctl reload >/dev/null 2>&1 || true

    wp="$("$WALLPAPER" get "$theme")"
    if [[ -z "${wp:-}" || ! -f "$wp" ]]; then
        wp="${WALL_DEFAULT[$theme]:-}"
    fi
    if [[ -z "${wp:-}" || ! -f "$wp" ]]; then
        wp="$(pick_wallpaper "$theme" || true)"
    fi

    if [[ -n "${wp:-}" && -f "$wp" ]]; then
        "$WALLPAPER" set "$theme" "$wp" || printf 'Could not set the wallpaper %s\n' "$wp" >&2
    fi

    firefox_pref="${FIREFOX_THEME[$theme]:-$FIREFOX_FALLBACK}"
    if [[ -n "$firefox_pref" ]]; then
        for profile in "$HOME/.mozilla/firefox/"*.default*; do
            [[ -d "$profile" ]] || continue
            cat > "$profile/user.js" <<EOF
user_pref("extensions.activeThemeID", "$firefox_pref");
EOF
        done
    fi

    if pgrep -x dunst > /dev/null; then
        dunstctl reload || printf 'Could not reload dunst\n' >&2
    else
        systemctl --user import-environment WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE
        systemctl --user start dunst.service || printf 'Could not start dunst\n' >&2
    fi

    notify-send "Theme switched" "$(theme_label "$theme")" >/dev/null 2>&1 || true
}

main() {
    local current next
    current="$(cat "$STATE_FILE" 2>/dev/null || echo "${THEMES[0]}")"

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --apply-current) NO_MENU=true ;;
            --theme) shift; next="$1" ;;
            --no-menu) NO_MENU=true ;;
        esac
        shift
    done

    if [[ -z "${next:-}" ]]; then
        next="$(choose_theme "$current")"
    fi

    if [[ -z "${next:-}" ]]; then
        exit 0
    fi

    apply_theme "$next"
}

main "$@"
