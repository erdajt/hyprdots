#!/bin/sh
# Paints the console in the desktop's current theme, which palette.py writes to colors in palette roles order.

if [ "${1:-}" = session ]; then
    shift
    [ -t 1 ] && printf '\033]R'
    exec "$@"
fi

[ -t 1 ] || exit 0

mode="${1:-}"
roles="191724 eb6f92 31748f f6c177 9ccfd8 c4a7e7 ebbcba e0def4 6e6a86 1f1d2e 26233a 403d52 524f67 c4a7e7 908caa e0def4"
file="${LY_COLORS:-$(dirname "$0")/colors}"
if [ -r "$file" ]; then
    theme="$(head -n 1 "$file")"
    if printf '%s\n' "$theme" | grep -Eqx '([0-9a-fA-F]{6} ){15}[0-9a-fA-F]{6}'; then
        roles="$theme"
    else
        echo "palette.sh: $file is not sixteen colors, using rose pine" >&2
    fi
fi

# base love pine gold foam iris rose text muted surface overlay highlight_med highlight_high iris_bright subtle text_bright
# shellcheck disable=SC2086
set -- $roles
colors="$*"
# the console only paints its first eight slots behind a glyph, so the shaded picture wants the dark tones there.
# slot 11 is only used by ly's text and clock, so they stand out from the picture in the theme's rose
[ "$mode" = shades ] &&
    colors="$1 ${11} ${12} ${13} $9 ${15} $7 $8 $2 $3 $4 $7 $6 ${10} ${10} $8"

slot=0
for color in $colors; do
    printf '\033]P%x%s' "$slot" "$color"
    slot=$((slot + 1))
done
printf '\033[2J\033[H'
