# terminals

ghostty and alacritty both ship with all seven palettes. pick one in `~/.config/hypr/terminal.conf`:

```bash
TERMINAL=ghostty    # or alacritty
```

super + q opens it. the launcher script reads the file every time, so a change needs no reload.

every ghostty window lives in one process: the first one takes ghostty's half second to start, each one after it about a tenth. closing the last window ends the process. the price is that a crash takes every terminal with it.

| terminal | config | themes |
| --- | --- | --- |
| ghostty | `~/.config/ghostty/config.ghostty` | `~/.config/ghostty/themes/*.conf` |
| alacritty | `~/.config/alacritty/alacritty.toml` | `~/.config/alacritty/themes/*.toml` |

paths follow `XDG_CONFIG_HOME`. to use other paths set them in the same file:

```bash
TERMINAL=ghostty
TERMINAL_CONFIG="$HOME/.config/ghostty/config.ghostty"
TERMINAL_THEMES="$HOME/.config/ghostty/themes"
```

the current theme is copied to `active.conf` or `active.toml` beside the themes; a custom config has to import that file.

super + shift + a / d lowers and raises the focused terminal's opacity, through `ghostty/manage.py` and `alacritty/opacity.sh`. keep both config folders even when you only use one terminal.

ghostty starts in your home folder, with a block cursor that does not blink, no quit confirmations, resize overlays or notification toasts. its font is CaskaydiaCove Nerd Font, semibold italic, from `ttf-cascadia-code-nerd`, and needs ghostty 1.3 or newer.

## fastfetch

`fastfetch` prints the lain face next to eleven lines: os, kernel, wm, shell, theme, cpu, gpu, memory, free disk, uptime and packages. every line fits a terminal 49 columns wide, half a 1080p screen at this font size.

the face is a real picture, 41 KB, drawn through the kitty graphics protocol. ghostty speaks it; alacritty does not and leaves the space empty. a run takes 4 ms. nothing starts it for you: add `fastfetch` to the end of `~/.zshrc` if every new terminal should open with it.

`hypr/scripts/palette.py` writes `~/.config/fastfetch/lain.png` and `config.jsonc` on every theme switch, from `hypr/themes/apps/fetch.png` and `fastfetch.jsonc`. edit the template, not the written file. a `config.jsonc` of your own is left alone.

## ghostty on systemd 262

ghostty 1.3.1's service fails to start on systemd 262. `systemd/user/app-com.mitchellh.ghostty.service.d/compat.conf` sets `Type=simple`; the installer copies it.

## neovim

the theme switcher writes the theme to `~/.config/nvim/.theme` and the [neovim config](https://github.com/erdajt/nvim) loads it as the default colorscheme. every colorscheme stays available:

```vim
:colorscheme rose-pine
```
