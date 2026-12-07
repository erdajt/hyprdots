#!/usr/bin/env bash
set -euo pipefail

DIGITS=(111101101101111 010110010010111 111001111100111 111001111001111 101101111001001
        111100111001111 111100111101111 111001001001001 111101111101111 111101111001111)
COLON=01010
COLUMNS=34

time="$(date +%H%M)"
day="$(date +'%A, %d %B %Y')"

clock=""
for row in 0 1 2 3 4; do
    pixels=""
    for place in 0 1 2 3; do
        [[ $place == 2 ]] && pixels+="${COLON:row:1}0"
        pixels+="${DIGITS[${time:place:1}]:row*3:3}0"
    done
    pixels="${pixels%0}"
    pixels="${pixels//1/██}"
    clock+="${pixels//0/  }"$'\n'
done

printf '<span %s><span color="#%s">%s</span>\n<span color="#%s">%*s</span></span>' \
    "$1" "$2" "$clock" "$3" $(( (COLUMNS + ${#day}) / 2 )) "${day,,}"
