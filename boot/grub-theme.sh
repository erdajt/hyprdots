#!/usr/bin/env bash
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
THEME_DIR="/boot/grub/themes/lain"
GRUB_DEFAULTS="/etc/default/grub"
GRUB_DEFAULTS_BAK="$GRUB_DEFAULTS.bak"
GRUB_CFG="/boot/grub/grub.cfg"
FONT="/usr/share/fonts/TTF/CaskaydiaCoveNerdFontMono-Regular.ttf"
BASE="#191724"
BORDER="#c4a7e7"
SELECTION="#403d52"

usage() {
    echo "Usage: $0 [--undo]" >&2
    exit 1
}

build_theme() {
    local build="$1" size corner
    cp "$REPO/grub/theme.txt" "$build/"
    magick "$REPO/Wallpapers/lain.png" -fill "$BASE" -colorize 40 -strip "PNG24:$build/background.png"
    for size in 14 18; do
        grub-mkfont -n Lain -s "$size" -r 0x20-0x7e -o "$build/lain-$size.pf2" "$FONT"
    done

    # the top and bottom edges are 34px tall: they hold the header and footer labels
    magick -size 1x1 "xc:$BASE" "PNG24:$build/menu_c.png"
    magick -size 1x1 "xc:$SELECTION" "PNG24:$build/select_c.png"
    magick -size 2x1 "xc:$BORDER" "PNG24:$build/menu_w.png"
    cp "$build/menu_w.png" "$build/menu_e.png"
    for corner in nw ne sw se; do
        magick -size 2x34 "xc:$BORDER" "PNG24:$build/menu_$corner.png"
    done
    magick -size 1x34 "xc:$BASE" -fill "$BORDER" -draw 'rectangle 0,0 0,1' \
        -fill "$SELECTION" -draw 'point 0,33' "PNG24:$build/menu_n.png"
    magick "$build/menu_n.png" -flip "PNG24:$build/menu_s.png"
}

install_theme() {
    local build
    [[ -f "$FONT" ]] || { echo "Missing font $FONT" >&2; exit 1; }
    build="$(mktemp -d)"
    trap "rm -rf -- '$build'" EXIT
    build_theme "$build"

    sudo rm -rf "$THEME_DIR"
    sudo install -Dm644 -t "$THEME_DIR" "$build"/*
    [[ -f "$GRUB_DEFAULTS_BAK" ]] || sudo cp -a "$GRUB_DEFAULTS" "$GRUB_DEFAULTS_BAK"
    sudo sed -i -e '/^GRUB_THEME=/d' -e 's/^GRUB_GFXMODE=.*/GRUB_GFXMODE=1920x1080,auto/' "$GRUB_DEFAULTS"
    echo "GRUB_THEME=$THEME_DIR/theme.txt" | sudo tee -a "$GRUB_DEFAULTS" >/dev/null
}

remove_theme() {
    sudo test -f "$GRUB_DEFAULTS_BAK" || { echo "No backup at $GRUB_DEFAULTS_BAK" >&2; exit 1; }
    sudo mv -f "$GRUB_DEFAULTS_BAK" "$GRUB_DEFAULTS"
    sudo rm -rf "$THEME_DIR"
}

[[ $# -le 1 ]] || usage
case "${1:-}" in
    "") install_theme ;;
    --undo) remove_theme ;;
    *) usage ;;
esac
sudo cp -a "$GRUB_CFG" "$GRUB_CFG.bak"
sudo grub-mkconfig -o "$GRUB_CFG"
