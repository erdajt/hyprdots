<div align="center">

# hyprdots

a lain themed hyprland desktop, from the boot menu to the wallpaper.<br>
*present day, present time.*

![the room, animated in ascii](screenshots/shell/room.gif)

[install](#install) · [what's inside](#whats-inside) · [keys](#keys) · [docs](docs/README.md)

</div>

## the desktop

![dashboard](screenshots/shell/dashboard.png)

super + alt + d. it shows when you log in and leaves when you switch workspaces. your github year and the lines you wrote in the last two weeks, the last notifications, the apps you live in, and mullvad on a globe that turns to wherever you connect.

<table>
<tr>
<td width="50%"><img src="screenshots/shell/launcher-visual.png" alt="launcher"></td>
<td width="50%"><img src="screenshots/shell/wallpapers.png" alt="wallpaper picker"></td>
</tr>
<tr>
<td><b>launcher</b>, super + space. vim keys: type to search, esc, j/k, gg, G, v to mark several apps and start them together.</td>
<td><b>wallpapers</b>, super + w. live previews in the current theme, animated ones playing.</td>
</tr>
<tr>
<td><img src="screenshots/shell/themes.png" alt="theme picker"></td>
<td><img src="screenshots/lain/hyprlock.png" alt="lock screen"></td>
</tr>
<tr>
<td><b>themes</b>, super + shift + t. seven palettes, one switch recolors everything.</td>
<td><b>lock</b>, super + alt + l. the animated face, a block clock, the theme's colors.</td>
</tr>
</table>

## everything follows the theme

<table>
<tr>
<td><img src="screenshots/shell/theme-nord.png" alt="nord"></td>
<td><img src="screenshots/shell/theme-dracula.png" alt="dracula"></td>
<td><img src="screenshots/shell/theme-everforest.png" alt="everforest"></td>
</tr>
<tr>
<td align="center">nord</td><td align="center">dracula</td><td align="center">everforest</td>
</tr>
<tr>
<td><img src="screenshots/shell/theme-catppuccin-mocha.png" alt="catppuccin mocha"></td>
<td><img src="screenshots/shell/theme-tokyo-night.png" alt="tokyo night"></td>
<td><img src="screenshots/shell/theme-tokyo-dracula.png" alt="tokyo dracula"></td>
</tr>
<tr>
<td align="center">catppuccin mocha</td><td align="center">tokyo night</td><td align="center">tokyo dracula</td>
</tr>
</table>

borders, bar, terminal, notifications, lock screen, shell and neovim. dynamic wallpapers are redrawn for each palette, and the ascii animations are colored by the gpu as they play:

![one wallpaper in seven themes](screenshots/shell/dynamic-wallpapers.jpg)

## from power on

<table>
<tr>
<td width="50%"><img src="screenshots/lain/grub.png" alt="grub"></td>
<td width="50%"><img src="screenshots/lain/luks.png" alt="luks prompt"></td>
</tr>
<tr>
<td align="center">grub</td><td align="center">the disk unlock prompt, animated in the initramfs</td>
</tr>
<tr>
<td colspan="2"><img src="screenshots/lain/ly.png" alt="ly login"></td>
</tr>
<tr>
<td colspan="2" align="center">ly, the room behind the login box, vi keys</td>
</tr>
</table>

## what's inside

- **hyprland** in lua, split into monitors, input, apps, keys, rules, looks and animations
- **quickshell** for the launcher, the pickers, the dashboard and animated wallpapers. one process, 0% cpu idle, about 1% of a core while a wallpaper animates
- **waybar**, **dunst**, **ghostty** or **alacritty**, all in seven themes
- **ascii art pipeline**: one script turns any picture or gif into console art for grub, the luks prompt, ly, hyprlock and a gpu shader
- **dynamic wallpapers** redrawn per theme, and gif, webp and ascii animations as wallpapers
- **an installer** that takes a minimal arch install to all of this, with every part optional
- **tests** for the scripts and the installer, in a throwaway home

## install

on a minimal arch install:

```bash
sudo pacman -S --needed git
git clone https://github.com/erdajt/hyprdots ~/hyprdots
cd ~/hyprdots
./install.sh --dry-run    # see every step first
./install.sh
```

everything installs by default except the luks screen, the windows entry and a network driver fix for one realtek card. pick parts with `--only`, `--without` and `--with`:

```bash
./install.sh --without github,vpn,nvim
./install.sh --with luks
./install.sh --list
```

packages come from the official repos in one `pacman -Syu`. your existing configs are backed up once to `~/.local/state/hyprdots/backup/`. more in [docs/install](docs/install.md).

## keys

| key | does |
| --- | --- |
| super + space | launcher |
| super + alt + d | dashboard |
| super + w | wallpapers |
| super + ctrl + v | clipboard history |
| super + shift + t | themes |
| super + g | game mode |
| super + q | terminal |
| super + alt + l | lock |
| super + h/j/k/l | move focus |
| super + 1-0 | workspaces |

all of them in [docs/customize](docs/customize.md#keys).

## docs

- [install](docs/install.md): components, flags, what the installer touches, undoing it
- [shell](docs/shell.md): launcher and pickers, the dashboard widgets, animated wallpapers, why quickshell
- [themes](docs/themes.md): the palette file, what a switch changes, dynamic wallpapers
- [apps](docs/apps.md): spotify and vesktop in the theme, with the ascii face and room
- [lock and boot](docs/lock-and-boot.md): hyprlock, ly, grub, luks, dual boot
- [terminals](docs/terminals.md): ghostty or alacritty, opacity, neovim
- [art](docs/art.md): the ascii pipeline, making your own animated wallpaper
- [customize](docs/customize.md): every key, monitors, writing a widget, adding a theme

<div align="center">

---

**themes** [rose pine](https://rosepinetheme.com) · [catppuccin](https://github.com/catppuccin/catppuccin) · [dracula](https://draculatheme.com) · [everforest](https://github.com/sainnhe/everforest) · [nord](https://www.nordtheme.com) · [tokyo night](https://github.com/enkia/tokyo-night-vscode-theme)

**built on** [hyprland](https://hyprland.org) · [quickshell](https://quickshell.org) · [waybar](https://github.com/Alexays/Waybar) · [dunst](https://dunst-project.org) · [ly](https://codeberg.org/fairyglade/ly) · [natural earth](https://www.naturalearthdata.com)

*close the world, open the next.*

</div>
