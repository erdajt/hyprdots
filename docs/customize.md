# customize

## keys

all in `hypr/keybinds.lua`. super is the main modifier.

| key | does |
| --- | --- |
| super + q | terminal |
| super + e | file manager |
| super + space | launcher |
| super + w | wallpaper picker |
| super + ctrl + v | clipboard history |
| super + shift + t | theme picker |
| super + g | game mode |
| super + alt + d | dashboard |
| super + d | dismiss notifications |
| super + alt + l | lock |
| alt + q | close window |
| super + f / v / p / i | fullscreen, float, pseudo tile, split direction |
| super + h/j/k/l | focus left, down, up, right |
| super + shift + h/j/k/l | move window |
| super + 1-0 | workspace, with shift to move the window there |
| super + s | scratchpad, with shift to send the window there |
| super + shift + a / d | terminal opacity down / up |
| super + shift + w | show or hide the bar |
| super + alt + s | copy a screenshot of an area |
| super + alt + shift + s / c | save a screenshot of an area / the screen |
| super + m | leave hyprland |

shell keys are global shortcuts:

```lua
hl.bind("SUPER + SPACE", hl.dsp.global("quickshell:launcher"))
```

## monitors

`hypr/monitors.lua` names monitors by description, so ports can change without breaking it. workspace 1 opens on the primary and the cursor starts there. any monitor not named gets its preferred mode.

```lua
local primary = "desc:Dell Inc. AW2724HF"
hl.monitor({ output = primary, mode = "1920x1080@360", position = "1920x0", scale = 1 })
```

`hyprctl monitors` prints each description.

## a widget

remove one: delete its file from `~/.config/quickshell/widgets/`, or install with `--without` it. the shell reloads by itself.

add one: a file named `main-<n>-<name>.qml` for the wide column or `side-<n>-<name>.qml` for the narrow one.

```qml
import QtQuick
import qs

Card {
    id: card
    title: "uptime"
    tag: "[ layer 10 ]"
    span: 1                       // 2 for the wide column

    Text {
        text: "you have been here a while"
        color: Theme.color("text")
        font: card.mono
    }
}
```

`Theme.color(role)` gives any palette role, `Session.spawn([...])` starts a command through hyprland, `Usage.seconds` holds app usage. anything that polls should only run while the card exists, which is while the dashboard is open.

## a theme

1. add sixteen colors to `hypr/themes/palettes.json` in the order of `roles`
2. `hypr/themes/<theme>.lua` for the borders
3. `waybar/themes/<Theme>.css`, twelve `@define-color` lines, `dunst/themes/<theme>.conf`, `ghostty/themes/<theme>.conf`, `alacritty/themes/<theme>.toml`
4. add the name to `THEMES` and the theme maps in `hypr/scripts/theme-toggle.sh`
5. optionally `~/Wallpapers/<folder>/`, mapped in `THEME_FOLDER` in `hypr/scripts/wallpaper.sh`

the shell, the lock screen and the dynamic wallpapers pick the theme up from the palette alone.

## the bar

waybar draws the base color at 90% over the animated lain face, which `quickshell/BarBackdrop.qml` plays on a strip under it. next to the stats:

- the gamepad: game mode. click to stop every animation, blur and shadow
- focus: click to silence notifications, again to let them back. same switch as the dashboard
- awake or the moon: keep on. click to never lock when idle
- the vpn: the city or `exposed`. click to connect or disconnect, right click for the dashboard and its globe
- the network, cpu, gpu, memory and temperature: hover one and its details slide out. address and speeds, frequency and load, gpu temperature, video memory and watts, used memory and swap, ssd and ram temperature
- the clock: hover for the calendar. scroll over it to move through the months, right click for the whole year, middle click to come back to today

`hypr/scripts/switches.sh` sets game, focus and keep on for the bar and the dashboard alike and tells both, so neither polls. `hypr/scripts/waybar-vpn.py` follows mullvad with one listener for every screen's bar. the strip under the bar stops on a screen showing a fullscreen window.

the gpu reading is `waybar/gpu.c`, a module waybar loads into itself. it asks the nvidia driver's nvml every 5 seconds: nvml costs 23 MB wherever it runs, so it runs once, inside the bar, with no process beside it. the installer builds `~/.config/waybar/gpu.so` when there is an nvidia driver, gcc and pkgconf; without it the bar only leaves that reading out. after a waybar update that changes its module interface, build it again with the command at the top of `gpu.c`.

`waybar/style.css` is the whole look and every `waybar/themes/*.css` only defines colors, so one change restyles all seven themes. the temperature reads the amd `k10temp` sensor; on intel point `hwmon-path-abs` in `waybar/config.jsonc` at the `coretemp` device under `/sys/devices/platform/coretemp.0/hwmon`. the ram temperature in the drawer reads this board's `spd5118` sensor the same way; a path that does not exist only leaves that one reading out.

## a dynamic wallpaper

drop a rose pine picture, or the three files of an ascii animation, into `~/Wallpapers/dynamic/`. see [art](art.md).

## checking your changes

```bash
/usr/bin/python3 -m unittest discover -s tests
bash -n install.sh hypr/scripts/*.sh boot/*.sh
./install.sh --dry-run
```

the tests run in a throwaway home with desktop commands faked. they cover both terminals, all seven themes, paths with spaces, the lock screen colors, the ascii cell format, wallpaper state and the installer.
