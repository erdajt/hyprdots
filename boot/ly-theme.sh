#!/usr/bin/env bash
set -euo pipefail

SOURCE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../ly" && pwd)"
LY_CFG="/etc/ly/config.ini"
LY_CFG_BAK="$LY_CFG.bak"
THEME_DIR="/etc/ly/lain"
LY_LANG="/etc/ly/lang/lain.ini"

usage() {
    echo "Usage: $0 [--undo]" >&2
    exit 1
}

install_theme() {
    if [[ ! -f "$LY_CFG_BAK" ]]; then
        sudo mv "$LY_CFG.bak-fallout" "$LY_CFG_BAK" 2>/dev/null || sudo cp -a "$LY_CFG" "$LY_CFG_BAK"
    fi
    sudo install -Dm755 -t "$THEME_DIR" "$SOURCE/palette.sh" "$SOURCE/windows.sh"
    sudo install -Dm644 "$SOURCE/lain.dur" "$THEME_DIR/lain.dur"
    sudo install -m644 "$SOURCE/lain.ini" "$LY_LANG"
    sudo install -m644 "$SOURCE/config.ini" "$LY_CFG"
    # the desktop writes its theme here on every switch, so it belongs to you
    [[ -O "$THEME_DIR/colors" ]] || sudo install -m644 -o "$(id -un)" -g "$(id -gn)" /dev/null "$THEME_DIR/colors"
    local palette="$HOME/.config/hypr/scripts/palette.py"
    [[ ! -x "$palette" ]] || "$palette" "$(cat "$HOME/.config/hypr/.theme-state" 2>/dev/null || echo rose-pine)"

    sudo rm -f /etc/systemd/system/ly.service.d/10-fallout.conf /usr/local/bin/fallout-tty-palette "$LY_CFG.bak-fallout"
    sudo rmdir /etc/systemd/system/ly.service.d 2>/dev/null || true
    sudo systemctl daemon-reload
}

remove_theme() {
    [[ -f "$LY_CFG_BAK" ]] || { echo "No backup at $LY_CFG_BAK" >&2; exit 1; }
    sudo mv -f "$LY_CFG_BAK" "$LY_CFG"
    sudo rm -rf "$THEME_DIR" "$LY_LANG"
}

# restarting ly on a tty with a session would end that session
restart_idle_ly() {
    local sessions unit tty
    sessions="$(loginctl list-sessions --no-legend)"
    while read -r unit _; do
        tty="${unit#ly@}"
        tty="${tty%.service}"
        if grep -qw -- "$tty" <<<"$sessions"; then
            echo "$tty has a session: the change shows there after the next reboot"
        else
            sudo systemctl restart "$unit"
            echo "Restarted ly on $tty"
        fi
    done < <(systemctl list-units --plain --no-legend --state=active 'ly@*.service')
}

[[ $# -le 1 ]] || usage
case "${1:-}" in
    "") install_theme ;;
    --undo) remove_theme ;;
    *) usage ;;
esac
restart_idle_ly
