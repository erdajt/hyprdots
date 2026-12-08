# themes

seven palettes: `rose-pine`, `catppuccin-mocha`, `dracula`, `everforest`, `nord`, `tokyo-night`, `tokyo-dracula`.

| | |
| --- | --- |
| ![nord](../screenshots/shell/theme-nord.png) nord | ![dracula](../screenshots/shell/theme-dracula.png) dracula |
| ![everforest](../screenshots/shell/theme-everforest.png) everforest | ![catppuccin mocha](../screenshots/shell/theme-catppuccin-mocha.png) catppuccin mocha |
| ![tokyo night](../screenshots/shell/theme-tokyo-night.png) tokyo night | ![tokyo dracula](../screenshots/shell/theme-tokyo-dracula.png) tokyo dracula |

## switching

super + shift + t opens the theme picker. from a shell:

```bash
~/.config/hypr/scripts/theme-toggle.sh --theme nord --no-menu
~/.config/hypr/scripts/theme-toggle.sh                # opens the picker
```

one switch changes:

- hyprland borders, from `hypr/themes/<theme>.lua`
- waybar, from `waybar/themes/`
- the terminal palette, ghostty or alacritty
- dunst
- the lock screen colors and its ascii animation
- the shell: launcher, pickers, dashboard, animated wallpapers
- the wallpaper, the one you last picked for that theme
- neovim's default colorscheme, and firefox's theme where one exists (nord and rose pine use everforest's)
- spotify and vesktop, with the ascii face and room in the theme's colors (see [apps](apps.md))
- gtk apps like thunar and the file chooser. thunar looks like the terminal: its font, its colors, 90% opaque

the choice is saved in `~/.config/hypr/.theme-state` and applied again when hyprland starts.

## one palette file

`hypr/themes/palettes.json` holds sixteen colors per theme, in named roles: `base love pine gold foam iris rose text muted surface overlay highlight_med highlight_high iris_bright subtle text_bright`. the shell, the lock screen and the dynamic wallpapers all read it. `rose` is the theme's accent, the one its borders use. the greys run from dark to light, so anything drawn in roles looks right in every theme.

`hypr/scripts/palette.py <theme>` rewrites `hypr/hyprlock/active.conf`, recolors the lock animation into `~/.cache/hyprdots/lock.pango`, writes `~/.config/gtk-3.0/gtk.css` and `~/.config/gtk-4.0/gtk.css`, and writes the spotify and vesktop themes when those apps are set up; the theme switcher runs it.

gtk runs on adwaita dark with the palette laid over it, from `hypr/themes/apps/gtk3.css` and `gtk4.css`. the background and text come from the terminal's own theme file. a `gtk.css` you wrote yourself is left alone, with a warning. gtk reads it when an app starts, so open apps change on their next start.

## dynamic wallpapers

![lain-wired in every theme](../screenshots/shell/dynamic-wallpapers.jpg)

anything in `~/Wallpapers/dynamic/` is drawn in rose pine and redrawn for the theme you are in. `hypr/scripts/dynamic-wallpaper.py <theme> <picture>` moves every color by the offsets between rose pine's palette and the theme's, weighted by how close the color is to each palette entry, through a 33³ lookup table. hues stay, the picture just lives in the other palette. the first render of a picture takes about a second and is cached in `~/.cache/hyprdots/wallpapers/<theme>/`.

ascii animations (`*.ascii.json`) are dynamic too: the shell colors them with the theme while they play, and swaybg shows their first frame, rendered in the theme.

## wallpaper folders

```
~/Wallpapers/              shared by every theme
~/Wallpapers/dynamic/      redrawn per theme
~/Wallpapers/rose-pine/    only offered in rose pine
~/Wallpapers/nord/ ...     same for the others; tokyo-night and tokyo-dracula share tokyonight/
```

`hypr/scripts/wallpaper.sh` keeps the choice per theme in `~/.config/hypr/.wallpaper-state`:

```bash
wallpaper.sh list nord                 # what the picker offers in nord
wallpaper.sh set nord ~/Wallpapers/a.png
wallpaper.sh get nord
```

## terminals and the bar

| | |
| --- | --- |
| ![rose pine](../screenshots/rose-pine/theme.png) rose pine | ![nord](../screenshots/nord/theme.png) nord |
| ![tokyo dracula](../screenshots/tokyo-dracula/theme.png) tokyo dracula | ![everforest](../screenshots/everforest/theme.png) everforest |
| ![catppuccin mocha](../screenshots/catppuccin/theme.png) catppuccin mocha | ![tokyo night](../screenshots/tokyonight/theme.png) tokyo night |
| ![dracula](../screenshots/dracula/theme.png) dracula | ![rose pine detail](../screenshots/rose-pine/theme2.png) rose pine, closer |
