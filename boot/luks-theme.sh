#!/usr/bin/env bash
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
CONF="/etc/mkinitcpio.conf"
SHARE="/usr/local/share/lain-tty"
HOOK="/etc/initcpio/hooks/lain-tty"
HOOK_INSTALL="/etc/initcpio/install/lain-tty"
UKI_DIR="/boot/EFI/Linux"

usage() {
    echo "Usage: $0 [--undo]" >&2
    exit 1
}

install_theme() {
    grep -Eq '^HOOKS=.*[ (]encrypt[ )]' "$CONF" || { echo "No encrypt hook in $CONF" >&2; exit 1; }

    sudo install -Dm644 -t "$SHARE" "$REPO/ly/palette.sh" "$REPO"/luks/lain-*.ans
    sudo install -Dm644 "$REPO/luks/hooks/lain-tty" "$HOOK"
    sudo install -Dm644 "$REPO/luks/install/lain-tty" "$HOOK_INSTALL"
    sudo rm -f /usr/lib/initcpio/hooks/fallout-tty /usr/lib/initcpio/install/fallout-tty
    sudo sed -i -E '/^HOOKS=/{s/ +(fallout-tty|lain-tty)//g; s/([ (])encrypt([ )])/\1lain-tty encrypt\2/}' "$CONF"

    # a copy that GRUB can still chainload if the new image does not boot
    sudo find "$UKI_DIR" -maxdepth 1 -name '*.efi' -exec cp -a {} {}.bak \;
}

remove_theme() {
    sudo sed -i -E '/^HOOKS=/s/ +lain-tty//g' "$CONF"
    sudo rm -rf "$SHARE" "$HOOK" "$HOOK_INSTALL"
}

[[ $# -le 1 ]] || usage
case "${1:-}" in
    "") install_theme ;;
    --undo) remove_theme ;;
    *) usage ;;
esac
grep '^HOOKS=' "$CONF"
sudo mkinitcpio -P
