#!/usr/bin/env bash
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
THEME_DIR="/boot/grub/themes/lain"
GRUB_DEFAULTS="/etc/default/grub"
GRUB_DEFAULTS_BAK="$GRUB_DEFAULTS.bak"
GRUB_CFG="/boot/grub/grub.cfg"
GRUB_D="/etc/grub.d"
# these list the same entries without the classes the icons hang on
STOCK_ENTRIES=("$GRUB_D/15_uki" "$GRUB_D/30_uefi-firmware")
LAIN_ENTRIES=("$GRUB_D/14_lain_uki" "$GRUB_D/30_lain_firmware")
FONT="/usr/share/fonts/TTF/CaskaydiaCoveNerdFontMono-Regular.ttf"
ICON_FONT="/usr/share/fonts/TTF/CaskaydiaCoveNerdFont-Regular.ttf"
TEXT_FAMILY="CaskaydiaCove Nerd Font Mono"
BASE="#191724"
OVERLAY="#26233a"
HIGHLIGHT_MED="#403d52"
MUTED="#6e6a86"
SUBTLE="#908caa"
TEXT="#e0def4"
GOLD="#f6c177"
ROSE="#ebbcba"
FOAM="#9ccfd8"
IRIS="#c4a7e7"
LOGO=("#   _^# # #_ #" "#__ #^# # # ^#")
LOGO_CELL=9

usage() {
    echo "Usage: $0 [--undo]" >&2
    exit 1
}

# cuts a drawn box into the nine pieces GRUB stretches: corners, edges and center
slice_box() {
    local box="$1" prefix="$2" side="$3" top="$4" bottom="$5" width height piece
    read -r width height < <(magick identify -format '%w %h\n' "$box")
    local center_x=$((width / 2)) center_y=$(((top + height - bottom) / 2))
    local right=$((width - side)) low=$((height - bottom))
    local -A geometry=(
        [nw]="${side}x${top}+0+0" [n]="1x${top}+${center_x}+0" [ne]="${side}x${top}+${right}+0"
        [w]="${side}x1+0+${center_y}" [c]="1x1+${center_x}+${center_y}" [e]="${side}x1+${right}+${center_y}"
        [sw]="${side}x${bottom}+0+${low}" [s]="1x${bottom}+${center_x}+${low}" [se]="${side}x${bottom}+${right}+${low}"
    )
    for piece in "${!geometry[@]}"; do
        magick "$box" -crop "${geometry[$piece]}" +repage "PNG32:${prefix}_$piece.png"
    done
    rm -- "$box"
}

