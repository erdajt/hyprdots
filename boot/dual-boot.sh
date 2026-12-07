#!/usr/bin/env bash
set -euo pipefail

WINDOWS_ENTRY="/etc/grub.d/29_windows"
GRUB_CFG="/boot/grub/grub.cfg"

firmware="$(efibootmgr)"
esp_partuuid="$(sed -n 's/.*Windows Boot Manager.*GPT,\([0-9a-f-]*\),.*/\1/p' <<<"$firmware" | head -n 1)"
[[ -n "$esp_partuuid" ]] || { echo "No Windows Boot Manager entry in the firmware" >&2; exit 1; }
esp_uuid="$(lsblk -no UUID "/dev/disk/by-partuuid/$esp_partuuid")"
[[ -n "$esp_uuid" ]] || { echo "Cannot find the filesystem on partition $esp_partuuid" >&2; exit 1; }

sudo tee "$WINDOWS_ENTRY" >/dev/null <<ENTRY
#!/bin/sh
exec tail -n +3 \$0
menuentry 'Windows' --class windows --class os {
    insmod part_gpt
    insmod fat
    search --no-floppy --fs-uuid --set=root $esp_uuid
    chainloader /EFI/Microsoft/Boot/bootmgfw.efi
}
ENTRY
sudo chmod 755 "$WINDOWS_ENTRY"
sudo cp -a "$GRUB_CFG" "$GRUB_CFG.bak"
sudo grub-mkconfig -o "$GRUB_CFG"

booted="$(sed -n 's/^BootCurrent: //p' <<<"$firmware")"
others="$(sed -n 's/^BootOrder: //p' <<<"$firmware" | tr ',' '\n' | grep -vx "$booted" | paste -sd, -)"
sudo efibootmgr -q -o "$booted${others:+,$others}"
efibootmgr | grep -E '^Boot(Order|[0-9A-F]{4})'
