#!/usr/bin/env bash
set -euo pipefail

WINDOWS_ENTRY="/etc/grub.d/29_windows"
GRUB_CFG="/boot/grub/grub.cfg"
GRUB_LABEL="GRUB"
GRUB_LOADER='\EFI\BOOT\BOOTX64.EFI'

grub_entry() {
    efibootmgr | sed -n "s/^Boot\([0-9A-F]\{4\}\)\*\{0,1\} $GRUB_LABEL\t.*/\1/p" | head -n 1
}

firmware="$(efibootmgr)"
esp_partuuid="$(sed -n 's/.*Windows Boot Manager.*GPT,\([0-9a-f-]*\),.*/\1/p' <<<"$firmware" | head -n 1)"
[[ -n "$esp_partuuid" ]] || { echo "No Windows Boot Manager entry in the firmware" >&2; exit 1; }
esp_uuid="$(lsblk -no UUID "/dev/disk/by-partuuid/$esp_partuuid")"
[[ -n "$esp_uuid" ]] || { echo "Cannot find the filesystem on partition $esp_partuuid" >&2; exit 1; }

sudo tee "$WINDOWS_ENTRY" >/dev/null <<ENTRY
#!/bin/sh
exec tail -n +3 \$0
menuentry 'windows' --class windows --class os {
    insmod part_gpt
    insmod fat
    search --no-floppy --fs-uuid --set=root $esp_uuid
    chainloader /EFI/Microsoft/Boot/bootmgfw.efi
}
ENTRY
sudo chmod 755 "$WINDOWS_ENTRY"
sudo cp -a "$GRUB_CFG" "$GRUB_CFG.bak"
sudo grub-mkconfig -o "$GRUB_CFG"

# a named entry is what the firmware setup lists; some boards keep their own order anyway, see the README
esp="$(findmnt -no SOURCE /boot)"
sudo test -f "/boot${GRUB_LOADER//\\//}" || { echo "No GRUB at $GRUB_LOADER on $esp" >&2; exit 1; }
[[ -n "$(grub_entry)" ]] || sudo efibootmgr -q --create --disk "/dev/$(lsblk -no PKNAME "$esp")" \
    --part "$(lsblk -no PARTN "$esp")" --label "$GRUB_LABEL" --loader "$GRUB_LOADER"
first="$(grub_entry)"
others="$(efibootmgr | sed -n 's/^BootOrder: //p' | tr ',' '\n' | grep -vx "$first" | paste -sd, -)"
sudo efibootmgr -q -o "$first${others:+,$others}"
efibootmgr | grep -E '^Boot(Order|[0-9A-F]{4})' | cut -f1
