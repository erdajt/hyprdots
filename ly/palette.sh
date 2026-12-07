#!/bin/sh

if [ "${1:-}" = session ]; then
    shift
    [ -t 1 ] && printf '\033]R'
    exec "$@"
fi

[ -t 1 ] || exit 0

colors="191724 eb6f92 31748f f6c177 9ccfd8 c4a7e7 ebbcba e0def4 6e6a86 1f1d2e 26233a 403d52 524f67 c4a7e7 908caa e0def4"
# the console only paints its first eight slots behind a glyph, so the shaded picture wants the dark tones there
[ "${1:-}" = shades ] &&
    colors="191724 26233a 403d52 524f67 6e6a86 908caa ebbcba e0def4 eb6f92 31748f f6c177 9ccfd8 c4a7e7 1f1d2e 21202e e0def4"

slot=0
for color in $colors; do
    printf '\033]P%x%s' "$slot" "$color"
    slot=$((slot + 1))
done
printf '\033[2J\033[H'
