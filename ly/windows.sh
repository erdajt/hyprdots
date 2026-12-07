#!/bin/sh

entry="$(efibootmgr | sed -n 's/^Boot\([0-9A-Fa-f]\{4\}\)\*\{0,1\} Windows Boot Manager.*/\1/p' | head -n 1)"
[ -n "$entry" ] || exit 1
efibootmgr -q -n "$entry" && systemctl reboot
