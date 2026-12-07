<div align="center">

# Hyprdots

*Hyprland rice with seamless theme switching*

One command transforms your entire desktop: window borders, status bars, terminals, notifications, and browser.

[Features](#features) • [Themes](#themes) • [Installation](#installation) • [Usage](#usage)

---

</div>

## Themes

<div align="center">

### Rose Pine
*Soft muted palette with warm accents*

<table>
<tr>
<td width="50%">

![Rose Pine](screenshots/rose-pine/theme.png)

</td>
<td width="50%">

![Rose Pine Details](screenshots/rose-pine/theme2.png)

</td>
</tr>
</table>

Moon-like terminal background with pink cursor highlights and purple-teal waybar.

---

### Nord
*Arctic frost-inspired colors*

<table>
<tr>
<td width="50%">

![Nord](screenshots/nord/theme.png)

</td>
<td width="50%">

![Nord Details](screenshots/nord/theme2.png)

</td>
</tr>
</table>

Clean ice-blue highlights with excellent readability.

---

### Tokyo Dracula
*Fusion of neon vibes and vampiric aesthetics*

<table>
<tr>
<td width="50%">

![Tokyo Dracula](screenshots/tokyo-dracula/theme.png)

</td>
<td width="50%">

![Tokyo Dracula Details](screenshots/tokyo-dracula/theme2.png)

</td>
</tr>
</table>

Rich purples with electric accents for late-night sessions.

---

### Everforest
*Natural forest-inspired calm*

<table>
<tr>
<td width="50%">

![Everforest](screenshots/everforest/theme.png)

</td>
<td width="50%">

![Everforest Details](screenshots/everforest/theme2.png)

</td>
</tr>
</table>

Warm greens and earthy tones, easy on the eyes. **Default theme.**

---

### Catppuccin Mocha
*Soothing pastel sophistication*

<table>
<tr>
<td width="50%">

![Catppuccin](screenshots/catppuccin/theme.png)

</td>
<td width="50%">

![Catppuccin Details](screenshots/catppuccin/theme2.png)

</td>
</tr>
</table>

Dark mocha background with balanced accent colors.

---

### Tokyo Night
*Neon-lit streets after dark*

<table>
<tr>
<td width="50%">

![Tokyo Night](screenshots/tokyonight/theme.png)

</td>
<td width="50%">

![Tokyo Night Details](screenshots/tokyonight/theme2.png)

</td>
</tr>
</table>

Deep blues and purples with vibrant highlights.

---

### Dracula
*Classic vampire elegance*

<table>
<tr>
<td width="50%">

![Dracula](screenshots/dracula/theme.png)

</td>
<td width="50%">

![Dracula Details](screenshots/dracula/theme2.png)

</td>
</tr>
</table>

Purple backgrounds with pink-cyan accents. High contrast.

</div>

---

## Features

### Unified Theme System
One command switches everything. No manual edits, no restarts.

**What changes:**
- Hyprland window borders and decorations
- Waybar panels and widgets
- Ghostty or Alacritty terminal colors and cursor, selected in one config file
- Wofi launcher and menus
- Dunst notifications
- Firefox browser theme
- Neovim default colorscheme

**What persists:**
- Per-theme wallpaper memory
- Theme state across reboots
- All Neovim themes remain available

### Wallpaper Management
Each theme remembers your last wallpaper. Switch back to Rose Pine and your wallpaper is already set.

```
~/Wallpapers/           Shared across all themes
~/Wallpapers/rose-pine/ Rose Pine exclusives
~/Wallpapers/nord/      Nord exclusives
~/Wallpapers/tokyonight/Tokyo Night exclusives
```

Theme wallpapers appear first in the picker, then shared wallpapers.

### Notification Theming
Dunst notifications match your active theme and follow your mouse across monitors.

### Launcher & Pickers
Wofi menus fully themed with solid backgrounds and consistent spacing.

---

## Installation

### Dependencies
```bash
hyprland hyprlock waybar ghostty alacritty wofi dunst firefox neovim imagemagick python
```

Install the terminal you intend to use; both config directories are included.
The Ghostty configuration uses options available in Ghostty 1.3 or newer.
Terminal text uses `CaskaydiaCove Nerd Font` from Arch's
`ttf-cascadia-code-nerd` package, with SemiBold Italic as the normal face.

### Setup
```bash
cd ~
git clone https://github.com/erdajt/hyprdots

cd ~/.config
ln -sf ~/hyprdots/hypr hypr
ln -sf ~/hyprdots/waybar waybar
ln -sf ~/hyprdots/alacritty alacritty
ln -sf ~/hyprdots/ghostty ghostty
ln -sf ~/hyprdots/wofi wofi
ln -sf ~/hyprdots/dunst dunst
ln -sf ~/hyprdots/.zshrc ~/.zshrc

mkdir -p ~/Wallpapers/{rose-pine,nord,tokyonight,everforest,catppuccin,dracula,tokyo-dracula}
rsync -av ~/hyprdots/Wallpapers/ ~/Wallpapers/

mkdir -p ~/.config/fontconfig/conf.d
cp ~/hyprdots/fontconfig/conf.d/99-cascadia-hinting.conf ~/.config/fontconfig/conf.d/
cp ~/hyprdots/fontconfig/fonts.conf ~/.config/fontconfig/fonts.conf
```

Hyprland loads `hypr/hyprland.lua`, with separate modules for monitors, input,
applications, keybindings, window rules, appearance, and animations. Theme palettes
live in `hypr/themes/*.lua`. `terminal.conf` and `hyprlock.conf` keep their own formats.

Sync covers the apps already in this repository. Credentials, private keys,
runtime locks, unrelated app profiles, and `hypr/.wallpaper-state` stay local.
The theme picker recreates wallpaper history when needed.

Set default theme:
```bash
~/.config/hypr/scripts/theme-toggle.sh --theme everforest --no-menu
```

---

## Usage

### Terminal Selection

Edit `~/.config/hypr/terminal.conf`:

```bash
TERMINAL=ghostty
```

Use `TERMINAL=alacritty` to switch. **Super+Q** launches the selected terminal,
and **Super+Shift+T** opens the desktop theme picker. The launcher reads this
file each time; after initially installing these configs, run `hyprctl reload`
to load the bindings. Changing `TERMINAL` later requires no Hyprland edits.

Paths are selected automatically:

| Terminal | Default config | Theme files |
| --- | --- | --- |
| Ghostty | `~/.config/ghostty/config.ghostty` | `~/.config/ghostty/themes/*.conf` |
| Alacritty | `~/.config/alacritty/alacritty.toml` | `~/.config/alacritty/themes/*.toml` |

The terminal paths also respect `XDG_CONFIG_HOME`. Optional overrides belong
in the same `terminal.conf` file:

```bash
TERMINAL=ghostty
TERMINAL_CONFIG="$HOME/.config/ghostty/config.ghostty"
TERMINAL_THEMES="$HOME/.config/ghostty/themes"
```

`TERMINAL_CONFIG` is the main config **file**. `TERMINAL_THEMES` defaults to a
`themes` directory beside that file. The selected theme is copied to
`active.conf` for Ghostty or `active.toml` for Alacritty. When using custom
paths, make sure the main config imports that active file. Clear explicit
overrides when changing terminals if you want the automatic paths again.

Theme switching updates the selected terminal. When you change terminals,
the next Super+Q launch applies the saved desktop theme to the newly selected
terminal. Both ship with the same seven color palettes in their native formats.

**Super+Shift+A/D** lowers/raises opacity in the focused terminal. Keep both
config directories installed: the shared opacity integration uses
`ghostty/manage.py` and `alacritty/opacity.sh`, even when only one terminal
application is installed.

Ghostty starts in the home directory, uses a nonblinking block cursor, and
disables quit confirmations, resize overlays, and notification toasts.
Its current font size, opacity, and scrolling preferences live in
`ghostty/config.ghostty` and are independent of monitor scaling.

### Ghostty on systemd 262

For Ghostty 1.3.1's service startup issue, this repository includes a user
service override using `Type=simple`. Install it only when needed:

```bash
mkdir -p ~/.config/systemd/user/app-com.mitchellh.ghostty.service.d
cp ~/hyprdots/systemd/user/app-com.mitchellh.ghostty.service.d/compat.conf \
   ~/.config/systemd/user/app-com.mitchellh.ghostty.service.d/
systemctl --user daemon-reload
```

### Theme Switching

**Interactive picker:**
```bash
~/.config/hypr/scripts/theme-toggle.sh
```

**Direct switch:**
```bash
~/.config/hypr/scripts/theme-toggle.sh --theme rose-pine --no-menu
~/.config/hypr/scripts/theme-toggle.sh --theme nord --no-menu
~/.config/hypr/scripts/theme-toggle.sh --theme tokyo-dracula --no-menu
```

**Available themes:**
`everforest` • `rose-pine` • `nord` • `tokyo-night` • `tokyo-dracula` • `dracula` • `catppuccin-mocha`

### Lock Screen

**Super+Alt+L** runs hyprlock with the LUKS screen: the same animated face and
prompt window, plus a block clock with the date. It is Rose Pine whatever the
desktop theme is. **Esc** clears what was typed.

![Lock screen](screenshots/lain/hyprlock.png)

`hypr/hyprlock.conf` draws the picture as a text label that shows the next
line of `hypr/hyprlock/lain.pango` every 80 ms, and
`hypr/scripts/lock-clock.sh` prints the clock into its panel. The clock, the
password field and the wrong password line sit on the picture's 8x16 cell
grid, counted from the centre of a 1920x1080 picture. Animating it costs about
a quarter of a CPU core while the screen is locked.

Regenerate the frames with:

```bash
python3 art/console_art.py art/src/luks.webp hypr/hyprlock/lain.pango --format markup \
    --gamma 1.2 --window-center 0.7 --columns 240 --lines 67
```

### Login Screen

`ly/` is a Rose Pine login screen for ly 1.4 on the Linux console: Lain's room
as animated ASCII behind the login box, with vi keys. It starts in insert mode; **Esc** enters
normal mode (**h/j/k/l** to move and cycle), **i** returns to typing.
**F3** suspends and **F8** reboots into Windows.

![Login screen](screenshots/lain/ly.png)

```bash
~/hyprdots/boot/ly-theme.sh          # install
~/hyprdots/boot/ly-theme.sh --undo   # restore the previous config
```

The installer needs sudo and restarts ly only on ttys without a session, so
the tty you are logged in on changes after the next reboot.

The background is made for a 240x67 console (1920x1080 with an 8x16 font).
Regenerate it from another image or animation, or for another size:

```bash
python3 art/console_art.py art/src/ly.gif ly/lain.dur --format dur --gamma 1.3 --columns 240 --lines 67
```

### Boot Screens

The look carries through the boot, each stage with its own picture: a GRUB
theme, then a passphrase window over an animated face at the LUKS prompt.

![GRUB menu](screenshots/lain/grub.png)

![LUKS passphrase prompt](screenshots/lain/luks.png)

The pictures here come from the real programs under test: GRUB and the
initramfs hook booted in QEMU, ly run in a pseudo-terminal and drawn with the
console font, hyprlock in a nested Hyprland.

```bash
~/hyprdots/boot/grub-theme.sh        # GRUB theme and menu entries, --undo restores the stock ones
~/hyprdots/boot/luks-theme.sh        # initramfs hook before encrypt, --undo removes it
~/hyprdots/boot/dual-boot.sh         # Windows entry in GRUB, GRUB first in the firmware
```

All three need sudo and keep the previous menu as `/boot/grub/grub.cfg.bak`.

`grub-theme.sh` builds the theme from `grub/` and the CaskaydiaCove Nerd Font.
GRUB only draws icons for entries that carry a class, which the stock `uki`
and firmware entries do not, so it installs `14_lain_uki` and
`30_lain_firmware` into `/etc/grub.d` and switches `15_uki` and
`30_uefi-firmware` off. Run it again after adding or removing a kernel, or if
a GRUB update brings the stock firmware entry back.

`luks-theme.sh` rebuilds every unified kernel image and first copies each to
`<name>.efi.bak`; if the new one does not boot, press **c** in GRUB and run
`chainloader /EFI/Linux/<name>.efi.bak` then `boot`. The hook asks for the
passphrase itself and unlocks the volume; **Esc**, or anything it cannot
handle, falls back to the plain `encrypt` prompt.

`dual-boot.sh` registers a firmware entry named GRUB and puts it first. Some
boards rebuild that order from their own setup at every start: the MSI one this
was written on put Windows back twice. There the order has to be set in the
firmware setup itself, under Boot, in the hard disk priorities: GRUB first.

The LUKS screen exists for 240x67 and 100x37 consoles and the hook picks by
framebuffer size. Regenerate the screens and the GRUB background with:

```bash
python3 art/console_art.py art/src/luks.webp luks/lain-240x67.ans --format steps \
    --gamma 1.2 --window-center 0.7 --frame-seconds 0.08 --columns 240 --lines 67
python3 art/console_art.py art/src/grub.png /tmp/grub.png --format png \
    --gravity north --gamma 0.8 --columns 320 --lines 90
magick /tmp/grub.png -resize 1920x1080 -strip PNG24:grub/background.png
```

`art/quote_wall.py` redraws an image as the quote wall of `Wallpapers/dynamic/lain*.png`.

### Wallpaper Picker
```bash
~/.config/hypr/scripts/wallpicker.sh
```
Theme wallpapers first, then shared. Choice remembered per theme.

### Neovim Integration
System theme sets the Neovim default via `~/.config/nvim/.theme`. All themes remain accessible.

**Manual switch:**
```vim
:colorscheme catppuccin-mocha
:colorscheme rose-pine
:colorscheme tokyonight
```

**Available:**
`nightfox` • `github` • `eldritch` • `rose-pine` • `zenbones` • `tokyo` • `everforest` • `catppuccin` • `dracula` • `nord` • `sonokai`

---

## Customization

### Adding a Theme

1. `~/.config/hypr/themes/<theme-name>.lua` - Window border colors
2. `~/.config/waybar/themes/<theme-name>.css` - Status bar styling
3. `~/.config/ghostty/themes/<theme-name>.conf` and `~/.config/alacritty/themes/<theme-name>.toml` - Terminal palettes
4. `~/.config/wofi/themes/<theme-name>.css` - Launcher styling
5. `~/.config/dunst/themes/<theme-name>.conf` - Notification colors
6. `~/Wallpapers/<theme-name>/` - Theme wallpapers

Add to picker in `theme-toggle.sh`.
Terminal palette paths are derived from the theme name; the other components
still have their own theme maps in that script.

### Keybinds
Edit `~/.config/hypr/keybinds.lua`:
```lua
hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd("~/.config/hypr/scripts/theme-toggle.sh"))
hl.bind("SUPER + W", hl.dsp.exec_cmd("~/.config/hypr/scripts/wallpicker.sh"))
```

### Waybar Layout
Customize modules in `~/.config/waybar/config.jsonc` and per-theme styling in `~/.config/waybar/themes/`.

---

## File Structure
```
hyprdots/
├── alacritty/       Alacritty config and TOML themes
├── ghostty/         Ghostty config, native themes, and opacity/reload helper
├── fontconfig/      Cascadia font hinting
├── systemd/         Optional Ghostty service workaround
├── boot/            Installers for the GRUB, LUKS and login screen themes
├── dunst/           Notification daemon config
├── hypr/            Hyprland compositor config
│   ├── hyprlock/    Lock screen frames
│   ├── scripts/     Theme toggle, wallpaper picker, lock screen clock
│   ├── terminal.conf Terminal selection and optional path overrides
│   └── themes/      Per-theme border colors
├── art/             Generators and source pictures for the login and boot screens
├── grub/            GRUB theme layout and menu entry generators
├── luks/            Initramfs hook and console screens for the LUKS prompt
├── ly/              Login screen config, palette and animated background
├── waybar/          Status bar config
│   └── themes/      Per-theme CSS
├── wofi/            Launcher config
│   └── themes/      Per-theme CSS
├── Wallpapers/      Wallpaper collection
│   ├── rose-pine/
│   ├── nord/
│   └── ...
└── .zshrc           Shell configuration
```

### Validation

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -v
bash -n hypr/scripts/terminal.sh hypr/scripts/theme-toggle.sh alacritty/opacity.sh boot/*.sh
ghostty +validate-config --config-file="$PWD/ghostty/config.ghostty"
```

The tests use an isolated home directory and stub desktop commands. They cover
both terminals, all seven themes, paths with spaces, custom config paths,
launch selection, opacity changes, and invalid theme/terminal selections.

---

<div align="center">

## Credits

**Themes** • [Everforest](https://github.com/sainnhe/everforest) • [Rose Pine](https://rosepinetheme.com/) • [Nord](https://www.nordtheme.com/) • [Tokyo Night](https://github.com/enkia/tokyo-night-vscode-theme) • [Dracula](https://draculatheme.com/) • [Catppuccin](https://github.com/catppuccin/catppuccin)

**Tools** • [Hyprland](https://hyprland.org/) • [Waybar](https://github.com/Alexays/Waybar) • [Wofi](https://hg.sr.ht/~scoopta/wofi) • [Dunst](https://dunst-project.org/)

</div>