draw_logo() {
    local out="$1" row column block x y blocks=()
    for row in 0 1; do
        for ((column = 0; column < ${#LOGO[row]}; column++)); do
            block="${LOGO[row]:column:1}"
            x=$((column * LOGO_CELL))
            y=$((row * 2 * LOGO_CELL))
            [[ "$block" == [#^] ]] && blocks+=(-draw "rectangle $x,$y $((x + LOGO_CELL - 1)),$((y + LOGO_CELL - 1))")
            [[ "$block" == [#_] ]] && blocks+=(-draw "rectangle $x,$((y + LOGO_CELL)) $((x + LOGO_CELL - 1)),$((y + 2 * LOGO_CELL - 1))")
        done
    done
    magick -size "$((${#LOGO[0]} * LOGO_CELL))x$((4 * LOGO_CELL))" xc:none -fill "$ROSE" "${blocks[@]}" "PNG32:$out"
}

draw_text() {
    local out="$1" markup="$2"
    magick -background none "pango:<span font_family='$TEXT_FAMILY' font_size='11pt'>$markup</span>" "PNG32:$out"
}

draw_icon() {
    local out="$1" glyph="$2" color="$3"
    magick -background none -fill "$color" -font "$ICON_FONT" -pointsize 160 "label:$glyph" \
        -trim +repage -resize 26x26 -gravity center -extent 28x28 "PNG32:$out"
}

build_theme() {
    local build="$1" size
    cp "$REPO/grub/theme.txt" "$REPO/grub/background.png" "$build/"
    for size in 14 18; do
        grub-mkfont -n Lain -s "$size" -r 0x20-0x7e -o "$build/lain-$size.pf2" "$FONT"
    done

    # the top edge holds the header and the bottom edge the key hints, each behind a divider
    magick -size 400x300 xc:none -fill "${BASE}e6" -stroke "$IRIS" -draw 'roundrectangle 0.5,0.5 398.5,298.5 10,10' \
        -stroke "$HIGHLIGHT_MED" -draw 'line 1,111 398,111' -draw 'line 1,258 398,258' "PNG32:$build/menu.png"
    slice_box "$build/menu.png" "$build/menu" 14 122 52
    magick -size 100x40 xc:none -fill "${HIGHLIGHT_MED}e6" -stroke "${IRIS}99" \
        -draw 'roundrectangle 0.5,0.5 98.5,38.5 6,6' "PNG32:$build/select.png"
    slice_box "$build/select.png" "$build/select" 6 6 6
    magick -size 40x40 xc:none -fill "$BASE" -stroke "$IRIS" -draw 'rectangle 0.5,0.5 38.5,38.5' "PNG32:$build/terminal.png"
    slice_box "$build/terminal.png" "$build/terminal" 8 8 8

    # GRUB makes the countdown bar at least 28px tall: clear edges leave a 4px track over the divider
    magick -size 1x12 xc:none "PNG32:$build/bar_n.png"
    cp "$build/bar_n.png" "$build/bar_s.png"
    magick -size 1x1 "xc:$HIGHLIGHT_MED" "PNG32:$build/bar_c.png"
    magick -size 1x1 "xc:$ROSE" "PNG32:$build/elapsed_c.png"

    draw_logo "$build/logo.png"
    draw_text "$build/title.png" "<span foreground='$SUBTLE'>present day, present time</span>"
    draw_text "$build/line1.png" \
        "<span foreground='$TEXT'>copland os enterprise</span><span foreground='$MUTED'> // </span><span foreground='$FOAM'>navi</span>"
    draw_text "$build/line2.png" \
        "<span foreground='$GOLD'>layer 00</span><span foreground='$MUTED'> :: </span><span foreground='$SUBTLE'>the wired asks where you wake up</span>"
    magick -size 612x110 xc:none "$build/title.png" -geometry +10+7 -composite \
        "$build/logo.png" -geometry +10+52 -composite \
        "$build/line1.png" -geometry +160+50 -composite "$build/line2.png" -geometry +160+74 -composite \
        "PNG32:$build/header.png"
    draw_text "$build/keys.png" \
        "<span foreground='$TEXT' background='$OVERLAY'> enter </span><span foreground='$MUTED'> boot    </span><span foreground='$TEXT' background='$OVERLAY'> e </span><span foreground='$MUTED'> edit    </span><span foreground='$TEXT' background='$OVERLAY'> c </span><span foreground='$MUTED'> command line</span>"
    magick -size 612x40 xc:none "$build/keys.png" -gravity center -composite "PNG32:$build/footer.png"
    rm -- "$build/title.png" "$build/logo.png" "$build/line1.png" "$build/line2.png" "$build/keys.png"

    mkdir "$build/icons"
    draw_icon "$build/icons/arch.png" $'' "$FOAM"
    draw_icon "$build/icons/windows.png" $'' "$IRIS"
    draw_icon "$build/icons/firmware.png" $'' "$GOLD"
}

install_theme() {
    local build
    [[ -f "$FONT" && -f "$ICON_FONT" ]] || { echo "Missing the CaskaydiaCove Nerd Font" >&2; exit 1; }
    build="$(mktemp -d)"
    trap "rm -rf -- '$build'" EXIT
    build_theme "$build"

    sudo rm -rf "$THEME_DIR"
    sudo install -Dm644 -t "$THEME_DIR" "$build"/*.*
    sudo install -Dm644 -t "$THEME_DIR/icons" "$build"/icons/*
    sudo install -m755 -t "$GRUB_D" "$REPO/grub/14_lain_uki" "$REPO/grub/30_lain_firmware"
    sudo chmod -x "${STOCK_ENTRIES[@]}"
    [[ -f "$GRUB_DEFAULTS_BAK" ]] || sudo cp -a "$GRUB_DEFAULTS" "$GRUB_DEFAULTS_BAK"
    sudo sed -i -e '/^GRUB_THEME=/d' -e '/^GRUB_DISABLE_BOOTNEXT=/d' \
        -e 's/^GRUB_GFXMODE=.*/GRUB_GFXMODE=1920x1080,auto/' "$GRUB_DEFAULTS"
    printf '%s\n' "GRUB_THEME=$THEME_DIR/theme.txt" "GRUB_DISABLE_BOOTNEXT=true" | sudo tee -a "$GRUB_DEFAULTS" >/dev/null
}

remove_theme() {
    sudo test -f "$GRUB_DEFAULTS_BAK" || { echo "No backup at $GRUB_DEFAULTS_BAK" >&2; exit 1; }
    sudo mv -f "$GRUB_DEFAULTS_BAK" "$GRUB_DEFAULTS"
    sudo rm -rf "$THEME_DIR" "${LAIN_ENTRIES[@]}"
    sudo chmod +x "${STOCK_ENTRIES[@]}"
}

[[ $# -le 1 ]] || usage
case "${1:-}" in
    "") install_theme ;;
    --undo) remove_theme ;;
    *) usage ;;
esac
sudo cp -a "$GRUB_CFG" "$GRUB_CFG.bak"
sudo grub-mkconfig -o "$GRUB_CFG"
if ! sudo grep -Eq '^[[:space:]]*(uki$|chainloader /EFI/Linux/)' "$GRUB_CFG"; then
    sudo cp -a "$GRUB_CFG.bak" "$GRUB_CFG"
    echo "The new menu has no kernel entry: kept the previous $GRUB_CFG" >&2
    exit 1
fi
