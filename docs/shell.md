# shell

everything you click or type into, besides the bar and the terminal, is one [quickshell](https://quickshell.org) process: the launcher, the wallpaper and theme pickers, the dashboard and the animated wallpapers. it also plays the lain face under waybar. it lives in `quickshell/` and starts with hyprland from `hypr/apps.lua`.

it sits at 0% cpu while nothing animates, about 1% of a core while an ascii wallpaper animates, and about 65 MB of memory with a still wallpaper.

## keys

| key | does |
| --- | --- |
| super + space | launcher |
| super + w | wallpaper picker |
| super + ctrl + v | clipboard history |
| super + shift + t | theme picker |
| super + g | game mode |
| super + alt + d | dashboard |

the keys are hyprland global shortcuts (`quickshell:launcher`, `quickshell:wallpapers`, `quickshell:clipboard`, `quickshell:themes`, `quickshell:dashboard`), bound in `hypr/keybinds.lua`.

## the picker

![launcher in visual mode](../screenshots/shell/launcher-visual.png)

the launcher, the wallpaper picker, the clipboard history and the theme picker are the same popup, `Picker.qml`, over the animated lain face. it is driven like vim:

| mode | keys |
| --- | --- |
| insert, where it opens | type to search, ↑ ↓ or ctrl + j/k/n/p to move, enter to pick, esc for normal mode |
| normal | j/k move, gg top, G bottom, ctrl + d/u half a page, / new search, i keep searching, enter or l pick, q or esc close |
| visual, launcher only | v marks the app under the cursor and moves down, enter starts every marked app, esc unmarks |
| normal, clipboard only | dd forgets the entry under the cursor |

search ranks a name that starts with what you typed first, then a word inside the name, then a name that holds the letters in order. a description only matches when it contains the whole query. `Search.js` does the ranking for the pickers and the vpn list.

### launcher

lists every desktop entry. apps you use more float up, from the usage counts below. apps start through hyprland (`Session.qml`), not from the shell, so they get the session's environment and not the shell's qt scale.

### wallpaper picker

![wallpaper picker](../screenshots/shell/wallpapers.png)

lists the current theme's folder, then `~/Wallpapers/dynamic`, then `~/Wallpapers`, from `hypr/scripts/wallpaper.sh list`. badges mark wallpapers that are dynamic, animated, or current. the preview shows a dynamic wallpaper already redrawn in the current theme, and an ascii animation running.

### clipboard history

the history `cliphist` already keeps, newest first. the preview shows the whole text, or the picture for an image. enter puts the entry back on the clipboard and pastes it into the window you were in, with ctrl + shift + v in a terminal and ctrl + v anywhere else (`hypr/scripts/clipboard.sh`). ctrl + v on its own still pastes the last thing you copied, as always.

### theme picker

![theme picker](../screenshots/shell/themes.png)

shows each theme's sixteen colors. enter runs `theme-toggle.sh --theme <name>`, see [themes](themes.md).

## dashboard

![dashboard](../screenshots/shell/dashboard.png)

it shows when you log in and goes away when you switch workspaces or a window opens. super + alt + d brings it back. clicks outside its cards go through to the desktop.

every widget is one file in `quickshell/widgets/`. files named `main-*.qml` stack in the wide column and `side-*.qml` in the narrow one, in name order. a missing file is a missing widget, which is how the installer leaves widgets out.

| widget | file | reads |
| --- | --- | --- |
| switches | `side-0-switches.qml` | `Switches.qml`, which asks `switches.sh` once and after every change |
| clock | `main-1-clock.qml` | the system clock, once a minute |
| github | `main-2-github.qml` | `~/.cache/hyprdots/github.json` |
| notifications | `main-3-notifications.qml` | `dunstctl history`, once on open and whenever dunst signals a change |
| vpn | `side-1-vpn.qml` | `mullvad status -j listen`, `mullvad relay list` |
| apps | `side-2-apps.qml` | `~/.local/state/hyprdots/usage.json` |

widgets only exist while the dashboard is open, so a closed dashboard costs nothing.

### switches

- **focus** pauses dunst, so nothing pops up. switching it off dismisses whatever arrived meanwhile straight into the history, where the notifications widget shows it, instead of popping it all up at once.
- **keep on** stops the idle lock. the screen locks after 30 idle minutes otherwise: hyprland starts `swayidle -w timeout 1800 ~/.config/hypr/scripts/idle-lock.sh`, and the script skips the lock while `$XDG_RUNTIME_DIR/hyprdots-keep-on` exists. the flag lives in the runtime folder, so it is gone after you log out. change the 1800 seconds in `hypr/apps.lua`.
- **game** is for the frame rate. hyprland drops animations, blur and shadows and lets a fullscreen game past the compositor (`hypr/game.lua`), every ascii animation in the shell stops, and discord gets a still face. the flag is `$XDG_RUNTIME_DIR/hyprdots-game`, so it is off again after a login. spotify only reads its theme when it starts, so its animations stay: keep it on another workspace, where it draws nothing.

apps that play video also hold the lock off while they play, through the idle inhibit protocol swayidle respects.

### github

`hypr/scripts/github.py` asks `gh` for your contribution calendar and for the lines added and removed by your commits over the last two weeks, on the default branches of the six repositories you committed to most. it goes through `gh`, so it never reads your token, and it keeps no repository names. the cache is written atomically, mode 600, and refreshed when the dashboard opens and the cache is older than 15 minutes.

### notifications

the latest five of the ten notifications dunst keeps (`history_length = 10` in every dunst theme). hover one for **discard** or **mute app**, which discards everything from that app. **discard all** clears the history. when one goes, the next moves up.

### vpn

<img src="../screenshots/shell/vpn.png" width="360" alt="vpn widget">

click the card to take the keys: j/k pick a city, / searches, enter connects, d disconnects. the globe is drawn from `widgets/vpn/land.js`, a one degree land mask, and turns slowly until you connect; then it swings round to the city and marks it. the card never shows your ip.

### apps

the six apps you spend the most time in, with the time and a bar. click one to open it. `Usage.qml` counts the focused window's class every 10 s, not while you have been idle for a minute, and saves once a minute. it never records window titles.

## animated wallpapers

![the room, animated](../screenshots/shell/room.gif)

swaybg shows a still for every wallpaper. when the wallpaper is an ascii animation (`.ascii.json`) or a gif or webp, `Wallpaper.qml` draws it on a layer just above swaybg on every screen.

ascii animations are drawn by a shader, `shaders/ascii.frag`: each frame is a picture with one pixel per character cell holding the glyph and two palette roles, and the shader looks the glyph up in a font atlas and colors it with the current theme. the result is pixel for pixel what `art/console_art.py` draws, at any theme, from a few hundred KB of data. see [art](art.md).

animation stops after five idle minutes and starts again when you come back. it keeps running under fullscreen windows and translucent terminals.

## why quickshell

the bar is waybar and notifications are dunst, but nothing else draws wayland layer surfaces with a shader, keyboard grabs and live data. quickshell does it in one small process on qt 6, which hyprland already pulls in. `qt6-imageformats` only adds webp; gifs work without it.

## files

```
quickshell/
├── shell.qml             entry point: wallpaper layer, shortcuts, popups
├── Theme.qml             current theme colors and wallpaper, watched from disk
├── Session.qml           starts commands through hyprland
├── Switches.qml          focus, keep on and game, as switches.sh set them
├── Usage.qml             app usage counter
├── Picker.qml            the vim popup
├── Search.js             search ranking
├── Launcher.qml, WallpaperPicker.qml, ClipboardPicker.qml, ThemePicker.qml
├── Dashboard.qml, Card.qml
├── BarBackdrop.qml       the lain face under waybar
├── Wallpaper.qml         animated wallpaper layer
├── AsciiCanvas.qml       draws an ascii animation through the shader
├── shaders/              ascii.vert, ascii.frag and their compiled .qsb
└── widgets/              one file per dashboard widget, vpn/ holds the globe
```

the shell runs with `QT_SCALE_FACTOR=1` so ascii lands on whole pixels. after editing a shader, compile it with:

```bash
/usr/lib/qt6/bin/qsb --glsl "300 es,330" --hlsl 50 --msl 12 -o quickshell/shaders/ascii.frag.qsb quickshell/shaders/ascii.frag
```
