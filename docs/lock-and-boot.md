# lock and boot

the lain look runs from power on to the desktop: grub, the luks prompt, ly, and hyprlock. the pictures below come from the real programs: grub and the initramfs hook booted in qemu, ly in a pseudo terminal drawn with the console font, hyprlock in hyprland.

## lock screen

![lock screen](../screenshots/lain/hyprlock.png)

super + alt + l locks. it is the luks screen again, the same animated face and prompt window, with a block clock and the date. it follows the current theme. esc clears what you typed.

`hypr/hyprlock.conf` draws the picture as a text label that shows the next line of the frames file every 80 ms, and `hypr/scripts/lock-clock.sh` prints the clock into its panel. clock, password field and the wrong password line sit on the picture's 8x16 cell grid, counted from the centre of a 1920x1080 picture. animating costs about a quarter of a cpu core while locked.

regenerate the frames:

```bash
python3 art/console_art.py art/src/luks.webp hypr/hyprlock/lain.pango --format markup \
    --gamma 1.2 --window-center 0.7 --columns 240 --lines 67
```

## login screen

![login screen](../screenshots/lain/ly.png)

ly 1.4 on the console, lain's room as animated ascii behind the login box, with vi keys. it starts in insert mode; esc gives normal mode (h/j/k/l move and cycle), i goes back to typing. f3 suspends, f8 reboots into windows.

it wears the desktop's theme: every theme switch writes the colors to `/etc/ly/lain/colors`, which `boot/ly-theme.sh` hands to you, and `ly/palette.sh` paints the console with them before ly draws. the clock and the text use the theme's rose so they stand out from the room.

```bash
boot/ly-theme.sh          # install
boot/ly-theme.sh --undo   # restore the previous config
```

it needs sudo and restarts ly only on ttys without a session, so the tty you are on changes after the next reboot. the background is made for a 240x67 console, 1920x1080 with an 8x16 font. for another picture or size:

```bash
python3 art/console_art.py art/src/ly.gif ly/lain.dur --format dur --gamma 1.3 --columns 240 --lines 67
```

## grub

![grub](../screenshots/lain/grub.png)

```bash
boot/grub-theme.sh          # theme and menu entries
boot/grub-theme.sh --undo   # stock entries back
```

it builds the theme from `grub/` and the CaskaydiaCove Nerd Font. grub only draws icons for entries with a class, which the stock `uki` and firmware entries lack, so it installs `14_lain_uki` and `30_lain_firmware` into `/etc/grub.d` and switches `15_uki` and `30_uefi-firmware` off. run it again after adding or removing a kernel, or when a grub update brings the stock firmware entry back. the previous menu stays as `/boot/grub/grub.cfg.bak`.

## luks prompt

![luks](../screenshots/lain/luks.png)

```bash
boot/luks-theme.sh          # initramfs hook before encrypt
boot/luks-theme.sh --undo   # remove it
```

it rebuilds every unified kernel image and first copies each to `<name>.efi.bak`. if the new one does not boot, press c in grub and run `chainloader /EFI/Linux/<name>.efi.bak` then `boot`. the hook asks for the passphrase itself and unlocks the volume; esc, or anything it cannot handle, falls back to the plain `encrypt` prompt. screens exist for 240x67 and 100x37 consoles and the hook picks by framebuffer size.

## dual boot

```bash
boot/dual-boot.sh
```

adds a windows entry to grub, registers a firmware entry named GRUB and puts it first. some boards rebuild the boot order from their own setup at every start; the msi board this was written on put windows back twice. there, set it in the firmware setup under boot, hard disk priorities: GRUB first.

## regenerating the boot pictures

```bash
python3 art/console_art.py art/src/luks.webp luks/lain-240x67.ans --format steps \
    --gamma 1.2 --window-center 0.7 --frame-seconds 0.08 --columns 240 --lines 67
python3 art/console_art.py art/src/grub.png /tmp/grub.png --format png \
    --gravity north --gamma 0.8 --columns 320 --lines 90
magick /tmp/grub.png -resize 1920x1080 -strip PNG24:grub/background.png
```
