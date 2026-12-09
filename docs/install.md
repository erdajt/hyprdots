# install

`install.sh` takes a minimal archinstall to the full desktop: packages, configs, services and the boot screens.

```bash
sudo pacman -S --needed git
git clone https://github.com/erdajt/hyprdots ~/hyprdots
cd ~/hyprdots
./install.sh --dry-run   # read what it will do
./install.sh
```

run it as your user. it asks for sudo when it needs it.

## components

```
$ ./install.sh --list
  packages       install every package the chosen components need, with one full system upgrade
  hypr           hyprland, hyprlock and the theme switcher
  waybar         the bar
  dunst          notifications
  terminals      ghostty and alacritty, fastfetch with the lain face
  fonts          font rendering
  wallpapers     ~/Wallpapers, keeping your own pictures
  zsh            .zshrc and zsh as your login shell
  nvim           clone github.com/erdajt/nvim into ~/.config/nvim
  shell          quickshell: animated wallpapers, launcher, wallpaper and theme pickers
  clock          dashboard widget: the clock
  github         dashboard widget: github activity through gh
  notifications  dashboard widget: the last notifications
  vpn            dashboard widget: mullvad with the globe
  apps           dashboard widget: most used apps
  switches       dashboard widget: focus silences notifications, keep on stops the idle lock, game stops every animation
  spotify        spotify through spotify-launcher, themed by spicetify (needs spicetify-cli from the aur) (off by default)
  discord        the lain theme for vesktop (needs vesktop-bin from the aur) (off by default)
  brave          brave in gtk colors, terminal font for code, a plain new tab, no rewards, wallet, vpn, leo or news (needs brave-bin from the aur) (off by default)
  grub           the lain grub theme
  ly             the lain login screen, enabled as the display manager
  network        r8125 driver selection for a realtek rtl8125d (only for that card) (off by default)
  luks           the lain disk unlock screen (needs an encrypted root) (off by default)
  dual-boot      a windows entry in grub (needs windows on the disk) (off by default)
```

| flag | effect |
| --- | --- |
| `--only hypr,shell,clock` | just these |
| `--without nvim,vpn` | everything on by default except these |
| `--with luks` | add something that is off by default |
| `--dry-run` | print every step, change nothing |

examples:

```bash
./install.sh --without github,vpn          # dashboard without the github and mullvad widgets
./install.sh --with luks,dual-boot         # everything, plus the luks screen and a windows entry
./install.sh --only spotify,discord        # just the spotify and vesktop themes
./install.sh --only shell,clock,apps       # just the shell, with two widgets
```

## what it does

1. one `sudo pacman -Syu --needed` with the packages of the chosen components. every package is in the official repos, no aur helper. the two that are not, `spicetify-cli` and `vesktop-bin`, you install yourself; see [apps](apps.md).
2. copies each config into `~/.config`. the first time it finds something already there it copies it to `~/.local/state/hyprdots/backup/` and never overwrites that backup.
3. keeps your state: `hypr/.theme-state`, `hypr/.wallpaper-state` and the lock screen colors are not replaced.
4. copies `quickshell/` without the widgets you left out, so they are not installed at all. it stages the copy and swaps it in, because a running shell reloads on every file change.
5. enables `mullvad-daemon` for the vpn widget and `ly@tty2` for the login screen.
6. runs the boot scripts you chose. grub is skipped when `/etc/default/grub` is missing, the luks screen refuses to install without an `encrypt` hook.
7. recolors the lock screen, spotify and vesktop for the saved theme, then applies spicetify. the full theme applies when hyprland starts.

## after installing

- log in to hyprland from ly.
- the github widget needs `gh auth login`.
- the vpn widget needs `mullvad account login`.
- `hypr/monitors.lua` names two monitors of the machine it was made on. any other monitor gets its preferred mode; put yours in there.

## undo

- configs: copy back what you need from `~/.local/state/hyprdots/backup/`.
- boot screens: each script in `boot/` takes `--undo`, see [lock and boot](lock-and-boot.md).
