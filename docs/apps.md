# apps

spotify and discord wear the theme too, and follow every theme switch. in spotify the top bar plays the lain face behind the bar color at 90%, like waybar, and the main view sits over lain's room. in discord one face fills the window behind the base color at 94%, and the title bar and the chat are windows onto it.

## install

neither tool is in the official repos. the aur packages worth trusting:

| package | why |
| --- | --- |
| `spicetify-cli` | built from spicetify's own release tarball, pinned by hash, no install scripts |
| `vesktop-bin` | maintained by vencord's author, the release binary built by vesktop's github actions, pinned by hash |

```bash
yay -S spicetify-cli vesktop-bin
spotify-launcher                       # once, so it downloads spotify, then close it
./install.sh --only spotify,discord
```

spicetify themes the copy of spotify that `spotify-launcher` keeps in `~/.local/share/spotify-launcher/`, which you own. no `chmod` on `/opt/spotify`. vencord comes inside vesktop, so nothing patches the official discord client.

## names and icons

`applications/` overrides the two desktop entries in `~/.local/share/applications`, so the launcher shows vesktop as discord, with discord's icon, and spotify-launcher as spotify. the installer keeps a copy of discord's icon in `~/.local/share/icons` while the discord package is still there, so you can remove the official clients afterwards:

```bash
sudo pacman -Rns discord spotify
```

## how it works

`art/cells_apng.py` turns the shell's ascii animations into animated pngs whose palette entry n is role n of `hypr/themes/palettes.json`:

```bash
python3 art/cells_apng.py ~/Wallpapers/dynamic/lain-face.ascii.json hypr/themes/apps/strip.png --crop 0,28,240,8
python3 art/cells_apng.py ~/Wallpapers/dynamic/lain-face.ascii.json hypr/themes/apps/face.png
python3 art/cells_apng.py ~/Wallpapers/dynamic/lain-room.ascii.json hypr/themes/apps/room.png
python3 art/cells_apng.py ~/Wallpapers/dynamic/lain-face.ascii.json hypr/themes/apps/fetch.png --crop 60,4,120,60 --still
```

the last one is the face for [fastfetch](terminals.md#fastfetch): `--still` keeps the first frame as a plain png.

recoloring one for a theme only swaps its 48 byte palette, so a theme switch stays instant. `palette.py` then writes:

- `~/.config/spicetify/Themes/lain/color.ini` and the recolored pngs in its `assets/`, and the switcher runs `spicetify refresh`
- `~/.config/vesktop/themes/lain.css`, `hypr/themes/apps/vesktop.css` with the palette and the face inlined

vesktop reloads the theme by itself. spotify picks it up the next time it starts.

## after a spotify update

`spotify-launcher` replaces the patched files when spotify updates. put the theme back with:

```bash
spicetify backup apply
```

## thunar

thunar takes the gtk theme from [themes](themes.md): the terminal's font and colors, 90% opaque, so it sits on the blurred wallpaper like a terminal. the hypr component of the installer also:

- shows hidden files
- pins `~/P9`, `~/P9/code`, its `go`, `js` and `rust`, and `~/.config` in the sidebar, the ones that exist
- previews images instead of icons, once `tumbler` is installed

```bash
sudo pacman -S --needed tumbler
```

the icon theme stays a small one. gtk loads the whole theme before an app shows its window, and a big one like papirus adds 300 ms to every gtk app's start, the terminal included.

## brave

brave draws its tabs and toolbar from the gtk theme, so it takes the colors of the theme that was on when it started. the new tab is a plain page in the terminal's background, with no images, widgets or shortcuts. code on websites uses the terminal font. rewards, wallet, vpn, leo and news are off by policy.

```bash
./install.sh --only brave              # with brave closed, it rewrites its settings when it quits
```

the settings it merges are in `brave/preferences.json`, the policy in `brave/policies.json`, installed to `/etc/brave/policies/managed/` with sudo. a theme switch recolors the new tab only while brave is closed, for the same reason. restart brave after a switch for the new colors.
